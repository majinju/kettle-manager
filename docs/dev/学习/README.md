# sjsj Spring Cloud 体系说明（总览）

> ⚠️ 本文是**组件原理学习资料**；文中涉及的 `/data/cloud` + `cloudctl.sh/ps1` 是旧分散部署架构的用法（已失效）。当前实际部署见 `docs/README.md` 第四节：单 compose + `docs/deploy/deploy.ps1`（本地）/`deploy.sh`（服务器）。原理部分仍有效。
> 面向读者：会 Java / Spring Boot，但没做过 Spring Cloud 的同学。
> 目标：读完之后能说清每个组件"解决什么问题、怎么工作、怎么部署、怎么验证"，并能在全新服务器上把这套环境完整跑起来。

## 1. 从单体到微服务，到底变了什么

单体 Spring Boot 应用里，所有功能都在一个进程：调用本地方法、共用一个 `application.yml`、共用一个数据库连接池、出问题看一个日志文件。

拆成微服务后，原来"进程内"的事情全部变成"跨网络"的事情，于是凭空多出这些问题：

| 单体时代 | 微服务时代 | 对应组件 |
|---|---|---|
| 本地 `new` 一个对象调方法 | 通过 HTTP/RPC 调另一个进程 | OpenFeign + LoadBalancer |
| 写死 `127.0.0.1:8080` | 实例 IP 会变、会扩缩容 | Nacos 注册中心 |
| 一个 `application.yml` | 几十个服务的配置要集中管理、动态改 | Nacos 配置中心 |
| 方法调用失败抛异常 | 网络超时、雪崩、重试放大 | Sentinel 熔断限流 |
| 用户直接访问应用 | 需要统一入口、鉴权、路由 | Spring Cloud Gateway |
| 一个日志文件查问题 | 一次请求跨 5 个服务，日志分散 | SkyWalking 链路追踪 |
| JVM 指标看一个进程 | 要看 N 个实例 | Prometheus + Grafana |
| 一个本地事务 | 跨库/跨服务事务 | Seata |
| 进程内事件 | 跨服务异步解耦 | Kafka |
| 一个应用的健康状态 | 一批应用的运行状态 | Spring Boot Admin |

**一句话理解**：Spring Cloud 不是"另一个框架"，而是把上面这些"分布式系统必然会遇到的问题"逐个给出标准解法的组件集合。

## 2. 本环境的整体架构

```
                                   ┌──────────────────────┐
   浏览器 / 客户端  ───────────────▶│  sjsj-gateway :9000  │  Spring Cloud Gateway（WebFlux）
                                   └──────────┬───────────┘
                                              │ lb://sjsj（从 Nacos 取实例）
                                   ┌──────────▼───────────┐
                                   │   sjsj-cloud :8193   │  业务服务（Boot 2.7 + JDK21）
                                   │   context: /sjsj-ht  │
                                   └──────────┬───────────┘
                                              │ Feign / JDBC
                        ┌─────────────────────┼─────────────────────┐
                        ▼                     ▼                     ▼
                 ┌────────────┐        ┌────────────┐        ┌────────────┐
                 │   MySQL    │        │   Kafka    │        │   Seata    │
                 │ 3306       │        │  9092      │        │ 8081/8093  │
                 └────────────┘        └────────────┘        └────────────┘

  支撑面（所有服务共用）：
  ┌──────────┐ ┌──────────┐ ┌───────────────┐ ┌──────────────┐ ┌─────────────┐
  │ Nacos    │ │ Sentinel │ │ SkyWalking    │ │ Prometheus   │ │ Boot Admin  │
  │ 8848     │ │ 8858     │ │ 8080/11800    │ │ 9090 + 3002  │ │ 8092        │
  └──────────┘ └──────────┘ └───────┬───────┘ └──────────────┘ └─────────────┘
                                    ▼
                             ┌──────────────┐
                             │ Elasticsearch│ 9200（同时作为学习环境）
                             │ + Kibana 5601│
                             └──────────────┘
```

所有容器接入同一个 Docker 网络 `sjsj-cloud-net`，容器之间用**容器名**互访（`nacos:8848`、`kafka:9092`、`sjsj-cloud:8090`）。

