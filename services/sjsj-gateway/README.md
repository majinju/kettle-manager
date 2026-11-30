# sjsj-gateway（数据世界统一网关）

基于 Spring Cloud Gateway 的微服务统一入口，把外部请求路由到 Nacos 中注册的业务服务，并在入口处做限流与熔断。

## 1. 背景

sjsj 从单体升级为微服务后，前端不能直连每个服务（地址会变、跨域、鉴权分散）。需要一层统一入口：路由、限流、跨域、鉴权扩展点、灰度能力。

为什么用 Spring Cloud Gateway 而不是 Nginx 或 Zuul：

- 与 Spring 生态一致，可直接从 Nacos 读服务实例（`lb://`）
- 基于 WebFlux + Netty 非阻塞，性能优于 Zuul 1
- 可以用 Java 写过滤器实现业务逻辑（Nginx 做不到动态服务发现 + 业务过滤器）

## 2. 作用

- 路由：`/sjsj-ht/**` → `lb://sjsj`（从 Nacos 取实例，自动负载均衡）
- 限流：按路由 / API 分组限流，规则存 Nacos，秒级生效（Sentinel Gateway 适配）
- 熔断降级：下游异常时快速失败，返回统一 429/降级 JSON
- 扩展点：全局鉴权过滤器、请求日志、跨域配置

## 3. 技术栈

| 项 | 版本 |
|---|---|
| Spring Boot | 2.7.12 |
| Spring Cloud | 2021.0.8 |
| Spring Cloud Alibaba | 2021.0.5.0 |
| Sentinel Dashboard | 1.8.6 |
| JDK | 21 |
| 端口 | 9000 |

> 网关基于 WebFlux，**不能引入 `spring-boot-starter-web`**（与 MVC 冲突会直接启动失败）。

## 4. 配置说明

`src/main/resources/application.yaml`：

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
          uri: lb://sjsj              # 服务名，不要写 IP
          predicates:
            - Path=/sjsj-ht/**        # 必须包含业务服务的 context-path
```

限流与降级（规则持久化在 Nacos）：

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
        fallback:
          mode: response
          response-status: 429
          response-body: '{"code":429,"message":"请求过于频繁，请稍后重试"}'
      datasource:
        gw-flow:      { data-id: sjsj-gateway-gw-flow,      rule-type: gw-flow }
        gw-api-group: { data-id: sjsj-gateway-gw-api-group, rule-type: gw-api-group }
        degrade:      { data-id: sjsj-gateway-degrade,      rule-type: degrade }
```

监控端点：

```yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,gateway,prometheus
  endpoint:
    prometheus:
      enabled: true
  metrics:
    tags:
      application: ${spring.application.name}
```

## 5. 本地运行

```bash
# JDK21
mvn clean package -DskipTests
java -jar target/sjsj-gateway-0.4.0-SNAPSHOT.jar
```

依赖 nacos（默认 `192.168.1.25:8848`），可用环境变量覆盖：`NACOS_ADDR`、`NACOS_USERNAME`、`NACOS_PASSWORD`、`SENTINEL_DASHBOARD`、`SERVER_PORT`。

## 6. Docker 部署

`Dockerfile`（agent 运行时挂载，避免镜像膨胀）：

```dockerfile
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY sjsj-gateway.jar app.jar
ENV SW_AGENT_NAME=sjsj-gateway \
    SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800
EXPOSE 9000
ENTRYPOINT ["java", "-javaagent:/opt/skywalking-agent/skywalking-agent.jar", "-jar", "/app/app.jar"]
```

```bash
# 打包
mvn clean package -DskipTests

# 同步
scp target/sjsj-gateway-0.4.0-SNAPSHOT.jar root@192.168.1.25:/data/cloud/gateway/sjsj-gateway.jar

# 构建启动（agent 目录是只读挂载，复用 sjsj 的 agent）
ssh root@192.168.1.25 'cd /data/cloud/gateway && docker compose up -d --build'
```

注意：改了 jar 之后如果 `docker compose up -d` 只显示 `Running`，需要 `docker compose up -d --force-recreate` 才会加载新包。

## 7. 测试与验证

```bash
# 1. 网关存活
curl -s http://192.168.1.25:9000/actuator/health

# 2. 路由列表
curl -s http://192.168.1.25:9000/actuator/gateway/routes

# 3. 转发（401 = 已转发到业务服务，被业务安全框架拦截，正常）
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:9000/sjsj-ht/

# 4. Feign 回环测试（sjsj 通过 nacos 调网关 /gw/ping）
curl -s http://192.168.1.25:8193/sjsj-ht/custom/feign/ping

# 5. 限流（规则 count=2 时连续请求）
for i in $(seq 1 15); do curl -s -o /dev/null -w "%{http_code} " http://192.168.1.25:9000/sjsj-ht/; done
```

实测结果：路由转发正常；限流开启后 15 次请求中 13 次返回 429，响应体为统一 JSON。

限流的完整规则说明（按接口、按全部接口、并发控制、熔断降级等场景）见 [`doc/sentinel/README.md`](./doc/sentinel/README.md)。

## 8. 注意事项

1. **路由断言要带 context-path**：sjsj 是 `/sjsj-ht`，断言写 `/sjsj/**` 会 404。
2. **服务名大小写**：`lb://sjsj` 必须与 Nacos 注册名完全一致。
3. **不能引 MVC**：加了 `spring-boot-starter-web` 会报 `Spring MVC found on classpath, which is incompatible with Spring Cloud Gateway`。
4. **网关限流不保护直连流量**：绕过网关直接访问 8090 的请求不受网关规则约束，业务侧仍需自己的 Sentinel 规则。
5. **Sentinel 客户端端口 18719**：容器部署要确保 dashboard 可回连，否则规则推送失效。
6. **`lb://` 需要 LoadBalancer**：缺少 `spring-cloud-starter-loadbalancer` 会报 `Unable to find instance for sjsj`。
7. **超时配置**：`spring.cloud.gateway.httpclient.connect-timeout / response-timeout`，默认值偏长，容易把线程占满。
