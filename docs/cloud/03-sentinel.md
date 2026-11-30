# 03 Sentinel：流控、熔断、降级

## 1. 它解决什么问题

微服务调用链上，一个慢接口会像多米诺骨牌一样拖垮整条链路（雪崩）。Sentinel 提供四件事：

| 能力 | 解决什么 | 典型场景 |
|---|---|---|
| 流量控制（Flow） | 请求太多把服务打挂 | 秒杀接口限 QPS、线程数 |
| 熔断降级（Degrade） | 下游持续失败还一直调用 | 第三方接口超时后快速失败 |
| 系统自适应保护 | 整体负载过高时兜底 | CPU/RT/并发线程数超阈值 |
| 热点参数限流 | 某个参数值被打爆 | 单个商品 ID 被刷 |

## 2. 核心概念（读懂这几个词就能上手）

- **资源（Resource）**：被保护的对象。可以是任意代码块（`@SentinelResource`），也可以是 URL（Web 接口自动埋点），网关里则是路由/API 分组。
- **规则（Rule）**：作用在资源上的策略，如"QPS > 5 就拒绝"。
- **Entry**：一次调用进入资源时创建的统计入口，Sentinel 用滑动窗口统计 QPS/RT。
- **流控效果**：快速失败（默认）、Warm Up（预热，冷启动防打爆）、排队等待（匀速通过）。
- **熔断策略**：慢调用比例、异常比例、异常数；熔断后进入 OPEN 状态，时间窗口过后半开试探。

## 3. 本项目怎么接的

### 3.1 服务端依赖与配置

```xml
<dependency>
    <groupId>com.alibaba.cloud</groupId>
    <artifactId>spring-cloud-starter-alibaba-sentinel</artifactId>
</dependency>
```

`application-cloud.yaml`：

```yaml
spring:
  cloud:
    sentinel:
      enabled: true
      eager: true                       # 启动即连接 dashboard，否则第一次访问才连
      transport:
        dashboard: 192.168.1.25:8858
        port: 18719                     # 客户端与 dashboard 通信端口，容器部署必须可达
```

> `eager: false`（默认）时，Sentinel 采用懒加载，应用启动后 dashboard 里看不到应用，第一次请求后才出现。学习阶段建议 `true`。

### 3.2 Dashboard

- 地址：`http://192.168.1.25:8858`，账号 `sentinel/sentinel`
- 容器：`bladex/sentinel-dashboard:1.8.6`，在 `/data/cloud/infra`
- 规则默认保存在 dashboard 内存中，**重启即丢**，生产必须持久化（见第 4 节）
- 说明：若规则来自 Nacos 数据源，则"改 Nacos 立即生效"和"重启后自动恢复"同时成立——前者靠 datasource 监听推送，后者靠启动时重新拉取。两者不矛盾，详见 4.1。

### 3.3 业务代码限流样例

```java
@Service
public class DemoService {

    // value=资源名；blockHandler 处理被限流；fallback 处理业务异常
    @SentinelResource(value = "queryData",
            blockHandler = "queryBlocked",
            fallback = "queryFallback")
    public String queryData(String id) {
        if ("error".equals(id)) {
            throw new RuntimeException("模拟业务异常");
        }
        return "ok:" + id;
    }

    // 签名要与原方法一致，最后多一个 BlockException
    public String queryBlocked(String id, BlockException ex) {
        return "被限流了:" + id;
    }

    public String queryFallback(String id, Throwable t) {
        return "降级了:" + id;
    }
}
```

然后在 dashboard「簇点链路」找到 `queryData`，「+流控」设置 QPS=2，用压测工具连续请求即可看到 `被限流了`。

### 3.4 自定义返回（不写代码的方式）

Web 接口被限流默认返回 `Blocked by Sentinel (flow limiting)` 文本，可以在配置中统一成 JSON：

```yaml
spring:
  cloud:
    sentinel:
      web-context-unify: false    # 关闭 URL 层级收敛，避免所有接口算成一个资源
```

