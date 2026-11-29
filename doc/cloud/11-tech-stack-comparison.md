# 11 · 技术栈现状与 sb3 升级方案（2026-11-28 定稿）

> 本文是**唯一**升级方案文档（原 `12-sb3-upgrade-plan.md` 已合并至此并删除）。
> Q1–Q9 已全部定稿，见 §8 决策记录。所有版本数据于 2026-11-28 核查。

## 0. 结论

| 问题 | 结论 |
|---|---|
| 升不升大版本 | **升**。Boot 2.7 / SC 2021 已 EOL，无安全补丁 |
| 升到哪 | **JDK 27 + Spring Boot 4.0.10 + Spring Cloud 2025.1.4 + Spring Cloud Alibaba 2025.1.0.0** |
| 为什么是 4.0 不是 3.5 | Boot 3.5 的 OSS 已于 2026-06-30 结束；且 Spring AI 2.0 只支持 Boot 4.x |
| 为什么是 4.0 不是 4.1/4.2 | SCA 只声明对齐 Boot 4.0.x；Boot 4.2 对应的 SC 2026.0.0 仅到 RC2，未 GA |
| 升级形态 | 一次性整体换血，不保留 2.7 分叉；master/main 即 sb3 主线，不另开 sb3 分支 |
| 包名 | 旧包名 → `cn.trimdata`（全仓库 groupId + package + 数据库配置；Kettle 一期只迁移包名，不升级版本） |
| 后续 Spring AI | Spring AI 2.0.x 基线为 Boot 4.0/4.1，直接兼容，无需二次升框架 |
| 工作流 | **保留 Flowable 8.0.0**，随主应用同栈运行（Q5，见 §8.1） |
| 中间件 | **Nacos 3.1.1 / Sentinel 1.8.9 / Seata 2.5.0（Server + 客户端 AT）/ Kafka client 3.9.0**，全部全新初始化 |
| JDK | **主应用 27**；Kettle 一期不动，二期随 Kettle 自身升级统一 27（Q2，见 §8.2） |
| 分支 | 从 `kettle` 冻结出 `kettle-sb2` 存档；`kettle` 继续演进并持续 merge main（Q7，见 §8.3） |
| 部署 | **完全覆盖 192.168.1.25**，不保留旧版本并行（Q9） |

### 0.1 前提声明（重申）

**本项目无历史包袱**：无存量生产数据、无在用流程定义、无外部调用方、无需要继承的历史配置。因此本次升级**所有决策一律不考虑历史兼容**：

- 中间件（Nacos / Seata / Kafka client / Sentinel）直接按新版本**全新初始化**，不写迁移脚本、不做数据迁移、不评估旧数据与旧配置的兼容性；
- 配置、数据结构允许破坏性变更，不保留旧格式读取分支；
- 不为老客户端、老接口做兼容层；能删的旧代码直接删；
- 不保留 sb2 环境运行，不做灰度、不做并行环境（Q9 完全覆盖）。

## 1. 生态事实（2026-11-28 核查，决定版本选择的依据）

| 事实 | 数据 | 影响 |
|---|---|---|
| Boot 4.0 线 | 4.0.0 GA 2025-11-20，当前补丁 **4.0.10** | 有 10 个补丁轮次，成熟度足够 |
| Boot 4.1 线 | 4.1.0 GA 2026-06-10，4.1.1 2026-08-20 | 可用，但 SCA 未声明 |
| Boot 4.2 线 | 4.2.0 GA **2026-11-19**（9 天前），OSS 支持至 2027-12-31 | 太新 |
| Boot 3.5 线 | OSS 支持 **2026-06-30 结束** | 排除 |
| SC 2025.1.4（Oakwood） | 基于 Boot 4.0.9，兼容 4.1.2 | 与 4.0.10 同线 |
| SC 2026.0.0 | 仅 **RC2**（2026-11-05） | Boot 4.2 无 GA Cloud 配套 → 排除 4.2 |
| SCA 2025.1.0.0 | 适配 Boot 4.0.x + SC 2025.1.x | 唯一 Boot4 对齐的 GA 线 |
| SCA 2025.0.x | 适配 Boot 3.5.x | 依附已 EOL 的 Boot 3.5 |
| SCA 带版本 | Nacos **3.1.1** / Sentinel **1.8.9** / Seata **2.5.0** / RocketMQ 5.3.1 | 中间件需同步升 Nacos |
| SCA 2025.1.x 维护状态 | 分支近 2 个月仍有 bugfix 提交 | 活跃维护，非弃坑 |
| Spring AI | 2.0.0 GA 2026-06-12，基线 Boot 4.0/4.1；2.1.0 仅 M1（基线 4.2） | 选 4.0 即可用 AI 2.0 正式版 |
| JDK 支持 | Boot 4.0.9+ 官方兼容 **Java 17–27** | JDK 27 可用，无需换 JDK |
| SCA 2025.1 配置方式 | 已废弃 `bootstrap.yml`，必须 `spring.config.import` | 本项目已用该方式，天然兼容 |
| Flowable | 8.0.0 GA 2026-02-26，原生要求 Boot 4 + Framework 7 | 与目标栈唯一对齐的工作流引擎 → 保留（§8.1） |
| XXL-JOB | 上游 **3.4.0**（2026-04-05）为 3.x 大版本重构；fork 当前基于 2.5.0（2025-01-11） | 升级需重做定制点（§8 Q6） |
| BeetlSQL | 上游 `gf/master` 最新 2026-10-19；fork 已于 2026-11-15 合入（3.41.0-RELEASE） | 已是最新，仅改 groupId |