## 3. 组件清单（端口 / 账号 / 目录）

> 服务器目录统一为 `/data/cloud/<组件>`，不存在历史目录兼容层，所有脚本与文档都按此路径。

| 组件 | 作用 | 宿主机端口 | 账号 | 服务器目录 |
|---|---|---|---|---|
| Nacos | 注册中心 + 配置中心 | 8848 / 9848 / 9849 | nacos / Sjsj@2026 | /data/cloud/infra |
| Sentinel Dashboard | 流控 / 熔断控制台 | 8858 | sentinel / sentinel | /data/cloud/infra |
| sjsj-admin | Spring Boot Admin 监控中心 | 8092 → 8091 | admin / admin123 | /data/cloud/admin |
| sjsj-gateway | 统一网关 | 9000 | 无 | /data/cloud/gateway |
| sjsj-cloud | 业务服务（cloud profile） | 8193 → 8090 | jingma / jingma | /data/cloud/app |
| sjsj-web | 前端（Nginx） | 8096 → 80 | 无 | /data/cloud/web |
| SkyWalking UI/OAP | 链路追踪 | 8080 / 11800 / 12800 | 无 | /data/cloud/skywalking |
| Elasticsearch | 存储（SkyWalking 存储 + 学习用） | 9200 | elastic / Sjsj@2026es | /data/cloud/skywalking |
| Kibana | ES 的可视化 / Dev Tools | 5601 | elastic / Sjsj@2026es | /data/cloud/skywalking |
| Prometheus | 指标采集 | 9090 | 无 | /data/cloud/monitor |
| Grafana | 指标大盘 | 3002 → 3000 | admin / Sjsj@2026gf | /data/cloud/monitor |
| Seata Server / 控制台 | TC + naming-server | 8093 → 8091 / 8081 → 8081 | 控制台 jingma / Sjsj@2026Seata | /data/cloud/seata |
| Kafka | 消息队列（KRaft，无 ZK） | 9092 | 无 | /data/cloud/kafka |
| Kafka-UI | Kafka 可视化 | 8095 → 8080 | 无 | /data/cloud/kafka |

端口使用原则：**新组件一律避开已占用端口**（8080/8090/8091/8190/8191/3000/3001/3306/6379/8848…），并且内部端口不直接对外暴露时只做容器内访问。

### 模板化：项目分层与依赖归属

| 项目 | 定位 | 放什么 |
|---|---|---|
| `my-parent` | POM 基础管理 | 版本属性、dependencyManagement（BOM）、公共插件配置；不写业务代码 |
| `myutils` | 纯 Java 工具库 | 无 Spring 依赖的通用工具类 |
| `myutils-spring-boot-starter` | Spring 能力聚合 | Spring/Spring Boot/Spring Cloud 全部通用能力：Web、Security、Redis、Actuator、SBA Client、Nacos、Sentinel、OpenFeign、LoadBalancer、Prometheus、Kafka、Seata |
| `sjsj` | 上层业务模板 | 只依赖 `myutils-spring-boot-starter` 一个公共包，不再声明框架依赖 |

原则：**框架能力上提，业务项目只写业务**。新增一个云组件时，依赖加到 `myutils-spring-boot-starter`，版本加到 `my-parent`，`sjsj` 的 pom 不需要动。

业务项目唯一依赖：

```xml
<dependency>
    <groupId>cn.trimdata</groupId>
    <artifactId>myutils-spring-boot-starter</artifactId>
</dependency>
```

Kafka / Seata 等能力靠配置开关控制，未启用时不影响单体运行：`seata.enabled=false`（默认）、不配置 `spring.kafka.bootstrap-servers` 即不连 broker。

## 4. 启动顺序（有依赖关系，别乱）

1. MySQL（`mysql` 容器，nacos / seata / 业务库都依赖它）
2. `/data/cloud/skywalking`：ES → OAP → UI（compose 已声明 depends_on，但 ES 要先健康）
3. `/data/cloud/infra`：nacos → sentinel
4. `/data/cloud/admin`
5. `/data/cloud/app`：业务服务（启动时注册到 nacos）
6. `/data/cloud/gateway`（启动时从 nacos 拉实例列表）
7. `/data/cloud/seata`、`/data/cloud/kafka`、`/data/cloud/monitor`、`/data/cloud/web`（与业务无强依赖）