```java
@Configuration
public class SentinelWebConfig {
    @PostConstruct
    public void init() {
        WebCallbackManager.setUrlBlockHandler((req, resp, ex) -> {
            resp.setStatus(429);
            resp.setContentType("application/json;charset=UTF-8");
            resp.getWriter().write("{\"code\":429,\"message\":\"请求过于频繁，请稍后重试\"}");
        });
    }
}
```

## 4. 规则持久化到 Nacos（生产必备）

### 4.1 规则改完多久生效？为什么还会提"重启加载"

| 规则来源 | 修改后生效方式 | 重启后 |
|---|---|---|
| Dashboard 内存 | 立即推送到客户端 | **丢失**（内存态） |
| Nacos 数据源 | 监听 Nacos 变更，**秒级推送**到客户端 | **自动重新拉取**，不丢 |

所以"规则存 Nacos、网关重启自动加载"描述的是**重启恢复能力**，不代表"必须重启才生效"。
实际测试中改 Nacos 后 1~3 秒即生效，与这个机制完全一致。

> 约定：规则以 Nacos 为准，Dashboard 只看不写（Dashboard 的修改不会回写 Nacos）。

Dashboard 推送的规则默认只存在内存。让规则落 Nacos，重启不丢：

```xml
<dependency>
    <groupId>com.alibaba.csp</groupId>
    <artifactId>sentinel-datasource-nacos</artifactId>
</dependency>
```

```yaml
spring:
  cloud:
    sentinel:
      datasource:
        flow:
          nacos:
            server-addr: 192.168.1.25:8848
            username: nacos
            password: Sjsj@2026
            data-id: sjsj-sentinel-flow
            group-id: DEFAULT_GROUP
            data-type: json
            rule-type: flow
```

Nacos 中 `sjsj-sentinel-flow` 内容示例：

```json
[
  {
    "resource": "queryData",
    "limitApp": "default",
    "grade": 1,
    "count": 5,
    "strategy": 0,
    "controlBehavior": 0,
    "clusterMode": false
  }
]
```

字段含义：`grade=1` 是 QPS（0 是线程数）；`count=5` 是阈值；`strategy=0` 直接拒绝；`controlBehavior=0` 快速失败。

> 注意：接入 datasource 后，规则以 Nacos 为准，dashboard 里的修改**不会**回写 Nacos（除非改造 dashboard 的 push 模式）。

## 5. 验证

```bash
# 1. 应用是否注册到 dashboard：打开控制台看左侧应用列表
# 2. 压测触发限流（示例 QPS=2）
for i in $(seq 1 20); do curl -s http://127.0.0.1:8193/sjsj-ht/xxx; done

# 3. 观察被限流响应 429 / 自定义文案
```

网关层的限流单独说明：见 [04-gateway.md](./04-gateway.md) 与 `sjsj-gateway/doc/sentinel/README.md`（已实测 50 并发 200 次请求中约 166 次返回 429）。

## 6. 注意事项

1. **规则会丢**：dashboard 规则默认内存态，重启清空。生产用 Nacos 持久化。
2. **`web-context-unify`**：默认 `true` 时 URL 资源会按 context 收敛，导致限流粒度不对；需要按接口限流时设为 `false`。
3. **`@SentinelResource` 必须走 Spring 代理**：同类内部方法调用注解不生效。
4. **blockHandler 签名规则**：参数列表与被保护方法一致，末尾多一个 `BlockException`，返回值类型一致，且必须是 `public`。
5. **熔断不是重试**：熔断是快速失败，别和 Feign 自动重试叠加，否则保护效果被抵消。
6. **客户端端口 18719**：容器部署时如果 dashboard 无法回连，规则推送会失效，确保该端口在容器网络内可达（本环境容器同网络，正常）。
7. **限流阈值不是拍脑袋**：先压测拿到单机容量，再按 70% 设定。