### 1.1 三套候选与取舍

| 组合 | Boot / SC / SCA | 判断 |
|---|---|---|
| **A（选定）** | 4.0.10 / 2025.1.4 / 2025.1.0.0 | SCA 严格对齐线，Spring AI 2.0 覆盖，JDK 27 官方支持 |
| B（备选） | 4.1.1 / 2025.1.4 / 2025.1.0.0 | SC 支持 4.1.x，但 SCA 只声明 4.0.x，需自测；收益有限 |
| C（排除） | 4.2.0 / 2026.0.0(RC) / 无 | Cloud 与 SCA 均未 GA |
| D（排除） | 3.5.x / 2025.0.x / 2025.0.x | Boot 3.5 已 EOL，Spring AI 2.0 不支持 |

> SCA 的 Boot 4.1/4.2 适配线尚未发布。若坚持要 4.2，只能等 SCA 2026.x，当前无时间表。

## 2. 目标依赖清单

| 依赖 | 现状 | 目标 | 备注 |
|---|---|---|---|
| JDK | 21（本机已默认 27.0.1.1） | **27** | Boot 4.0.9+ 官方支持；Kettle 相关模块一期用 `--release 21` 编译 |
| Spring Boot | 2.7.12 | **4.0.10** | BOM 统管 |
| Spring Cloud | 2021.0.8 | **2025.1.4** | BOM |
| Spring Cloud Alibaba | 2021.0.5.0 | **2025.1.0.0** | BOM |
| Spring Boot Admin | 2.7.10 | **3.2.1**（或 SBA 4.x 若已 GA，执行时核实） | 服务端与客户端同版本 |
| Flowable | 6.8.1 | **8.0.0** | GA 2026-02-26；原生要求 Boot 4 + Framework 7；**保留不删** |
| Nacos Server | 2.2.3 | **3.1.1** | SCA 2025.1 配套；全新初始化 |
| Sentinel | 1.8.6 | **1.8.9**（随 SCA） | Dashboard 口令必改 |
| Seata Server | 1.7.0 | **2.5.0** | 全新初始化 |
| Seata Client | 无 | **2.5.0，接入 AT 模式** | Q4：彻底升级，不留尾巴 |
| Kafka Client | 2.8.0 | **3.9.0** | Broker 暂不动 |
| Druid | 旧定制坐标 `druid:1.2.22` | **`com.alibaba:druid:1.2.23` + `druid-spring-boot-3-starter`** | 已取消定制，走官方 |
| FastJSON | 旧定制坐标 `fastjson:1.2.83` | **`com.alibaba.fastjson2:fastjson2:2.0.66`** | 已取消定制；1.x 高危 |
| BeetlSQL | 旧定制坐标 `beetlsql:3.30.11` | **`cn.trimdata:beetlsql:3.41.0-RELEASE`** | fork 已合上游 `gf/master`（2026-10-19），仅改 groupId |
| XXL-JOB | 旧定制坐标 `xxl-job-core:2.4.1` | **`cn.trimdata:xxl-job-core:3.4.0`** | fork 从 2.5.0 合入官方 3.4.0，定制点重新落地（§2.1） |
| Kettle 四件套 | 旧定制坐标 `kettle-*` | **坐标与包名改 `cn.trimdata`**，Kettle 版本一期不动 | Pentaho 无 Boot4 版本；二期随 Kettle 自升级 |
| Swagger | `io.swagger:*:1.6.2` | **springdoc-openapi 2.x** | 注解体系全换 |
| MySQL Driver | `mysql:mysql-connector-java:8.0.33` | **`com.mysql:mysql-connector-j:8.3.0`** | 旧坐标废弃 |
| Oracle Driver | `ojdbc:6` | **`ojdbc11:23.3.0.23.09`** | |
| PG Driver | `9.3-1102.jdbc41` | **42.7.3** | |
| BouncyCastle | `bcprov-jdk15on:1.56` | **`bcprov-jdk18on:1.78.1`** | 国密实现需回归 |
| JSch | `com.jcraft:jsch:0.1.55` | **`com.github.mwiede:jsch:0.2.17`** | |
| POI | `5.2.2` + `poi-ooxml-schemas:4.1.2` | **`poi-ooxml:5.3.0`** | schemas 版本错配 |
| 编译插件 | `source/target=21` | **`release=27`**（主应用）/ `release=21`（Kettle 相关模块） | 见 §8.2 |