```bash
# 一键管理（推荐）：服务器上执行
cd /data/cloud
./cloudctl.sh start        # 按依赖顺序启动全部组件
./cloudctl.sh status       # 查看容器与端口
./cloudctl.sh verify       # 关键端点验收
./cloudctl.sh logs gateway 200
./cloudctl.sh deploy app   # 重新构建并强制重建某个组件

# 也可以逐个目录操作
cd /data/cloud/skywalking && docker compose up -d
cd /data/cloud/infra      && docker compose up -d
cd /data/cloud/admin      && docker compose up -d
cd /data/cloud/app        && docker compose up -d
cd /data/cloud/gateway    && docker compose up -d
cd /data/cloud/monitor    && docker compose up -d
cd /data/cloud/seata      && docker compose up -d
cd /data/cloud/kafka      && docker compose up -d
cd /data/cloud/web        && docker compose up -d
```

### 统一管理脚本说明

`/data/cloud/cloudctl.sh`（源码在 `doc/deploy/cloudctl.sh`）支持：

| 命令 | 作用 |
|---|---|
| `init` | 初始化：建目录、建 `sjsj-cloud-net`、检查 docker/compose、列出待执行 SQL |
| `status` | 容器状态 + 各端口 HTTP 探测 |
| `start/stop/restart [组件\|all]` | 按依赖顺序启停 |
| `logs <组件> [行数]` | 跟踪日志 |
| `build/deploy <组件\|all>` | 重建镜像 / 重建容器（含 `--force-recreate`） |
| `verify` | 全部关键端点 + Prometheus 抓取目标探测 |
| `backup [组件\|all]` | 备份各组件目录到 `/data/cloud/backup` |
| `restore <组件> <文件>` | 从备份恢复并重启组件 |
| `destroy [组件\|all]` | 停容器 + 删容器 + 删数据卷（临时环境用完即毁） |
| `prune` | 清理无用镜像与构建缓存 |

本地侧配套脚本：`doc/deploy/cloudctl.ps1`，负责"构建 + 归集 + 上传 + 调远端脚本"。

**本地归集目录 `dist/`（已加入 .gitignore）**，把新环境部署相关的分散资源按组件归到一起，人工可直接查看是否合理：

```
dist/
├── app/          sjsj.jar + lib/ + application*.yaml + Dockerfile + docker-compose.yml
├── gateway/      网关 jar + Dockerfile + compose
├── admin/        监控中心 jar + Dockerfile + compose
├── web/          前端 dist/ + nginx.conf + compose
├── infra/        Nacos / Sentinel 编排与初始化 SQL
├── monitor/      Prometheus / Grafana 配置与大盘 JSON
├── seata/        Seata 服务端配置 + 建表 SQL
├── kafka/        Kafka 编排
├── docs/         本目录全部文档
├── scripts/      服务器侧 cloudctl.sh
└── _packages/    pack 生成的离线部署包（tar.gz）
```

```powershell
# 只归集（不构建），用来人工检查 dist 内容
.\doc\deploy\cloudctl.ps1 -Action stage

# 构建 + 归集 + 打离线包（可拷进物理隔离内网）
.\doc\deploy\cloudctl.ps1 -Action pack

# 构建 + 归集 + 上传服务器（不改变运行状态）
.\doc\deploy\cloudctl.ps1 -Action upload

# 构建 + 上传 + 重建 app/gateway 容器
.\doc\deploy\cloudctl.ps1 -Action deploy -Target app,gateway

# 远端生命周期
.\doc\deploy\cloudctl.ps1 -Action status
.\doc\deploy\cloudctl.ps1 -Action destroy -Target app,web
```

离线部署（无外网内网）：

```bash
tar -xzf sjsj-cloud-<时间戳>.tar.gz -C /data/cloud
bash /data/cloud/cloudctl.sh init
bash /data/cloud/cloudctl.sh deploy all
```

