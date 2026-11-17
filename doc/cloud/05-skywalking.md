# 05 SkyWalking：分布式链路追踪

## 1. 它解决什么问题

一次请求经过网关 → 服务 A → 服务 B → 数据库，出问题时你在哪个日志里找？SkyWalking 把一次请求在各服务里的完整调用路径、每段耗时、异常堆栈、SQL 记录下来，形成一条"链路"。

它是**无侵入**的：Java 应用只需在启动命令加 `-javaagent:skywalking-agent.jar`，不用改一行代码。

## 2. 三个角色

| 角色 | 作用 | 本项目端口 |
|---|---|---|
| Agent | 挂在每个 Java 进程上，字节码增强采集数据，异步上报 | 无（进程内） |
| OAP Server | 接收、聚合、写入存储 | 11800（gRPC 上报）/ 12800（HTTP/UI 查询） |
| UI | 可视化查询 | 8080 |
| Storage | 数据落库，本项目用 Elasticsearch | 9200 |

## 3. 原理（trace / span 模型）

```
traceId = 一个全局唯一 ID，贯穿整条链路
span    = 链路中的一段（一次 RPC、一次 DB 查询、一次缓存访问）
        每个 span 记录：操作名、开始时间、耗时、状态、父 span
```

Agent 在入口（HTTP 请求）创建 EntrySpan，在出口（Feign 调用、JDBC）创建 ExitSpan，并通过 HTTP Header（`sw8`）把 traceId 传给下游。OAP 按 traceId 聚合成调用树。

关键理解：**链路追踪的核心是"传递上下文"**。HTTP 调用靠 header，MQ 靠消息头，线程池要靠 `@TraceCrossThread` 或上下文透传，否则链路会断。

## 4. 本项目的接入方式

sjsj 镜像的 Dockerfile：

```dockerfile
COPY skywalking-agent /opt/skywalking-agent
ENTRYPOINT ["java",
  "-javaagent:/opt/skywalking-agent/skywalking-agent.jar",
  "-cp", "sjsj.jar:lib/*", "cn.benma666.sjsj.SjsjApplication",
  "--spring.config.additional-location=./"]
```

compose 中通过环境变量指定服务名与上报地址：

```yaml
environment:
  - SW_AGENT_NAME=sjsj-cloud
  - SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800
```

网关同理（`SW_AGENT_NAME=sjsj-gateway`，agent 目录只读挂载）。
服务名决定 UI 里显示的应用名，**建议用英文**。

## 5. 部署（/data/cloud/skywalking）

```yaml
elasticsearch:   # 同时作为学习用 ES
  image: elasticsearch:7.17.10
  environment:
    - discovery.type=single-node
    - xpack.security.enabled=true      # 已开启认证
    - "ES_JAVA_OPTS=-Xms1g -Xmx1g"
  ports: ["9200:9200"]                 # 对外暴露，便于学习和 Kibana

oap:
  image: apache/skywalking-oap-server:9.7.0
  environment:
    - SW_STORAGE=elasticsearch
    - SW_STORAGE_ES_CLUSTER_NODES=elasticsearch:9200
    - SW_ES_USER=elastic              # 变量名是 SW_ES_USER/SW_ES_PASSWORD，不是 SW_STORAGE_ES_USER
    - SW_ES_PASSWORD=Sjsj@2026es
  ports: ["11800:11800", "12800:12800"]

ui:
  image: apache/skywalking-ui:9.7.0
  environment:
    - SW_OAP_ADDRESS=http://oap:12800
  ports: ["8080:8080"]
```

> ES 开启 `xpack.security` 后，OAP 必须带账号密码，否则表现为"服务注册到 UI 了，但没有链路数据"，OAP 日志里能看到 401/Unauthorized。

## 6. 验证

```bash
# 1. UI 可访问
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:8080

# 2. 数据确实写到 ES（有 sw_ 索引）
curl -s -u elastic:Sjsj@2026es "http://127.0.0.1:9200/_cat/indices" | grep sw_

# 3. 产生一次请求后，UI 中查看
curl -s http://192.168.1.25:9000/sjsj-ht/
```

UI 检查点（`http://192.168.1.25:8080`）：
- 服务列表出现 `sjsj-cloud`、`sjsj-gateway`
- 「追踪」里能看到 trace，点开有 span 树（网关 → 业务服务）
- 「拓扑图」能看到服务间调用关系