### 2.1 定制包策略（四态）

| 组件 | 状态 |
|---|---|
| fastjson、druid | **已取消定制 → 用官方最新** |
| beetlsql | **定制 fork，已合上游最新**（3.41.0-RELEASE）→ 仅改 groupId 为 `cn.trimdata` |
| xxl-job | **定制 fork，合入官方 3.4.0** → 5 项定制（类级 `@XxlJob` 自动注册、`runStart`/`runEnd` 生命周期、重试空地址等待、大日志读取优化、`XxlJobHelper` 实例级日志 API）逐条重新落地并回归 |
| kettle / pentaho-kettle | **定制 fork，一期仅机械迁移包名与 pom 坐标，Kettle 版本不动**；二期随 Kettle 版本升级 |

> xxl-job 3.x 相对 2.5.0 是结构性重构（admin/core 拆分与 API 调整），定制点不能简单 cherry-pick，需按 `doc/定制开发说明.md` 逐条重做。

## 3. 升级硬约束（Boot 4 强制项，逐条必做）

| # | 约束 | 现状 | 处置 |
|---|---|---|---|
| 1 | `javax.*` → `jakarta.*` | 业务侧 8 处；父 pom 显式声明 `javax.servlet-api:2.5` 等 4 个坐标 | 删父 pom javax 坐标；代码改包（机械替换） |
| 2 | Spring Security 重写 | starter 内 `WebSecurityConfigurerAdapter` | 改 `SecurityFilterChain` + `AuthorizationManager` |
| 3 | Druid 自动装配 | 旧 starter 靠 `spring.factories` | 换 `AutoConfiguration.imports` 机制（官方 boot-3-starter 已提供） |
| 4 | `spring.redis.*` 静默失效 | application*.yaml | 全改 `spring.data.redis.*`（**不改也能启动，最难查**） |
| 5 | Sentinel Jakarta | 1.8.6 拦截器基于 javax | 随 SCA 2025.1 带入 Jakarta 版，需实测规则下发 |
| 6 | Actuator 端点 | 含 `httptrace` | 改 `httpexchanges`；生产 profile 收窄至 health/info/metrics/prometheus |
| 7 | Swagger 注解 | `@Api` / `@ApiOperation` | 改 `@Tag` / `@Operation`，UI 路径变化 |
| 8 | 瘦 jar `lib/` | 增量覆盖 | **整目录重建**，禁止 javax/jakarta 混放 |
| 9 | 口令外置 | yaml 明文（DB/Nacos/Druid/XXL/SBA） | 改 `${ENV:default}` |
| 10 | 配置导入 | 已用 `spring.config.import: optional:nacos:` | **已达标**，SCA 2025.1 废弃 bootstrap，无需改 |

## 4. 仓库与推送策略

### 4.1 推送矩阵

| 仓库 | mygit（内网） | gitee-sy | origin | kettle / kettle-github |
|---|---|---|---|---|
| sjsj | 全部分支 | 全部分支 | master + sb2 | **仅 kettle + kettle-sb2** |
| sjsj-vue3-ts | 全部分支 | 全部分支 | master + sb2 | — |
| my-parent / myutils / myutils-spring-boot-starter / myutils-kettle | 全部分支 | — | master + sb2 | — |
| sjsj-gateway | 全部分支 | — | master + sb2 | — |
| sjsj-admin | 全部分支 | — | **main** + sb2 | — |
| KettleEasyExpand / kettle-manager | 全部分支 | — | master + sb2 | — |
| pentaho-kettle | 全部分支 | — | jingma-8.3.0.0-371 + sb2 | — |