### 构建命令规范

统一使用 `-DskipTests`（跳过执行测试，但仍编译测试代码）：

```bash
mvn clean package -DskipTests
```

不要使用 `-Dmaven.test.skip=true`：它连测试代码都不编译，容易掩盖编译错误，本机 Maven 版本下还会出现插件跳过异常。

### 前端（sjsj-vue3-ts）构建与部署

前端项目：`F:\workspace\sjsj-vue3-ts`，服务器目录 `/data/cloud/web`，访问入口 `http://192.168.1.25:8096/`。

```powershell
cd F:\workspace\sjsj-vue3-ts
pnpm install    # 安装依赖（会按 package.json 生成/更新 pnpm-lock.yaml）
pnpm build      # 产物输出到 dist/
```

> 统一用 pnpm 管理依赖与锁文件。仓库中不再保留 `package-lock.json`；
> 依赖变更后直接 `pnpm install` 让 pnpm 自己更新 `pnpm-lock.yaml`，不要手工改锁文件。

接口地址由 `.env.production` 控制：

| 变量 | 取值 | 说明 |
|---|---|---|
| `VITE_APP_API_BASE_HOST` | 空字符串 | 同源部署：浏览器请求 `/sjsj-ht/**`，Nginx 反向代理到网关 |
| `VITE_APP_API_BASE_ROOT` | `/sjsj-ht` | 必须与 sjsj 的 `server.servlet.context-path` 一致 |

上传（三件套：`dist/`、`nginx.conf`、`docker-compose.yml`）→ `/data/cloud/web`，然后：

```bash
cd /data/cloud/web && docker compose up -d --force-recreate
```

本地一键（构建 + 上传 + 重建）：

```powershell
.\doc\deploy\cloudctl.ps1 -Action deploy -Target web -Server 192.168.1.25
```