## 7. 常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| UI 里没有服务 | Agent 没挂上 / 服务名没配 | 检查启动命令 `-javaagent`、`SW_AGENT_NAME` |
| 有服务但无链路 | OAP 写 ES 失败 | 检查 `SW_ES_USER/SW_ES_PASSWORD` |
| 链路在 Feign 处断开 | 上下文未透传 / 用了自定义 HTTP 客户端 | 用官方 Feign 插件、确保 agent 插件目录完整 |
| 数据延迟 | Agent 异步批量上报 | 正常现象，等 10~30 秒 |
| 磁盘涨得快 | 采样全量 + 无 TTL | 配采样率 `agent.sample_n_per_3_secs`、ES 索引 TTL |

## 8. 注意事项

1. **Agent 版本要与 OAP 版本匹配**（本项目都是 9.7.0），跨大版本会出现协议不兼容。
2. **`SW_AGENT_NAME` 不要用中文**，否则 UI 与告警里会出现乱码/编码问题。
3. **容器内 agent 配置目录要可写**，否则日志写不出；本项目给 `SW_LOGGING_DIR=/tmp/skywalking-logs`。
4. **性能开销**：全量采集有 3%~8% 的额外开销，生产可开采样。
5. **不要把它当日志系统**：链路追踪存的是 span，不是业务日志；日志检索用 Kibana/ELK。
6. **traceId 回填到日志**：logback 里用 `%X{tid}` 可以把 traceId 打进业务日志，排查时能直接串起来。

## 9. 告警怎么读：以 `p50>1000` 为例

典型告警：

```
Message: Percentile response time of service sjsj-cloud alarm in 3 minutes of last 10 minutes,
due to more than one condition of p50>1000,p75>1000,p90>1000,p95>1000,p99>1000
```

逐段翻译：

| 片段 | 含义 |
|---|---|
| `Percentile response time` | 响应时间百分位告警（不是错误率） |
| `service sjsj-cloud` | 服务维度，服务名来自 `SW_AGENT_NAME` |
| `in 3 minutes of last 10 minutes` | 最近 10 分钟里，有 3 分钟满足条件才触发（避免抖动误报） |
| `p50>1000 ... p99>1000` | 从 50 分位到 99 分位全部超过 1000ms |

**关键判断：p50 也 >1000，说明窗口内至少一半请求都慢。** 但这不代表服务一直慢——如果窗口内样本很少（比如只有 2~3 个请求），一个 40 秒的长请求就能把所有百分位一起拉高。

### 9.1 本项目的实际情况

实测（2026-11-14，修复后）：

```
POST /sjsj-ht/default   0.25s / 0.02s / 0.01s
GET  /sjsj-ht/actuator/health  0.30s
```

平时都在 300ms 内。这条告警对应的时间段（14:20~14:30）正好在做：

1. `/demo/seata/hold?seconds=40` —— 这是一个**故意**持 40 秒的全局事务演示接口；
2. 容器因依赖冲突反复重启，重启期间的请求一直挂到超时。

所以它是"演示接口 + 重启窗口"造成的统计假象，不是真实性能问题。

### 9.2 排查顺序

1. UI → Service → 选 `sjsj-cloud` → **Endpoint** 列表按响应时间排序，看是哪个接口慢。
2. 点进慢接口 → **Trace** 找到具体 traceId，看慢在哪个 span（DB、Feign、外部调用）。
3. 看是不是 `hold` 这类长连接接口，或发布/重启时间窗。

### 9.3 阈值怎么调

规则在 OAP 的 `config/alarm-settings.yml`：

```yaml
service_resp_time_rule:
  metrics-name: service_resp_time
  op: ">"
  threshold: 1000        # 单位 ms
  period: 10             # 统计 10 分钟
  count: 3               # 连续 3 分钟满足才告警
  silence-period: 5      # 5 分钟内不重复告警
```

建议：模板/学习阶段把 `threshold` 调到 **2000**，并保留 `count: 3`；正式对外时按 SLA 再收紧。改完重启 OAP 生效。

## 10. 面试常问

1. SkyWalking 和 Zipkin 的区别？——SkyWalking 无侵入（字节码增强）、自带存储与 UI、支持拓扑和指标；Zipkin 需要 Brave/Sleuth 埋点。
2. 采样怎么做？——头部采样（入口决定是否采）/ 尾部采样（按错误率采）；SkyWalking 默认支持按速率采样。
3. 链路数据量太大怎么办？——降采样、缩短保留期、按服务分级采集、只保留慢请求与异常请求。
4. traceId 怎么跨线程传递？——SkyWalking 的 `ContextManager` 提供跨线程包装，线程池任务需包装后再提交。