> `kettle` / `kettle-github` 两个远程**只属于 sjsj 仓库**，用于推送 sjsj 的 kettle 专项分支。

### 4.2 仓库现状（2026-11-28 实测）

| 仓库 | 实测结果 | 处理 |
|---|---|---|
| mygit：myutils-kettle / kettle-manager / pentaho-kettle | **已存在且可读**，本地分支与远端一致（0/0） | 无需补推 |
| gitee：sjsj-gateway / sjsj-admin | **2026-11-28 建仓并完成首推**：gateway → master + sb2；admin → main + sb2 | 已完成 |
| 其余仓库（sjsj、sjsj-vue3-ts、my-parent、myutils、starter、KettleEasyExpand） | 全部分支与上游 0/0 同步 | 无待推 |
| 其余仓库 | 远端读写正常 | 按 4.1 矩阵推送 |

## 5. 执行阶段

| 阶段 | 内容 | 关键产出 |
|---|---|---|
| 0 | 基线：确认 sb2 已冻结；`dependency:tree` 快照；settings 不阻塞中央仓库 | 基线快照 |
| 1 | **my-parent**：三件套版本、groupId、删 javax 坐标、驱动/加密库/POI 换坐标、springdoc | 骨架编译通过 |
| 2 | **myutils**：178 Java + 37 XML 机械替换包名/groupId | `mvn test` 通过 |
| 3 | **starter**（最高风险）：Security 重写、Druid imports、Sentinel Jakarta、`spring.data.redis`、异常处理显式化 | 最小 Demo 起得来 |
| 4 | **Kettle（一期：包名迁移、版本冻结）**：`kettle` 分支冻结出 `kettle-sb2` 存档；只改 pom 坐标与包名，Kettle 版本不动，模块以 `--release 21` 编译 | Kettle 作业在 JDK 27 上可跑 |
| 5 | **sjsj**：jakarta 残留、redis 配置、actuator、springdoc、全局异常、口令外置、Flowable 8.0 | 可启动 |
| 6 | **gateway / admin**：Boot4 + SBA 3.x、Sentinel 网关适配、硬编码外置 | 网关转发通 |
| 7 | **中间件**：Nacos 3.1.1、Seata 2.5.0（含 AT 客户端）、Kafka client 3.9.0、镜像换 temurin:27-jre | 容器全 Up |
| 8 | **部署 + 浏览器回归**：`cloudctl pack/deploy` 覆盖 192.168.1.25、health 全绿、逐菜单逐按钮点击、零 429 零控制台错误 | 回归证据 |
| 9 | **封版**：master/main 打 `v0.5.0-sb3`，按 4.1 矩阵全量推送，补写升级复盘 | 标签 + 推送记录 |
| 10 | **Kettle 二期（主框架验收后启动）**：Kettle 自身升到最新版本 + 全链路 JDK 27，独立规划与回归 | Kettle 新版本可跑 |

## 6. 验收标准

| # | 项 | 通过标准 |
|---|---|---|
| 1 | 构建 | `cloudctl.ps1 -Action pack` 成功，无依赖冲突 |
| 2 | 健康 | health 中 db / nacosConfig / nacosDiscovery / sentinel / redis 全 UP |
| 3 | 网关 | `curl :9000/sjsj-ht/` 返回 401（拦截生效即转发正常） |
| 4 | 前端 | `:8096` 返回 200 |
| 5 | 浏览器 | 登录→数据对象→字段配置→字典→用户→云能力 Demo（Kafka/Seata/Cloud/Netty-TCP/Netty-MQTT）→交换任务→监控任务，全部正常；零 429；零控制台 error |
| 6 | 包名 | 旧包名字符串与 `package <旧包名>` 均为空（含源码、配置、文档、数据库） |
| 7 | 依赖树 | 无 `javax.*`、无 `1.2.83_noneautotype`、无旧坐标 |
| 8 | 中间件 | Nacos 鉴权可取 token；Sentinel 规则可下发；Kafka topic 可列；Seata AT 回滚数据一致 |
| 9 | 工作流 | Flowable 8.0 启动无告警，流程模型部署/实例跑通 |
| 10 | 推送 | 按 4.1 矩阵完成 |

## 7. 回滚

| 场景 | 方式 |
|---|---|
| 构建/启动失败 | 回退 `kettle-sb2` / `sb2` 分支产物；`lib/` 整目录替换，不做增量 |
| SCA 硬阻塞 | 降级为 4.0.0 + SC 2025.1.0 + SCA 2025.1.0.0 严格三件套 |
| Nacos 3.1.1 不可用 | 全新初始化 2.2.3 环境（无数据可迁，直接重建） |
| Seata 2.5.0 不兼容 | Server 回退 1.7.0，客户端关闭 AT 开关 |