验证：

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8096/            # 200：静态站点正常
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8096/sjsj-ht/   # 401：Nginx 已转发到网关/业务
```

Nginx 关键行为（见 `sjsj-vue3-ts/deploy/nginx.conf`）：静态资源 7 天缓存、`index.html` 不缓存、History 路由回退到 `index.html`、
`/sjsj-ht/` 反向代理到 `sjsj-gateway:9000`（走 `sjsj-cloud-net` 内网，不用暴露网关端口）。

> 构建注意：`vite.config.ts` 里**不要**按 `node_modules` 包名手动 `manualChunks`。
> 原实现会把 `vue` 和 `@kangc/v-md-editor` 拆到不同 chunk，形成 chunk 级循环依赖，页面白屏并报
> `Cannot read properties of undefined (reading 'reactive')`。现已改为交给 Rollup 自动分包（实测页面正常渲染）。

## 5. 一次请求的完整路径（理解这条链路，就理解了整套体系）

```
浏览器 → 网关 9000
        ├─ Sentinel 网关规则：QPS 超阈值直接返回 429（不转发）
        ├─ 路由断言 Path=/sjsj-ht/** 命中
        └─ lb://sjsj → 从 Nacos 拿到 sjsj 实例 172.24.0.x:8090
              │
              ▼
        sjsj 业务服务
        ├─ SkyWalking Agent 生成 traceId，把链路异步上报到 11800
        ├─ Micrometer 统计 http_server_requests_seconds，Prometheus 每 15s 抓 /actuator/prometheus
        ├─ 业务逻辑；若涉及跨服务写库 → Seata 全局事务（TM 开全局事务，RM 写 undo_log）
        └─ 需要异步解耦时 → 发消息到 Kafka
              │
              ▼
        监控面：SkyWalking UI 看链路、Grafana 看指标、Kibana 查日志/ES 数据、Boot Admin 看实例健康
```

## 6. 验收清单（换环境后照着敲）

```bash
# 1. 注册中心：应有 nacos、sjsj、sjsj-gateway、seata-server
curl -s -X POST "http://127.0.0.1:8848/nacos/v1/auth/login" -d "username=nacos&password=Sjsj@2026"

# 2. 网关转发（401 = 应用安全拦截生效，说明已经转发到业务服务）
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:9000/sjsj-ht/

# 3. 指标
curl -s -o /dev/null -w "%{http_code}\n" -u jingma:jingma http://127.0.0.1:8193/sjsj-ht/actuator/prometheus
curl -s http://127.0.0.1:9090/api/v1/query?query=up

# 4. 链路（有 sw_ 索引说明数据落了 ES）
curl -s -u elastic:Sjsj@2026es "http://127.0.0.1:9200/_cat/indices" | grep sw_

# 5. Seata 控制台（2.4 起在 naming-server:8081）
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8081/
docker logs sjsj-cloud --since 5m 2>&1 | grep -i "PhaseTwo_Rollbacked"

# 6. Kafka
docker exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list
```

## 7. 全新环境从零搭起来（顺序复现）

1. 装 Docker + compose v2；`docker network create sjsj-cloud-net`
2. 起 MySQL，建库：`nacos_config`、`seata`、业务库 `sjsj2_dev`
3. 按 `doc/docker/cloud`、`doc/docker/monitor`、`doc/docker/seata`、`doc/docker/kafka` 下的 `docker-compose.yml` 逐个 `up -d`
4. 业务侧：sjsj 打包 → 同步 `sjsj.jar` + `lib/*.jar` + `application*.yaml` → `docker compose up -d --build`
5. 逐项跑第 6 节验收清单

每个组件的详细步骤、原理、排错见同目录下的分册文档。

## 8. 分册索引

| 文档 | 内容 |
|---|---|
| [01-nacos.md](./01-nacos.md) | 注册中心与配置中心：服务发现原理、配置优先级、持久化 |
| [02-openfeign.md](./02-openfeign.md) | 服务间调用：Feign、负载均衡、超时与重试 |
| [03-sentinel.md](./03-sentinel.md) | 流控、熔断、降级、热点参数、规则持久化 |
| [04-gateway.md](./04-gateway.md) | 网关路由、断言、过滤器、网关层限流 |
| [05-skywalking.md](./05-skywalking.md) | 链路追踪原理、Agent 接入、traceId 排查 |
| [06-elasticsearch-kibana.md](./06-elasticsearch-kibana.md) | ES 基础概念、安全认证、Kibana 使用与学习环境 |
| [07-prometheus-grafana.md](./07-prometheus-grafana.md) | 指标模型、抓取配置、PromQL、大盘 |
| [08-seata.md](./08-seata.md) | 分布式事务 AT 模式、接入步骤、回滚原理 |
| [09-kafka.md](./09-kafka.md) | KRaft、生产消费样例、常用命令、与 Spring 集成 |
| [10-springboot-admin.md](./10-springboot-admin.md) | 监控中心原理、客户端接入、与 Prometheus 的分工 |
| [11-tech-stack-comparison.md](./11-tech-stack-comparison.md) | 当前技术栈 vs 最新方案对比与升级建议（只分析） |
| [12-demo-kafka-seata.md](./12-demo-kafka-seata.md) | 演示服务：Kafka / Seata / Grafana 的可验证样例 |
| [13-netty.md](./13-netty.md) | 高性能网络通信：核心组件、线程模型、粘包拆包、轻量 MQTT Broker demo、面试重点 |
| [15-flowable.md](./15-flowable.md) | 嵌入式工作流引擎：ACT_* 表、BPMN 部署/实例/任务、与 app 同栈、安全自动配置坑 |

子项目自身文档：
- `sjsj-admin/README.md`
- `sjsj-gateway/README.md`、`sjsj-gateway/doc/sentinel/README.md`

## 9. 通用注意事项（踩过的坑）
1. **镜像拉取**：Docker Hub 直连超时，统一用 `docker.m.daocloud.io/<image>` 拉取后 `docker tag` 回原名；部分镜像用 `docker.1ms.run/` 前缀。
2. **网络**：容器间必须靠 `sjsj-cloud-net` 互通，漏加网络会出现网关 503、Prometheus target down。
3. **端口冲突**：3001 已被 gitea 占用，所以 Grafana 用 3002；新增组件前先 `ss -lntp | grep :端口`。
4. **ES 开启安全后**：SkyWalking OAP 必须配置 `SW_ES_USER/SW_ES_PASSWORD`，否则 OAP 启动后写不进数据（日志里是 401）。
5. **sjsj 是"瘦 jar"**：依赖在 `lib/`，新增依赖后除了换 `sjsj.jar` 还必须把新增 jar 同步到 `lib/`，否则启动报 `NoClassDefFoundError`。
6. **sjsj 有 context-path**：`/sjsj-ht`，所以 actuator、Prometheus 抓取路径都要带前缀。
7. **改了镜像没生效**：`docker compose up -d` 有时判定"配置未变"而只 Running，需 `--force-recreate`。
8. **JVM 内存**：单机跑这么多中间件，ES 1g、OAP 1g、nacos 512m、Seata 512m，注意宿主机内存余量。

## 10. 常见疑问（配置层面）

### 10.1 `SPRING_PROFILES_ACTIVE=mysql,cloud` 是怎么生效的？没看到 `${}` 引用

Spring Boot 的**环境变量绑定（relaxed binding）**：

```
SPRING_PROFILES_ACTIVE  →  spring.profiles.active
NACOS_ADDR              →  nacos.addr（本项目里被 ${NACOS_ADDR:...} 显式引用）
```

`SPRING_PROFILES_ACTIVE` 是 Spring Boot **原生支持**的系统级属性名，不需要在 yaml 里写 `${...}`，
等价于启动参数 `--spring.profiles.active=mysql,cloud` 或 `-Dspring.profiles.active=mysql,cloud`。
优先级：命令行 > 环境变量 > `application-{profile}.yaml` > `application.yaml`。

所以 compose 里写它，容器启动时就会同时激活 `mysql`、`cloud` 两个 profile；`application-cloud.yaml` 因此生效。

### 10.2 Seata 的 `registry.nacos` 是注册服务还是获取配置？

是**注册服务**（把 TC 注册到 Nacos），不是获取配置。两者分工：

| 配置项 | 作用 |
|---|---|
| `seata.registry.*` | 服务端：把 `seata-server` 注册到 Nacos；客户端：从 Nacos 发现 TC 地址 |
| `seata.config.type=file` | 服务端的**配置来源**是从本地 `application.yml` 读，不用 Nacos 配置中心 |
| `seata.store.*` | 事务状态存哪里（本环境 MySQL 的 `seata` 库） |

**为什么 Nacos 控制台看不到？** 因为它注册在 **`SEATA_GROUP` 分组**，而控制台「服务列表」默认展示 `DEFAULT_GROUP`。
在控制台左上角把分组切到 `SEATA_GROUP`，或直接调接口验证：

```bash
TOKEN=$(curl -s -X POST "http://127.0.0.1:8848/nacos/v1/auth/login" -d "username=nacos&password=Sjsj@2026" | sed -n 's/.*"accessToken":"\([^"]*\)".*/\1/p')
curl -s "http://127.0.0.1:8848/nacos/v1/ns/instance/list?serviceName=seata-server&groupName=SEATA_GROUP&accessToken=$TOKEN"
```

### 10.3 Grafana 里看不到数据？先确认看的是哪个地址

- `http://192.168.1.25:9090/graph` 是 **Prometheus 自带查询页**，只能手写 PromQL 看临时结果，不是大盘，也没有 JVM 面板。
- 大盘在 **Grafana `http://192.168.1.25:3002`** → 左侧「仪表板」→ 文件夹 `sjsj-cloud` → 「sjsj-cloud 总览」。
  该大盘通过 `grafana/provisioning` 自动加载，面板数据来自 Prometheus 数据源（`http://prometheus:9090`）。
- 仪表板上没有曲线，通常只有三种原因：目标 `DOWN`（看 `http://192.168.1.25:9090/targets`）、时间范围选错、
  指标标签不匹配（本环境统一用 `application` 标签分组）。

### 10.4 改了 jar / 配置，`docker compose up -d` 显示 Running 但没生效

Compose 判断"配置没变"就不会重建容器。用：

```bash
docker compose up -d --force-recreate
```

`cloudctl.sh deploy <组件>` 已经带了 `--build --force-recreate`，推荐用它。