## 7. 为什么规则要存 Nacos？控制台里为什么看不到？

这是使用 Sentinel 最常见的困惑，先把机制说清楚。

### 7.1 Sentinel 自己不存储规则，是设计选择

- Sentinel 客户端把规则放在**进程内存**里，用滑动窗口做统计与判定，这是它高性能的前提。
- Dashboard 只是"规则编辑 + 下发"的控制台，**开源版不提供规则库**，重启 Dashboard 不影响客户端已生效的规则，但 Dashboard 自己也不保存历史。
- 官方定位是"弱依赖"：即使配置中心挂了，应用仍能用内存里的最后一次规则继续跑，不会因为 Sentinel 挂了把业务拖死。

所以"规则不落库、必须外部存储"不是实现偷懒，而是它刻意不做强中心。官方文档把方案称为 **push 模式数据源**：Nacos / ZooKeeper / Apollo / Redis / 本地文件都行，Nacos 是国内最常用的一种。

### 7.2 为什么 Nacos 里改了规则，控制台看不直观

两个原因叠加：

1. **控制台展示的是"它自己知道的规则"**：Dashboard 页面上的流控规则来自客户端上报/推送链路，不是直接读 Nacos。你在 Nacos 里手写 JSON，客户端会在 1~3 秒内拉到并生效，但 Dashboard 页面不一定会自动刷新显示。
2. **Nacos 里的规则是 JSON 字段**：字段名（`resource`、`grade`、`count`、`controlBehavior`…）必须对照文档看，确实不如表单直观。

### 7.3 三种改善方式（按投入从低到高）

| 方式 | 做法 | 适用 |
|---|---|---|
| A. Nacos 为唯一来源（当前做法） | 规则写成 JSON，按本文 5.x 的字段表维护；改完 1~3 秒生效 | 学习、模板、需要版本化和评审 |
| B. Dashboard 编辑 + Nacos 持久化 | 客户端配置 Nacos 数据源后，在 Dashboard 的"流控规则"页直接加规则，规则会推给客户端并写回 Nacos | 想可视编辑，又不想丢规则 |
| C. 换成商业版 / 换技术方案 | 阿里云 MSE 提供可视化 + 持久化；或网关层改用 Spring Cloud Gateway 的 `RequestRateLimiter`（规则在配置文件里，配合 Redis） | 团队多人维护、规则量大 |

**建议**：当前阶段用 A（可版本化、可评审、和模板一起走 Git）；等封版整体升级时，再评估 B 或 C。网关的限流规则数量通常不多，B 已经够用。

### 7.4 本项目目前的实际状态

- 网关规则：Nacos 的 `sjsj-gateway-gw-flow`、`sjsj-gateway-gw-api-group`、`sjsj-gateway-degrade`，客户端每 1~3 秒拉取。
- 业务服务规则：如需配置，Data ID 用 `sjsj-flow`（与 `spring.application.name` 对应）。
- 字段语义见本文 5.1（网关流控）/ 5.2（熔断）/ 5.3（普通流控）。

## 8. 面试常问

1. Sentinel 和 Hystrix 的区别？——Hystrix 基于线程池隔离，已停止维护；Sentinel 基于滑动窗口统计 + 信号量/线程数，支持流控、熔断、热点、系统保护，规则可动态推送。
2. Sentinel 的滑动窗口怎么实现？——`LeapArray` 把时间切成多个小窗口（默认 1s 分 2 个 500ms），统计时只聚合当前有效窗口，避免大窗口边界突刺。
3. 熔断后怎么恢复？——时间窗口结束后进入 HALF_OPEN，放一个请求试探，成功则关闭熔断，失败继续 OPEN。
4. 集群限流怎么做？——Token Server + Token Client 模式，需要独立部署 token server。
5. 网关限流和业务限流的区别？——网关限流在入口拦截，保护所有下游；业务限流保护自身资源（含非网关流量）。