## 8. 决策记录（Q1–Q9，2026-11-28 定稿）

| # | 问题 | 决策 |
|---|---|---|
| Q1 | 版本组合 | **A：4.0.10 / 2025.1.4 / 2025.1.0.0** |
| Q2 | Kettle JDK | 一期不改 Kettle 版本与 JDK，只迁移包名；二期 Kettle 自身升到最新后**统一 JDK 27**（§8.2） |
| Q3 | Nacos Server | **本期升 3.1.1**，全新初始化；文档中一切"备份/迁移/兼容"表述作废（§0.1） |
| Q4 | Seata | **Server 2.5.0 + 客户端接入 AT**，彻底升级不留尾巴 |
| Q5 | Flowable | **保留 Flowable 8.0.0**，不删除、不拆独立服务（§8.1） |
| Q6 | beetlsql / xxl-job | beetlsql 已合上游最新，仅改坐标；xxl-job 合入官方 **3.4.0** 并重做定制点 |
| Q7 | kettle 分支 | 从 `kettle` 冻结出 `kettle-sb2` 存档；`kettle` 继续演进并**持续 merge main**（§8.3） |
| Q8 | 5 个空仓库 | 已完成：mygit 3 个确认存在；gitee `sjsj-gateway`、`sjsj-admin` 已于 2026-11-28 创建（私有空仓） |
| Q9 | 部署目标 | **完全覆盖 192.168.1.25**，不保留旧版本 |

### 8.1 Flowable 为什么保留（Q5 说明）

- 原方案建议"移除"的**唯一理由**：当前项目 0 条流程定义，属于零使用组件，删掉最省风险。
- **不是不支持**：Flowable 7.x 只到 Spring Boot 3 / Jakarta；**Flowable 8.0.0（GA 2026-02-26）原生要求 Boot 4 + Spring Framework 7**，是当前唯一与目标栈对齐的 GA 工作流引擎。
- 结论：**保留 8.0.0，随主应用同栈运行**。不拆独立服务（拆出去反而多一套 Boot 3.5 生命周期）。
- 选型对照：Camunda 8 需外挂 Zeebe 独立集群，部署与运维成本高，且 Boot 4 适配未验证；Activiti 已停止主线演进。Flowable 为"主流 + 最新 + 零迁移成本"的唯一解。

### 8.2 Kettle 分期（Q2 说明）

- 一期：Kettle 自身版本与 JDK 不动，仅把 groupId、package、import 与相关配置/数据机械迁移到 `cn.trimdata`；相关模块用 `--release 21` 编译，在 JDK 27 运行时上跑（字节码向下兼容）。
- 二期：主框架（阶段 1–9）验收通过、稳定运行后，再单独立项把 Kettle 自身升到最新版本，届时全链路统一 JDK 27。
- 目的：避免 Kettle（Pentaho 无 Boot4 版本、依赖陈旧）阻塞主框架升级。

### 8.3 分支策略（Q7 说明）

- `main`/`master`：sb3 主线，持续开发。
- `kettle`：Kettle 专项分支，**保留并长期存在**，后续持续把 main 合并进来，逐步跟上 sb3。
- `kettle-sb2`：从当前 `kettle` 冻结出的 **sb2 时代快照**，仅用于归档与回滚，不再开发。

## 9. 核查命令（可复现）

```powershell
# 依赖基线（升级前后各跑一次 diff）
mvn -B '-Dmaven.repo.local=F:\repository' -q dependency:tree -Dincludes=javax.*,jakarta.*,io.swagger

# 残留检查（旧包名字符串已禁止出现）
grep -rn --include=*.java --include=*.xml --include=*.yaml "<旧包名>" F:\workspace\sjsj F:\workspace\myutils F:\workspace\myutils-spring-boot-starter
grep -rn --include=*.java "javax\." F:\workspace\sjsj\src F:\workspace\myutils-spring-boot-starter\src
```

## 10. 参考

| 文档 | 用途 |
|---|---|
| `doc/cloud/README.md` | 部署总览与验收 |
| `doc/deploy/cloudctl.ps1` / `cloudctl.sh` | 构建→打包→部署→验收 |
| `AGENTS.md` | 项目构成与规范 |
| `.trae/skills/sjsj-dev-workflow` | 构建/测试/部署固定流程 |
| `F:\workspace\xxl_job\doc\定制开发说明.md` | xxl-job 5 项定制清单与升级步骤 |
