# 07 Prometheus + Grafana：指标监控

## 1. 与 SkyWalking 的分工（别混）

| | SkyWalking | Prometheus + Grafana |
|---|---|---|
| 关注 | 单次请求的链路（trace） | 一段时间内的数值趋势（metrics） |
| 数据 | span、调用树 | 计数器、仪表、直方图 |
| 典型问题 | "这个请求为什么慢" | "QPS 多少、P99 多少、堆内存是否增长" |
| 采集方式 | Agent 推送 | 服务端定时拉取（pull） |

两者互补：出问题先用 Grafana 看指标异常时间点，再用 SkyWalking 看那个时间点的具体链路。

## 2. 原理

```
应用暴露 /actuator/prometheus（文本格式）
        ▲ 每 15s 抓取（pull）
   Prometheus ──存储时序数据──▶ Grafana 查询（PromQL）──▶ 大盘
```

- **pull 模型**：Prometheus 主动抓，不用应用推。好处是应用无状态、目标存活状态一目了然（`up` 指标）。
- **时序数据模型**：`指标名{标签1="值",标签2="值"} 数值 时间戳`，例如
  `http_server_requests_seconds_count{application="sjsj",uri="/sjsj-ht/",status="200"} 42`
- **四种指标类型**：Counter（只增，如请求数）、Gauge（可增可减，如内存）、Histogram（分桶，算分位）、Summary。
- **PromQL 常用**：`rate(x[1m])` 求每秒速率、`sum by (label)(...)` 分组聚合、`histogram_quantile(0.95, ...)` 求 P95。

## 3. 应用侧改造（已落地）

1. 加依赖（sjsj 与 sjsj-gateway 都已加）：

```xml
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```

2. 暴露端点。

sjsj（`application-cloud.yaml`）：

```yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
  endpoint:
    prometheus:
      enabled: true
  metrics:
    tags:
      application: ${spring.application.name}   # 统一打标签，多实例可聚合
```

网关（`application.yaml`）同理，另外保留 `gateway` 端点用于查路由。

3. sjsj 有 context-path 与 Basic 认证：抓取路径为 `/sjsj-ht/actuator/prometheus`，且要带 `jingma/jingma`。

## 4. 部署（/data/cloud/monitor）

`prometheus/prometheus.yml`：

```yaml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: prometheus
    static_configs: [{ targets: ["localhost:9090"] }]

  - job_name: sjsj
    metrics_path: /sjsj-ht/actuator/prometheus
    basic_auth: { username: jingma, password: jingma }
    static_configs:
      - targets: ["sjsj-cloud:8090"]     # 容器名:容器内端口
        labels: { app: sjsj }

  - job_name: sjsj-gateway
    metrics_path: /actuator/prometheus
    static_configs:
      - targets: ["sjsj-gateway:9000"]
        labels: { app: sjsj-gateway }
```

`docker-compose.yml` 关键点：

```yaml
prometheus:
  image: prom/prometheus:v2.47.2
  command:
    - --config.file=/etc/prometheus/prometheus.yml
    - --storage.tsdb.retention.time=15d
    - --web.enable-lifecycle          # 支持热加载
  ports: ["9090:9090"]

grafana:
  image: grafana/grafana:9.5.20
  environment:
    - GF_SECURITY_ADMIN_PASSWORD=Sjsj@2026gf
    - GF_AUTH_ANONYMOUS_ENABLED=true  # 学习环境允许匿名只读
    - GF_AUTH_ANONYMOUS_ORG_ROLE=Viewer
  volumes:
    - ./grafana/provisioning:/etc/grafana/provisioning   # 数据源 + 大盘自动加载
    - ./grafana/dashboards:/var/lib/grafana/dashboards
  ports: ["3002:3000"]                # 3000 已被 gitea 占用，改用 3002
```

> Grafana 容器以 UID 472 运行。宿主机目录如果是 root 创建，会报 `GF_PATHS_DATA is not writable`，需要
> `chown -R 472:472 /data/cloud/monitor/grafana/data` 以及给 provisioning 目录 `chmod -R a+rX`。

## 5. 验证

```bash
# 抓取目标是否健康
curl -s "http://127.0.0.1:9090/api/v1/targets?state=active"
# 期望三条 up，health=up

curl -s "http://127.0.0.1:9090/api/v1/query?query=up"
# 期望 sjsj=1, sjsj-gateway=1, prometheus=1

# Grafana 是否加载了大盘
curl -s -u admin:Sjsj@2026gf "http://127.0.0.1:3002/api/search?type=dash-db"
```

浏览器：
- Prometheus：`http://192.168.1.25:9090`
- Grafana：`http://192.168.1.25:3002`（admin / Sjsj@2026gf，或匿名直接看）
- 大盘「sjsj-cloud 总览」：堆内存使用率、进程 CPU、HTTP QPS、P95 耗时、JVM 线程数、GC 暂停耗时

## 6. 排错

| 现象 | 原因 | 处理 |
|---|---|---|
| target `DOWN` | 容器不在同一网络 / 端口写错 | 用 `docker exec prometheus wget -qO- http://目标` 验证连通 |
| sjsj target 401 | 没配 basic_auth | 补 `basic_auth` |
| 指标为空 | 端点没暴露 / 没引 micrometer-registry-prometheus | 检查 `/actuator/prometheus` 是否 200 |
| 指标名找不到 | 路径或 context-path 不对 | `curl` 端点看实际指标名 |
| Grafana 无数据 | 数据源地址写错 | 容器内用 `http://prometheus:9090`，不是 localhost |
| 改了配置不生效 | 未 reload | `curl -X POST http://127.0.0.1:9090/-/reload` |

## 7. 注意事项

1. **抓取路径的 context-path**：这是最容易错的地方，sjsj 必须带 `/sjsj-ht`。
2. **标签要有区分度**：`application` + `instance`，否则多实例数据会互相覆盖（同标签同时间点只保留一条）。
3. **不要用 Gauge 存累计值、不要用 Counter 存会减少的值**，否则 `rate()` 会出现负数尖刺。
4. **保留期与磁盘**：`--storage.tsdb.retention.time=15d` 要配合磁盘容量，指标量大的时候先降采样。
5. **生产要加告警**：Prometheus 本身只采集，告警规则（`alert.rules.yml`）+ Alertmanager 才负责通知。
6. **不要用 `*` 暴露所有 actuator 端点**：`env`、`heapdump` 会泄露配置与内存快照，生产只开必要项。

## 8. 面试常问

1. Prometheus 为什么用 pull？——解耦、易于做服务发现与存活判断、避免应用侧重试风暴；短生命周期任务可用 Pushgateway 兜底。
2. `rate` 和 `irate` 的区别？——`rate` 取区间平均速率（平滑，适合告警），`irate` 取最后两个点（灵敏，适合看瞬时）。
3. 直方图怎么算 P99？——`histogram_quantile(0.99, sum by (le)(rate(http_server_requests_seconds_bucket[5m])))`，注意必须先按 `le` 聚合。
4. 和 Zabbix 的区别？——Zabbix 面向主机/设备、推拉结合、告警强；Prometheus 面向云原生动态环境，标签模型 + 服务发现更灵活。
