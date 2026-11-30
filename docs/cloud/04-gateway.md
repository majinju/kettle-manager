# 04 Spring Cloud Gateway：统一网关

## 1. 它解决什么问题

没有网关时，前端要知道每个服务的地址和端口，跨域、鉴权、限流要在每个服务里重复实现。网关是**所有外部流量进入系统的唯一入口**，把横切关注点收敛到一处：

- 路由：`/sjsj-ht/**` → `lb://sjsj`
- 鉴权：统一校验 token（本项目由业务服务自身的安全框架处理，网关保留扩展点）
- 限流：入口处按路由/接口限流，保护所有下游
- 跨域、日志、灰度、协议转换

**和 Nginx 的区别**：Nginx 是四/七层代理，性能极高但业务能力弱；Spring Cloud Gateway 是 Java 编写、能直接读注册中心、能写过滤器做业务逻辑，二者通常组合使用（Nginx 在最外层做 TLS/静态资源，SCG 在内层做微服务路由）。

## 2. 原理（WebFlux + Reactor，和 MVC 完全不同）

```
请求 → RoutePredicateHandlerMapping 匹配断言（Path/Header/Method…）
     → GatewayFilterChain（前置过滤器：鉴权、限流、加头）
     → NettyRoutingFilter 发到目标（lb:// → LoadBalancer 选实例）
     → 后置过滤器（改响应、记录耗时）
```

要点：

- 网关基于 **WebFlux + Netty**，是非阻塞的。**不能引入 `spring-boot-starter-web`**，否则 MVC 与 WebFlux 冲突，网关直接启动失败。
- `lb://sjsj` 走的是 `ReactiveLoadBalancerClientFilter`，从 Nacos 取实例。
- 过滤器分 `GatewayFilter`（单个路由）和 `GlobalFilter`（全局）。

## 3. 本项目配置（sjsj-gateway/application.yaml）

```yaml
server:
  port: 9000

spring:
  application:
    name: sjsj-gateway
  cloud:
    nacos:
      discovery:
        server-addr: 192.168.1.25:8848
        username: nacos
        password: Sjsj@2026
    gateway:
      routes:
        - id: sjsj
          uri: lb://sjsj            # 服务名，不是 IP
          predicates:
            - Path=/sjsj-ht/**
```

**注意**：sjsj 有 `context-path: /sjsj-ht`，所以断言必须包含 `/sjsj-ht`，并且**不需要** `StripPrefix`（路径原样转发）。如果断言写成 `/sjsj/**` 又不做路径重写，会 404。

## 4. 网关层限流（Sentinel 适配）

本项目在网关接入了 Sentinel Gateway 适配器，规则存 Nacos，修改后 1~3 秒生效。

```yaml
spring:
  cloud:
    sentinel:
      enabled: true
      eager: true
      transport:
        dashboard: 192.168.1.25:8858
        port: 18719
      scg:
        fallback:                       # 被限流时的统一响应
          mode: response
          response-status: 429
          response-body: '{"code":429,"message":"请求过于频繁，请稍后重试"}'
      datasource:
        gw-flow:      { data-id: sjsj-gateway-gw-flow,      rule-type: gw-flow }
        gw-api-group: { data-id: sjsj-gateway-gw-api-group, rule-type: gw-api-group }
        degrade:      { data-id: sjsj-gateway-degrade,      rule-type: degrade }
```

两类限流粒度的区别：

| 类型 | 资源名写法 | 适用场景 |
|---|---|---|
| route 维度（gw-flow） | `resource: sjsj`（即 route id） | 整个服务统一限流 |
| API 分组维度（gw-flow + gw-api-group） | 先用 api-group 定义一组路径，再对分组限流 | 只限制某几个接口 |

样例规则（完整字段解释见 `sjsj-gateway/doc/sentinel/README.md`）：

```json
[
  { "resource": "sjsj", "resourceMode": 0, "count": 10, "intervalSec": 1,
    "controlBehavior": 0, "burst": 0, "maxQueueingTimeoutMs": 500,
    "paramItem": null, "grade": 1 }
]
```

`resourceMode: 0` = 按 route id；`1` = 按 API 分组。`grade: 1` = QPS。

## 5. 验证

```bash
# 1. 路由生效：401 表示请求已被转发到业务服务（sjsj 的安全框架要求登录）
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:9000/sjsj-ht/

# 2. 网关自身的健康与路由列表
curl -s http://192.168.1.25:9000/actuator/health
curl -s http://192.168.1.25:9000/actuator/gateway/routes

# 3. 限流演示：临时把 Nacos 里 sjsj-gateway-gw-flow 的 sjsj_default_api 调成 count=2，
#    等 3~5 秒规则下发后连续请求
for i in $(seq 1 15); do curl -s -o /dev/null -w "%{http_code} " http://192.168.1.25:9000/sjsj-ht/default; done
# 期望：约 2 个通过（400/401 等业务码），其余 429
```

实测结果：15 次请求中 13 次返回 429，响应体为统一 JSON，证明网关限流与 fallback 生效。

> 默认示例阈值是 **20 QPS**：前端首屏并发 6 个 `/sjsj-ht/default` 不会误伤（实测 6 次全部返回业务码，无 429）；
> 想快速复现 429 用 `seq 1 200 | xargs -P 50 -I{} curl -s -o /dev/null -w "%{http_code}\n" -X POST -H "Content-Type: application/json" -d '{}' http://127.0.0.1:9000/sjsj-ht/default | sort | uniq -c`，实测约 166/200 为 429。

## 6. 注意事项

1. **不能引 MVC**：`spring-boot-starter-gateway` 与 `spring-boot-starter-web` 互斥。
2. **路由断言要带 context-path**，否则 404；需要改写路径时用 `StripPrefix`。
3. **Nacos 里的服务名要小写且与实际注册一致**，`lb://SJSJ` 找不到 `sjsj`。
4. **网关限流只保护"经过网关"的流量**：容器内或直连 8090 的流量绕过网关，业务侧仍需自己的 Sentinel 规则。
5. **超时要配**：默认连接/响应超时可能过长，用 `spring.cloud.gateway.httpclient.*` 调整。
6. **跨域**：前后端分离时用 `spring.cloud.gateway.globalcors` 统一配置，不要在业务服务里各配一套。
7. **不要用网关做重型业务**：过滤器里做数据库查询会占用 Netty 事件循环，必要时切到 `Schedulers.boundedElastic()`。

## 7. 面试常问

1. Gateway 和 Zuul 1 的区别？——Zuul 1 基于 Servlet 阻塞模型，Gateway 基于 WebFlux 非阻塞，性能与长连接支持更好。
2. 断言（Predicate）和过滤器（Filter）的区别？——断言决定"这个请求走哪条路由"，过滤器负责"转发前后做什么"。
3. 怎么实现灰度发布？——自定义 GlobalFilter 读请求头/用户标签，配合 `ReactiveLoadBalancer` 选择实例，或基于 Nacos 元数据路由。
4. 网关怎么做统一鉴权？——GlobalFilter 里解析 token，校验失败直接 `exchange.getResponse().setComplete()` 返回 401，不再往下转发。
