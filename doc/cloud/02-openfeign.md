# 02 OpenFeign：服务间调用

## 1. 它解决什么问题

微服务之间要互相调用。手写 `RestTemplate` 的问题：URL 写死、要自己做服务发现、要自己序列化/反序列化、要自己处理超时重试。OpenFeign 把"调用远程服务"伪装成"调用本地接口"。

```java
// 没有 Feign：URL、服务发现、序列化全要自己写
String url = "http://" + discoveryClient.getInstances("sjsj-gateway").get(0).getUri() + "/gw/ping";
String r = restTemplate.getForObject(url, String.class);

// 有 Feign：声明接口即可
@FeignClient(name = "sjsj-gateway", path = "/gw")
public interface GatewayFeignClient {
    @GetMapping("/ping")
    String ping();
}
```

## 2. 原理（三层，缺一不可）

```
接口方法调用
   ↓ ① Feign 动态代理：把注解翻译成 HTTP 请求（方法 → 路径/参数/请求头）
   ↓ ② Spring Cloud LoadBalancer：按服务名从 Nacos 拿到实例列表，选一个（默认轮询）
   ↓ ③ HTTP 客户端：真正发请求（默认 HttpURLConnection，可换 OkHttp/Apache HttpClient）
```

关键理解：**Feign 自己不做服务发现**，它把服务名交给 LoadBalancer，LoadBalancer 再去 Nacos 查实例。所以 `spring-cloud-starter-loadbalancer` 必须一起引入，否则 `lb://` 无法解析。

## 3. 本项目的落地代码

`src/main/java/cn/trimdata/sjsj/cloud/`：

```java
// 1) 只在 cloud profile 开启 Feign 扫描，保证单体模式零依赖
@Configuration
@Profile("cloud")
@EnableFeignClients(basePackages = "cn.trimdata.sjsj.cloud")
public class CloudFeignConfig {}
```

```java
// 2) 声明式客户端：name 就是 Nacos 中的服务名
@FeignClient(name = "sjsj-gateway", path = "/gw")
public interface GatewayFeignClient {
    @GetMapping("/ping")
    String ping();
}
```

```java
// 3) 使用处像调本地方法一样
@RestController
@RequestMapping("/custom/feign")
@Profile("cloud")
public class FeignDemoController {
    @Resource private GatewayFeignClient gatewayFeignClient;

    @GetMapping("/ping")
    public String ping() {
        return gatewayFeignClient.ping();
    }
}
```

依赖（sjsj/pom.xml）：

```xml
<dependency>
    <groupId>org.springframework.cloud</groupId>
    <artifactId>spring-cloud-starter-openfeign</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.cloud</groupId>
    <artifactId>spring-cloud-starter-loadbalancer</artifactId>
</dependency>
```

## 4. 验证

```bash
# 通过 sjsj 的 Feign 示例接口间接调用网关
curl -s http://127.0.0.1:8193/sjsj-ht/custom/feign/ping
# 期望返回网关 /gw/ping 的 JSON：{"service":"sjsj-gateway","time":...}
```

如果返回 500，按顺序排查：Nacos 里有没有 `sjsj-gateway` 实例 → 两个容器是否在同一网络 → 网关的 `/gw/ping` 是否存在。

## 5. 常用配置（推荐在 cloud profile 中加）

```yaml
feign:
  client:
    config:
      default:                 # 对所有 FeignClient 生效
        connectTimeout: 2000   # 连接超时（毫秒）
        readTimeout: 5000      # 读超时
        loggerLevel: basic     # none/basic/headers/full，basic 只记方法、URL、状态码
  compression:
    request:
      enabled: true
    response:
      enabled: true
```

日志级别还要在 logback 里打开：`logging.level.cn.trimdata.sjsj.cloud: debug`。

## 6. 注意事项（都是实际会踩的）

1. **路径拼接**：`@FeignClient(path="/gw")` + `@GetMapping("/ping")` → `/gw/ping`。如果目标服务有 context-path（比如 sjsj 是 `/sjsj-ht`），Feign 的 `path` 要把它算进去，否则 404。
2. **GET 请求别传对象**：Feign 会把对象当请求体，GET 带 body 部分服务端会忽略。用 `@SpringQueryMap` 或逐个 `@RequestParam`。
3. **`@FeignClient` 的 name 必须与 Nacos 注册名完全一致**，包括大小写和连字符。本项目注册名是 `sjsj` / `sjsj-gateway`。
4. **不要在 Feign 接口上加 `@RequestMapping` 类级注解又加 path**，容易拼出双斜杠。
5. **超时是必配项**：默认读超时较长，一旦下游卡住会拖垮调用方线程池。配合 Sentinel 做熔断。
6. **重试要谨慎**：写操作（下单、扣款）乱重试会造成重复提交。需要幂等或不做自动重试。
7. **循环依赖调用**：A 调 B、B 调 A 时要特别小心超时和熔断，否则线程互相占满。

## 7. 面试常问

1. Feign 和 RestTemplate 的区别？——Feign 是声明式（接口 + 注解），内置负载均衡与编码解码，代码可读性更好；RestTemplate 是编程式，需要自己拼 URL。
2. Feign 如何实现负载均衡？——委托给 Spring Cloud LoadBalancer，默认轮询策略，可自定义 `ReactorServiceInstanceLoadBalancer`。
3. Feign 和 Dubbo 的区别？——Feign 基于 HTTP（文本协议，通用但开销大），Dubbo 基于 TCP + 二进制序列化（性能高，但需要 RPC 生态）。
4. Feign 怎么容错？——Sentinel 适配（`feign.sentinel.enabled=true`）+ `fallback` / `fallbackFactory`。
