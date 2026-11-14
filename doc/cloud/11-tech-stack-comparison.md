# 11 · 技术栈版本现状与升级路线对比

> 面向读者：项目负责人 / 面试与评审场景下的技术决策者。
> 本文只做分析与决策建议，不含任何代码改动。
> 分析范围：`my-parent`、`myutils`、`myutils-spring-boot-starter`、`sjsj`、`sjsj-gateway`、`sjsj-admin`、`sjsj-vue3-ts`
> 一整套体系（同一体系内的项目必须一起升级，不能只动一个）。
>
> **2026-11 修订（重要）**：需求方确认**没有存量生产项目**，当前这套只是模板与学习验证环境。
> 因此本文原「老服务止血 / 新模板换血、两条线并行」的结论作废，改为：
> **按路线 A 执行（版本收口 + 安全基线 + 测试兜底 + 文档脚本完善），封版后整体换大版本，不做兼容过渡。**

## 0. 结论先行

| 问题 | 结论 |
|---|---|
| 现在要不要整体升到 Boot 3？ | **不现在升，但不是因为"不能升"**。没有存量包袱、没有兼容负担，随时可升；现阶段先把模板本身跑稳、把安全基线和测试补上，避免"边学边换、两套都不完整"。 |
| 升级的形态是什么？ | **一次性整体换血**，不是渐进迁移。`my-parent` / `myutils` / `myutils-spring-boot-starter` / `sjsj` / 网关 / 监控中心 / 前端 一起动，升级后直接作为新模板封版。 |
| 目标落点 | Boot 3.5.x + Spring Cloud 2025.0.x + Spring Cloud Alibaba 2025.0.0.x + JDK 21（三者版本链必须成套，见 2.1）。 |
| 组件怎么处理？ | **只要更主流、更稳定就换**。Flowable 直接上 7.x；Kettle 稳定在专项、不阻塞主链路；SkyWalking 无历史包袱，可评估切 OTel；BeetlSQL / druid / fastjson / xxl-job 拉官方最新代码合并后重新打包，不再沿用旧 fork。 |
| 什么时候执行整体升级？ | 模板封版节点（当前学习验证完成后）。触发即一次性切换，不保留 2.7 分叉。 |

一句话：**先按路线 A 把模板做扎实，到封版点一次性整体升级，不搞双线长期并存。**

---

## 1. 当前技术栈清单与官方支持状态

### 1.1 运行时与框架

| 组件 | 当前版本 | 事实来源 | 官方支持状态（判断） | 主要风险 |
|---|---|---|---|---|
| JDK | 21（编译 `java.version=21`，运行 `eclipse-temurin:21-jre`） | `my-parent/pom.xml`、`doc/docker/sjsj/dockerfile` | LTS，仍在支持期 | 本身没问题；问题在下面的 Boot 2.7 组合 |
| Spring Boot | 2.7.12 | `my-parent/pom.xml` | **已 EOL**：2.7 线 OSS 支持于 2023-11 结束，2.7.18 是该线最后一版；之后只有商业订阅支持 | 无官方安全补丁；与 JDK 21 属"能跑但非官方验证组合" |
| Spring Framework | 5.3.26（随 Boot 2.7.12） | 由 Boot BOM 传递 | 随 Boot 2.7 一同停止 OSS 维护 | JDK 21 的 class 文件版本（65）需要 5.3.30+ 的 CGLIB/ASM 才完整支持，2.7.12 带的版本偏早（**具体版本边界需核实**）；对 21 编译的类做 CGLIB 代理存在失败风险 |
| Spring Cloud | 2021.0.8 | `my-parent/pom.xml` | **已 EOL**，OSS 维护早已结束 | 与 Boot 3 完全不兼容；starter 生态停止演进 |
| Spring Cloud Alibaba | 2021.0.5.0 | `my-parent/pom.xml` | 已停止维护（对应 SC 2021 线） | Nacos/Sentinel starter 是 javax 时代产物，无 Boot 3 版本 |
| Spring Boot Admin | 2.7.10（client） | `my-parent/pom.xml` | 2.7 线随 Boot 2.7 停更 | Boot 3 必须换 SBA 3.x（包名、端点协议均有变化） |
| Lombok | 1.18.38 | `my-parent/pom.xml` | 维护中 | 无风险（pom 注释已说明 1.18.30 起支持 JDK 21，这个选择是对的） |

### 1.2 中间件与运维组件

| 组件 | 当前版本 | 官方支持状态（判断） | 主要风险 |
|---|---|---|---|
| Nacos | 2.2.3 | 2.2.x 已不是推荐线，2.4/2.5/3.x 为当前线（**最新补丁号需核实**） | 鉴权配置（token secret）必须显式设置，否则默认值等同开放；容器化下的鉴权、控制台、可观测能力落后 |
| Sentinel | 1.8.6（Dashboard + starter） | 1.8.x 仍在维护线，已有更新补丁（**具体版本需核实**） | Dashboard 默认口令；流控规则默认存内存（本项目未配持久化则重启即丢） |
| SkyWalking | 9.7.0（Agent + OAP） | 9.x 已进入维护尾声，10.x 为当前线（**需核实**） | 对 Boot 3 / JDK 21 的插件适配需实测；升级 Boot 3 时 Agent 是独立变量 |
| Elasticsearch | 7.17.10（SkyWalking 存储） | 7.17 是 7.x 末版，生命周期临近或已结束（**需核实**） | 不能单独升 ES，必须跟着 SkyWalking/OAP 一起动 |
| Prometheus + Grafana | 部署版本未在代码中锁定 | 活跃维护 | 无 |
| Seata | 1.7.0（仅 Server，客户端未接入） | 1.7.x 已非维护线，2.x 为当前线 | Server 旧版的鉴权/反序列化问题；且**客户端依赖当前不存在**，分布式事务实际尚未落地 |
| Kafka | 3.7.2（KRaft）；客户端 `kafka-clients` 2.8.0 | 3.x 已到末版（3.9），4.x 已发布（**具体版本需核实**） | **客户端与 Broker 跨 4 个大版本**；2.8 客户端缺少新协议能力，KRaft 场景下的运维特性用不上 |
| Docker / compose | Docker 24 + compose v2 | 24 已非最新稳定线 | 无阻断性风险，跟随宿主发行版升级即可 |
| MySQL | 8.x（未在 pom 锁定） | 活跃 | 驱动坐标 `mysql:mysql-connector-java` 已废弃，Boot 3 用 `com.mysql:mysql-connector-j` |

### 1.3 应用/框架层依赖（真正决定升级成本的部分）

| 依赖 | 当前版本 / 坐标 | 状态判断 | 风险 |
|---|---|---|---|
| Flowable | 6.8.1（`flowable-spring-boot-starter` + UI + rest） | 6.x 是 javax 世代；**Flowable 7.x 才面向 Boot 3 / Jakarta** | **Boot 3 硬阻塞**，且 6→7 的 API/BPMN 引擎行为有破坏性变更 |
| Kettle（Pentaho） | 8.3.0.0-371，`cn.benma666` 重打包（core/engine/ui-swt/KettleEasyExpand） | 老版本，无 Boot 3 适配（**Pentaho 10 的 JDK/Jakarta 支持需核实**） | 体量大、依赖 javax.swing/老旧 XML 栈，是第二个硬阻塞 |
| BeetlSQL | 3.30.11-RELEASE（`cn.benma666` 重打包）+ `sql-spring` | 上游 3.x 有 Boot 3 分支（**starter 名称与兼容版本需核实**） | 分叉包意味着升级要自己重新打包，不能直接改版本号 |
| Beetl | 3.16.1.RELEASE | 活跃 | 模板引擎本身与 Boot 版本无关，风险低 |
| Druid | 1.2.22（`cn.benma666` 重打包的 `druid` + `druid-spring-boot-starter`） | Boot 3 需 `druid-spring-boot-3-starter` | 重打包导致自动配置类路径与上游不同，Boot 3 的 `AutoConfiguration.imports` 机制会失效 |
| fastjson | 1.2.83（`cn.benma666` 重打包） | fastjson 1.x 已停止演进，官方建议 fastjson2 | 历史 autoType 漏洞面；升级 Boot 3 时应顺手评估换 fastjson2 |
| XXL-JOB | 2.4.1（`cn.benma666` 重打包 `xxl-job-core`） | Boot 3 兼容版本需核实（3.x 线） | 与调度中心 2.x 协议绑定，客户端不能单方面升 |
| Swagger | `io.swagger:swagger-models/annotations` 1.6.2 | 1.x 世代（Springfox 时代） | Boot 3 只能换 `springdoc-openapi` 2.x，注解与 UI 全变 |

> 注意：任务描述里提到的 MyBatis **并不存在**于本项目的 pom。数据访问层是 BeetlSQL + Druid + 自研 `sql-spring`，所以 MyBatis 不是本次升级的约束项，评估时应把注意力放在 BeetlSQL/Druid 这两个分叉包上。

---

## 2. 目标候选栈（2026 年视角）与兼容矩阵

### 2.1 必须遵守的版本链

Spring 官方只保证"Boot 与其对应 Cloud 一代"的组合可用：

| Spring Boot | 对应 Spring Cloud | Spring Cloud Alibaba | JDK |
|---|---|---|---|
| 3.0.x | 2022.0.x | 2022.0.0.0 | 17+ |
| 3.2.x / 3.3.x | 2023.0.x | 2023.0.1.x ~ 2023.0.3.x | 17 / 21 |
| 3.4.x | 2024.0.x | **无对齐版本（需核实）** | 17 / 21 |
| 3.5.x | 2025.0.x | 2025.0.0.x（**需核实可用性**） | 17 / 21 |
| 4.0.x | 2025.1.x（**需核实**） | 未跟上 | 17 / 21 |

两个关键事实：

1. **SCA 与 Spring Cloud 同号对齐**（2023.0.x 对 2023.0.x）。Boot 3.4 对应的 SC 2024.0.x 在 SCA 侧存在版本空档，因此"Boot 3.4 + SCA"不是可靠组合——这直接排除了任务描述中 3.4 这个选项。
2. **Boot 3.3 的 OSS 窗口已过**。按 Spring 13 个月 OSS 策略推算，3.3（2024 年中发布）在 2025 年内就结束 OSS 维护，3.4 在 2025 年底结束（**精确日期需核实**）。也就是说：2026 年新起一个模板，落点选 3.3/3.4 等于"上线即欠补丁"。真正合理的目标是 3.5.x，前提是 SCA 2025.0.0.x 经过验证。

### 2.2 三套候选组合

| 方案 | Boot | Cloud | SCA | Nacos | 定位 | 判断 |
|---|---|---|---|---|---|---|
| **A 保守可落地** | 3.3.x | 2023.0.x | 2023.0.3.x | 2.4.x / 2.5.x | 资料最多、踩坑最少、SCA 最稳 | 能用，但已无 OSS 补丁，只适合"先跑通"而不是"长期模板" |
| **B 生命周期优先** | 3.5.x | 2025.0.x | 2025.0.0.x | 2.5.x 或 3.x | 唯一还在 OSS 窗口内的 3.x 组合 | **推荐作为新模板落点**，前提是 SCA 2025 的 Nacos/Sentinel 行为验证通过 |
| **C 观望** | 4.0.x | 2025.1.x | 无 | 3.x | 框架大版本刚换（Spring Framework 7） | 生态滞后 12~18 个月，2026 年不建议做生产模板 |

选择规则很简单：

- 如果新模板要求"三年内不折腾" → 选 B，接受 SCA 2025 的验证成本。
- 如果新模板要求"这个月就要有东西跑" → 选 A，但在文档里写明"这是一条已知短命的技术线"。
- 无论选哪个，都不要选 3.4：SCA 没有对得上的版本号，一旦出问题无人可问。

### 2.3 各组件目标版本建议

| 组件 | 目标 | 理由 | 注意事项 |
|---|---|---|---|
| Nacos | 2.4.x / 2.5.x（保守）或 3.x（进取） | 鉴权、控制台、稳定性均优于 2.2.3 | 3.x 对 2.x 客户端的兼容范围**需核实**；升级需先备份 `nacos_config` 库 |
| Sentinel | 1.8.x 最新补丁 | 与 SCA 版本绑定，不宜自行跳版本 | **1.8.6 的 WebMVC 适配包基于 `javax.servlet`**，Boot 3 需要 Jakarta 适配版本（**版本号需核实**），这是 Sentinel 能否在 Boot 3 上工作的关键 |
| Seata | 2.x（Server 与客户端同版本） | Server 侧鉴权/控制台才可用；客户端才支持 Boot 3 | 1.7 → 2.x 配置项与注册中心配置有变化（**细节需核实**）；AT 模式 undo_log 表结构需确认兼容 |
| Kafka | Broker 3.9.x（3.x 末版）；客户端同步到 3.9.x | 3.9 是 3.x 的收尾版本，4.x 的迁移前置 | 客户端 2.8.0 必须一起升，否则新协议用不上；4.x 需先确认客户端版本下限 |
| SkyWalking | 维持 9.7 或升 10.x | 与 Boot 3 迁移解耦，二期再动 | Boot 3 插件支持与 ES 7.17 兼容性都要实测 |
| Spring Boot Admin | SBA 3.x | 2.7 client 不能连 Boot 3 应用 | 服务端与客户端必须同大版本 |
| Swagger | `springdoc-openapi` 2.x | Boot 3 唯一现实选择 | 注解体系与 UI 路径全变，属于"重写接口文档层"而非"改个依赖" |

### 2.4 可观测性：两条路线，别在升级时一起换

| 维度 | 路线 1：继续 SkyWalking | 路线 2：Micrometer Observation + OTel + Tempo |
|---|---|---|
| 接入方式 | `-javaagent` 挂载，零代码侵入 | 引 `micrometer-tracing-bridge-otel` + OTLP exporter，代码/配置侵入 |
| 与 Boot 3 关系 | Agent 与 Boot 版本解耦，但插件适配要验证 | Boot 3 的 Observation API 原生支持，是"官方路线" |
| 已有投入 | ES 7.17 + OAP + UI 已跑通，复用度高 | Tempo 是新增组件，Grafana 可复用，ES 可退为日志存储 |
| 迁移风险 | 低（不动业务代码） | 中（traceId 注入、日志关联、采样策略都要重配） |
| 建议 | **一期保留** | **二期再评估**，等 Boot 3 稳定后再做 |

结论：**Boot 3 迁移和可观测性换代必须分开做**。一次改两件事，出问题时无法定位是框架问题还是链路问题。

---

## 3. 升级硬约束清单（基于实际 pom 的核查结果）

### 3.1 先看三个实测结论

1. **业务代码迁移量很小**：`sjsj` 模块 pom 只有 7 个依赖；全仓 `javax.*` 引用只有 **8 处 / 3 个文件**：
   - `src/main/java/cn/benma666/sjsj/demo/domain/SysSjglTyzdDemo.java`：`javax.persistence.{Column,GeneratedValue,Id,Transient,Entity,Table}`（6 处）
   - `src/main/java/cn/benma666/sjsj/demo/controller/TyzdController.java`：`javax.servlet.http.HttpServletRequest`
   - `src/main/java/cn/benma666/sjsj/cloud/FeignDemoController.java`：`javax.annotation.Resource`
2. **真正的成本在框架层**：`my-parent` 的 `dependencyManagement` 有上百个依赖，其中 `cn.benma666` 坐标下的 `fastjson`/`druid`/`beetlsql`/`xxl-job-core`/`kettle-*` 都是**自研重打包**。这些包拿不到上游的 Boot 3 兼容版本，必须自己重新打包、重新验证——这是无法用"改版本号"解决的工程量。
3. **配置中心已经用对了姿势**：`application-cloud.yaml` 使用的是 `spring.config.import: optional:nacos:sjsj-cloud.yaml`，没有 `bootstrap.yml`。这意味着 SC 2021 → 2023/2025 的"bootstrap 废弃"这一关**已经提前过了**，属于加分项。

### 3.2 硬约束逐项

| # | 约束 | 现状 | 影响 | 处置 |
|---|---|---|---|---|
| 1 | `javax.*` → `jakarta.*` | 业务代码 8 处；父 pom 显式声明 `javax.servlet:servlet-api:2.5`、`javax.persistence:persistence-api:1.0.2`、`javax.activation:1.1.1`、`com.sun.mail:javax.mail:1.6.2` | **阻塞**。父 pom 里的 `javax.servlet-api 2.5` 会和 Boot 3 的 `jakarta.servlet-api 6` 同时出现在 classpath，导致 `NoSuchMethodError`/类冲突，且排查困难 | 删除全部 `javax.*` 显式坐标；代码改包名；邮件统一到已存在的 `jakarta.mail 2.0.1` / `jakarta.activation 2.0.1` |
| 2 | Spring Security 6 配置方式 | 业务代码未直接配置；仅父 pom 硬编码 `spring-security-crypto:5.6.1`；应用侧用 `spring.security.user` 做 actuator Basic 认证 | **高**。`WebSecurityConfigurerAdapter` 在 Security 6 已移除，安全配置在 `myutils-spring-boot-starter` 内部，必须由框架层改写为 `SecurityFilterChain` + `AuthorizationManager`；`spring-security-crypto 5.6.1` 的硬编码版本会与 Boot 3 的 Security 6.x 冲突 | 删除硬编码版本，交给 Boot BOM 管理；框架层安全配置重写；`spring.security.user` 可保留（仅够 actuator 用） |
| 3 | 配置属性被移除/重命名 | `application.yaml` 使用 `spring.redis.*`（host/port/password/lettuce） | **高，且是静默失败**。`spring.redis.*` 在 Boot 3 已移除，必须改为 `spring.data.redis.*`，否则 Redis 配置不生效但应用照常启动 | 全量替换并逐个回归 |
| 4 | Actuator 端点变化 | `management.endpoints.web.exposure.include` 中含 `httptrace` | **中**。Boot 3 中 `httptrace` 已被 `httpexchanges` 取代（**需核实**），配置写了不生效，Boot Admin 对应页面会空白 | 改端点名并验证 SBA 页面 |
| 5 | Druid 自动配置机制 | `druid-spring-boot-starter 1.2.22`（重打包） | **高**。Boot 3 只认 `META-INF/spring/...AutoConfiguration.imports`，旧 starter 的 `spring.factories` 不再被加载 → 数据源静默不生效或启动报错 | 换 `druid-spring-boot-3-starter`（重打包版本需自建） |
| 6 | Sentinel 适配 | `spring-cloud-starter-alibaba-sentinel`（SCA 2021） | **高**。1.8.6 的 WebMVC 适配包基于 `javax.servlet`，Boot 3 下 `SentinelWebInterceptor` 无法注册 | 随 SCA 2023.0.x/2025.0.x 引入 Jakarta 适配版本，并单独验证 Dashboard 连通与规则下发 |
| 7 | Seata 客户端兼容 | **当前 pom 中没有 Seata 客户端依赖**，只有 Server 1.7.0 | **中**。说明分布式事务实际未接入，升级时可以"直接选 2.x 客户端起步"，省掉一次迁移；但 Server 1.7 若要与 2.x 客户端通信需版本对齐 | 统一 Server/客户端到 2.x，再按 `doc/cloud/08-seata.md` 重跑验收 |
| 8 | Spring Cloud starter 变更 | 父 pom 声明 `spring-cloud-starter-zipkin:2.2.8.RELEASE` | **中**。这是 Hoxton 世代的产物，与当前 SC 2021 已不匹配，Boot 3 下完全不可用 | 直接删除；链路追踪走 SkyWalking Agent，不需要 zipkin starter |
| 9 | Third-party：Flowable | 6.8.1（starter + ui-idm + ui-modeler + app-engine-rest + bpmn-layout） | **阻塞**。6.x 基于 javax，Boot 3 无法启动；7.x 需 Java 17+/Jakarta，且有 API 与引擎行为变更 | 单独排期：先评估 7.x 迁移成本，或把工作流降级为独立 Boot 2.7 服务 |
| 10 | Third-party：Kettle | 8.3.0.0-371（4 个重打包模块） | **阻塞**。老 Pentaho 栈依赖 javax 与大量 XML/Swing 组件，且已被重打包，无上游升级路径 | 最现实的做法：把 ETL 能力拆成独立进程/独立服务，不让它跟主应用同 JVM 升级 |
| 11 | Third-party：Swagger | `io.swagger:*:1.6.2` | **高**。Boot 3 无可用版本 | 换 `springdoc-openapi` 2.x，接口注解与 UI 全部重做 |
| 12 | Third-party：XXL-JOB | 2.4.1（重打包 `xxl-job-core`） | **中**。客户端与调度中心版本强绑定 | 客户端与 admin 一起升到 Boot 3 兼容线（**版本需核实**） |
| 13 | Third-party：FastDFS 客户端 | `tobato:fastdfs-client:1.27.2` + `bestwu:fastdfs-client-java:1.27` | **中**。两个客户端均已无维护 | 项目已引入 `minio 8.5.6`，建议统一到 MinIO，FastDFS 只做历史兼容 |
| 14 | 依赖坐标过时 | `oracle.ojdbc:ojdbc:6`、`postgresql:9.3-1102.jdbc41`、`mysql:mysql-connector-java:8.0.33` | **高**。ojdbc6 是 JDK 6 时代驱动，在新 JDK 上的 TLS/字符集行为不可控；MySQL 坐标已废弃 | ojdbc → `ojdbc11`；PG → `42.x`；MySQL → `com.mysql:mysql-connector-j` |
| 15 | 加密/网络库过旧 | `bcprov-jdk15on:1.56`、`com.jcraft:jsch:0.1.55` | **高（安全）**。两者都有多年未修的历史漏洞面 | BouncyCastle → `bcprov-jdk18on`（注意国密 SM 算法实现需回归）；JSch → `com.github.mwiede:jsch` |
| 16 | JSON/XML 老栈 | `net.sf.json-lib:json-lib:2.4`、`xom:1.3.9`、`dom4j:1.6.1`、`axis:1.4` 系列、`jersey-client:1.19.4` | **中**。不阻塞编译，但 axis 依赖 `javax.xml.rpc`（JDK 11 起已移除），在 JDK 21 上属于"靠自带 jar 兜底" | 按调用方逐模块下线；XML→JSON 用 Jackson 重写；SOAP 客户端优先换 CXF 或直接 HTTP |
| 17 | POI 版本错配 | `poi 5.2.2` + `poi-ooxml-schemas 4.1.2` | **中**。schemas 属于 4.x，和 5.x 的 ooxml 搭配有类冲突风险 | 统一到 5.2.x 的 `poi-ooxml-full`/`poi-ooxml-lite` |
| 18 | 构建插件过时 | `spring-boot-maven-plugin 2.7.10` 内嵌 `springloaded 1.2.6` | **中**。springloaded 早已停止维护，Boot 3 不兼容 | 删除 springloaded 依赖；`maven-compiler-plugin` 的 `source/target` 改为 `release` |
| 19 | 运行方式 | 瘦 jar：`-cp sjsj.jar:lib/*` + `maven-dependency-plugin` 拷 `target/ext-lib` | **低但隐蔽**。Boot 3 的 loader/layered jar 不参与，升级本身不受影响；但 `lib/` 若新旧 jar 混放（同时存在 javax 与 jakarta 版），会出难以定位的类加载问题 | 升级时 `lib/` 必须整目录重建，不允许增量覆盖 |
| 20 | 框架 starter 传递依赖 | `sjsj` 未显式声明 web/security/redis starter，均由 `myutils-spring-boot-starter` 传入 | **高**。改父 pom 版本不会自动改掉 starter 内部锁定的版本，容易出现"BOM 是 Boot 3、运行时还是 Boot 2 的 jar" | 先出 `mvn dependency:tree` 基线，升级后逐项比对 |

> MyBatis、Nacos 客户端、Kafka 客户端这三项在任务描述中被提及，但实际情况是：MyBatis 未使用；Nacos/Kafka 客户端版本由 BOM 与父 pom 属性间接控制，需在升级时用 `dependency:tree` 确认，而不是改一个显式坐标。

### 3.3 升级风险热力图

```
阻塞级  ██████████  Flowable 6.8.1、Kettle 8.3
高风险  ████████    javax→jakarta（父 pom 的 servlet-api 2.5）、Security 6、Druid starter、
                    Sentinel 适配、spring.redis.* 静默失效、重打包依赖
中风险  ██████      Seata 1.7、Swagger 1.6.2、XXL-JOB 2.4.1、zipkin starter、POI 错配
低风险  ███         Lombok、Beetl、Hutool、MinIO、Quartz、POI 单体
```

### 3.4 本仓库之外必须同步的部分

| 组件 | 需要确认的点 |
|---|---|
| `sjsj-gateway` | Spring Cloud Gateway 4.x 的路由/过滤器 API 有变化；Sentinel 网关适配包必须换 Jakarta 版 |
| `sjsj-admin` | SBA 3.x 的 client 协议与服务端 UI 均变，必须与业务服务同批升级 |
| `myutils` / `myutils-spring-boot-starter` | 这是升级的真正主体：安全配置、数据源、日志、异常处理、BeetlSQL 集成全在里面 |
| Docker 目录 | `doc/docker/**` 中的镜像 tag、健康检查路径、SkyWalking Agent 目录需随版本更新 |

---

## 4. 收益 vs 成本

### 4.1 必须升级（安全 / 维护）

| 项 | 判断依据 | 不升级的后果 |
|---|---|---|
| Boot 2.7 → 3.x | 2.7 线 OSS 已于 2023-11 结束，之后没有任何官方安全补丁（CVE 只能靠商业订阅或自己打补丁） | 一旦 Spring 披露高危漏洞，只能二选一：自己改源码，或整体升级 |
| Spring Cloud 2021 → 2023/2025 | 与 Boot 2.7 同批 EOL | starter 生态不再修复，第三方集成问题无人响应 |
| `spring-security-crypto 5.6.1` 硬编码 | 锁死了一个 2021 年的安全组件版本 | 与框架其他部分版本漂移，补丁无法统一 |
| `bcprov 1.56`、`jsch 0.1.55`、`fastjson 1.2.83` | 都属于"多年无维护 + 历史漏洞面大"的组合 | 扫描工具会持续报高危，合规审计过不去 |
| Nacos 2.2.3 的鉴权 | 旧版鉴权依赖显式配置 token secret，默认值等同开放 | 内网被横向移动时，注册中心/配置中心直接失守 |
| JDK 21 + Boot 2.7 的组合 | Spring 官方只在 5.3.30+ 补齐 JDK 21 支持，Boot 2.7.12 带的版本更早（**需核实**） | 运行期 CGLIB 代理失败属于偶发故障，最难排查 |

### 4.2 建议升级（生态 / 性能）

| 项 | 收益 |
|---|---|
| Boot 3 + JDK 21 虚拟线程 | 对 I/O 密集型接口（Feign 调用、DB 查询）可显著降低线程占用；但需要 Boot 3.2+ 且要逐接口验证（Tomcat 支持需核实） |
| springdoc-openapi 2.x 替代 Swagger 1.6.2 | 接口文档与 Boot 3 同生命周期，OpenAPI 3 规范，UI 可维护 |
| Nacos 2.4+/3.x | 新控制台、更完整的鉴权与命名空间能力，容器化部署更顺 |
| Seata 2.x | 控制台可用、鉴权可用，且能真正把分布式事务落地（当前客户端都没接） |
| Kafka 客户端 2.8 → 3.9 | 与 KRaft Broker 的协议能力对齐，避免"Broker 是新版、客户端是老版"的功能空洞 |
| Micrometer Observation | 指标/链路/日志三者统一到 Observation API，是后续接 OTel 的前置条件 |

### 4.3 可暂缓（组件版本）

| 项 | 暂缓理由 |
|---|---|
| Kafka Broker 3.7.2 → 4.x | 3.7 仍在可用状态；4.x 移除 ZooKeeper 相关兼容，升级前要先确认客户端与运维工具链。**先把客户端升到 3.9 更有价值** |
| ES 7.17 → 8/9 | 不是业务选择，而是 SkyWalking 的存储选择；换 ES 等于换可观测性方案 |
| Docker 24 → 新版本 | 与业务无关，跟随宿主机发行版即可 |
| Sentinel 1.8.6 单独升级 | 它由 SCA 版本决定，单独升级只会引入不匹配 |
| Prometheus / Grafana | 与代码解耦，滚动升级即可 |

### 4.4 成本构成（工作量级，不用天数）

| 成本项 | 量级 | 说明 |
|---|---|---|
| 业务代码 `javax.*` 迁移 | **S** | 8 处引用，机械替换，半天级 |
| 配置文件迁移 | **S~M** | `spring.redis.*`、actuator 端点、Druid 参数；风险在"静默不生效"而非改不动 |
| 框架层 `myutils-*` | **L** | 安全配置重写、BeetlSQL/Druid 集成重做、异常与日志链路验证，是最大的不确定项 |
| 重打包依赖（fastjson/druid/beetlsql/xxl-job/kettle） | **L** | 每个都要单独出 Boot 3 分支并回归，且没有上游支持 |
| Flowable / Kettle | **L** | 前者是 API 级迁移，后者可能只能"拆出去" |
| 中间件升级（Nacos/Seata/Kafka/SkyWalking） | **M** | 配置 + 数据迁移 + 验收清单重跑，`doc/cloud/*` 里的验收脚本可复用 |
| 回归测试 | **L** | 当前仓库几乎没有自动化测试，这是升级最大的隐性成本 |

> 结论性的成本判断：**代码迁移便宜，验证贵**。真正卡住升级的不是"改不改得动"，而是"改完能不能证明它是对的"。

---

## 5. 两条可选路线

### 路线 A：保持现状，补齐监控/测试/文档，业务落地后再升级

**适用条件**

- 近期目标是"把 Cloud 体系跑通、作为学习样本 + 面试素材"，没有对外交付压力。
- 业务代码还在快速变化，此时升级会反复返工。
- 只有 1 个人投入，无法同时承担"升级 + 业务 + 回归"。

**执行步骤（概览）**

1. **版本收口**：`spring-boot.version` 从 2.7.12 收敛到 2.7 线最后一版（2.7.18），这是 2.7 线上唯一还带后期修复的版本。
2. **依赖体检**：跑 `mvn dependency:tree` 出基线；接 OWASP Dependency-Check / Trivy 做一次全量扫描，把高危项列成清单。
3. **配置外置**：把 yaml 里的数据库口令、xxl-job 口令、Druid 控制台口令改为环境变量（当前是明文硬编码）。
4. **端点收窄**：生产 profile 只保留 `health,info,metrics,prometheus`，关掉 `env/configprops/heapdump/threaddump/beans`。
5. **可观测性补全**：SkyWalking 采样率、慢 SQL 阈值、Grafana 告警规则、SBA 告警通知补齐。
6. **测试兜底**：至少给核心链路（登录、数据对象增删改查、Feign 调用）加集成测试，这是后续任何升级的前置资产。
7. **版本冻结**：写死依赖版本，禁止 `LATEST`/`RELEASE`，任何新增依赖需记录来源与版本理由。

**工作量级**：**S~M**（收口 + 体检 + 加固），测试补齐单独算 **M**。

**回滚策略**

- 升级 2.7.18 属于补丁级，保留旧镜像 tag，配置用 Git 管理，出问题 `docker compose` 回退镜像即可。
- 配置改动（端点收窄、口令外置）必须走"先加新配置、再删旧配置"的顺序，避免一次性切换。
- 数据库不做破坏性 DDL，所有变更脚本可回滚。

**这条路的代价要说清楚**：等于主动接受"未来 12 个月没有官方安全补丁"，所以必须靠 6.2 的加固措施对冲。

---

### 路线 B：新项目模板直接上 Boot 3.3/3.5 + SC 2023/2025 + JDK 21，老项目逐步迁移

**适用条件**

- 有一个明确的新项目/新模板要落地，且允许"新代码用新栈、老代码不动"。
- 团队能接受一段时间内同时维护两套父 pom。
- Flowable/Kettle 这两个硬阻塞在新项目里不是刚需（或可以拆成独立服务）。

**执行步骤（概览）**

1. **另起父 pom**：新建 `my-parent-boot3`（或新分支），不要在原地改版本。两套 BOM 并存，互不干扰。
2. **模板先行**：先做一个"最小可运行骨架"——web + 数据源（Druid Boot3 starter + BeetlSQL）+ Redis + Kafka + Nacos + Sentinel + actuator + springdoc，跑通即验证了 80% 的硬约束。
3. **框架层改造**：`myutils-spring-boot-starter` 出 Boot 3 分支，重点改 Security 6 配置、Druid 自动配置注册方式、异常与日志切面。
4. **重打包依赖逐个击破**：按"使用频率 × 替换难度"排序，先做 fastjson/druid/beetlsql，再评估 xxl-job，最后处理 kettle。
5. **硬阻塞隔离**：Flowable 6.8.1 与 Kettle 8.3 各自做成独立 Boot 2.7 服务，通过 HTTP/消息与新服务协作；等 Flowable 7 迁移评估完成再合并。
6. **中间件同步**：Nacos/Seata/Kafka 在测试环境先起一套新版本，用命名空间/端口与旧环境隔离。
7. **双栈并行**：新老服务用不同 `spring.application.name`、不同 Nacos group/namespace、不同端口段，网关按路径灰度切流。
8. **老项目渐进**：只在新功能上迁移，不做"整服务重写"。

**工作量级**：**L**。骨架部分 **M**，框架层 + 重打包依赖 **L**，硬阻塞处理 **L**（且不确定）。

**回滚策略**

- 双栈并行本身就是回滚手段：网关把流量切回老服务即可，不需要回滚代码。
- Nacos 用 namespace 隔离，配置不会串；数据库共用时只做增量 DDL（新表/新字段，不改不删）。
- 消息侧用不同 topic 前缀，避免新老消费者互相抢消息。
- 每次只切一个服务/一条链路，观察指标（错误率、P99、GC）后再扩大范围。
- 瘦 jar 部署要保留完整 `lib/` 目录快照，回滚时整目录替换而不是覆盖。

### 5.1 两条路线对比

| 维度 | 路线 A（保持 + 加固） | 路线 B（新模板 Boot 3） |
|---|---|---|
| 首次投入 | S~M | L |
| 一年内风险 | 无官方安全补丁，靠加固对冲 | 双栈维护成本，人员上下文切换 |
| 长期收益 | 低（技术债累积） | 高（模板可复用，生态在维护窗口内） |
| 对业务的干扰 | 几乎为零 | 中（需要并行验证环境） |
| 最适合的场景 | 学习样本 + 单人推进 + 业务未定型 | 有真实交付 + 需要长期模板 |
| 关键前提 | 能接受"冻结版本" | 能接受"两套父 pom 并存" |

---

## 6. 最终建议

### 6.1 结论（执行版）

**按路线 A 执行，封版即整体升级。**

**阶段一（现在 ~ 封版）：把模板做扎实，不升级大版本**

1. 版本收口：`my-parent` 管理全部版本，业务项目零版本号；同名类冲突（druid、fastjson、nacos-client）在公共 starter 里排除并注明原因。
2. 安全基线：6.2 的 10 条逐条落地（密钥外置、actuator 收窄、中间件鉴权、依赖扫描）。
3. 测试兜底：`myutils` 已接入 Mockito + Testcontainers；后续给登录、数据对象增删改查、Feign 调用补集成测试，这是升级唯一的"安全网"。
4. 运维脚本：`cloudctl.ps1` / `cloudctl.sh` 形成"归集 → 打包 → 部署 → 验收 → 销毁"闭环，保证升级后能快速重建环境验证。

**阶段二（封版节点）：一次性整体换血**

| 维度 | 动作 |
|---|---|
| 版本 | Boot 3.5.x + SC 2025.0.x + SCA 2025.0.0.x + JDK 21，三件套一起换，不保留 2.7 分叉 |
| 项目 | `my-parent`、`myutils`、`myutils-spring-boot-starter`、`sjsj`、`sjsj-gateway`、`sjsj-admin`、`sjsj-vue3-ts` **同批次升级** |
| javax → jakarta | 全量替换（当前统计迁移点仅 8 处，成本可控） |
| Flowable | 直接上 7.x（无历史流程定义负担），不再为 6.8.1 妥协 |
| Kettle | 不阻塞主链路：保持现有集成为独立专项，主版本升级不等待它 |
| 自研/定制组件 | BeetlSQL、druid、fastjson、xxl-job 拉官方最新代码重新合并打包，替换旧 fork；替换后同步删除 `my-parent` 里的兼容排除项 |
| 可观测性 | SkyWalking 无历史包袱，升级时评估切 OTel Collector + Tempo，或继续用 SkyWalking 9.x/10.x；核心是"别在升级同一次里既换框架又换链路" |
| 配置 | `spring.redis.*` → `spring.data.redis.*`；`management.endpoints.web.exposure.include` 合并到一处；`httptrace` 端点移除 |

**验收标准**：`cloudctl.sh init` 起全新环境 → `deploy all` → `verify` 全绿 + 前端页面可用 + demo 接口（Kafka/Seata）可用，视为升级完成。

**为什么不是"现在就升"**：当前风险不是"版本旧"，而是"没有回归测试 + 正在学习验证"。现在换，会把"学框架"和"调升级问题"混在一起，出问题无法判断是用法错了还是版本不兼容。

**为什么不是"什么都不做"**：Boot 2.7 已无官方补丁、Nacos 2.2.3 鉴权是真实攻击面、配置里有明文口令。这些按 6.2 在当前栈就要解决，与升不升级无关。

### 6.2 若暂不升级，当前栈必须补的安全与运维措施

| # | 措施 | 具体做法 | 优先级 |
|---|---|---|---|
| 1 | 内网隔离 | Nacos/Seata/Kafka/ES/SkyWalking 只监听内网地址；宿主机防火墙只放行网关端口；Docker 网络不对公网暴露管理端口（8848/7091/9200/5601） | 高 |
| 2 | Actuator 收窄 | 生产 profile 只留 `health,info,metrics,prometheus`；关闭 `env/configprops/heapdump/threaddump/beans`；`shutdown` 保持 false | 高 |
| 3 | 密钥外置 | yaml 中的 DB 口令、xxl-job 口令、Druid 控制台口令、Nacos 口令全部改为环境变量或外部配置；仓库中不出现明文 | 高 |
| 4 | 依赖漏洞扫描 | 固化 `mvn dependency:check` + Trivy 镜像扫描到构建流程；对 `bcprov 1.56`、`jsch 0.1.55`、`fastjson 1.2.83`、`ojdbc6` 建单独的豁免/替换清单 | 高 |
| 5 | 版本冻结策略 | 依赖版本全部写死；禁止动态版本；任何新增依赖必须记录"来源 + 维护状态 + 替代方案"；父 pom 变更走评审 | 高 |
| 6 | 镜像与基线扫描 | 基础镜像固定 tag（不用 `latest`）；定期重建镜像拉取安全补丁；镜像仓库开启扫描 | 中 |
| 7 | 中间件鉴权 | Nacos 开启鉴权并显式设置 token secret；Sentinel Dashboard 改默认口令；Seata/ES 关闭默认账号或改密 | 高 |
| 8 | 备份与演练 | `nacos_config`、`seata`、业务库定期备份；每季度做一次"删库重建 + 按 `doc/cloud/README.md` 验收清单复跑"演练 | 中 |
| 9 | 日志审计 | 登录失败、权限拒绝、配置变更、actuator 敏感访问落审计表（项目已有 `sys_log_htrz`，补齐这几类事件） | 中 |
| 10 | 补丁通道 | 订阅 Spring 安全公告 + NVD；对 Boot 2.7 建立"商业支持 or 自打补丁"的决策记录 | 中 |

### 6.3 决策记录应该怎么写

建议在项目 README 或本目录下留一段"技术债登记"，写清三件事：

- **已知 EOL 组件清单**（本文第 1 节即可作为附件）；
- **不升级的理由与触发条件**（6.1）；
- **补偿性控制措施**（6.2 的 10 条，逐条标注负责人与完成状态）。

评审时被问"为什么用 EOL 版本"，能拿出这三样，结论就从"技术债"变成"有意识的取舍"。

---

## 7. 面试 / 评审可能被问到的 5 个问题

**Q1：Spring Boot 2.7 都 EOL 了，为什么还留着？**

因为升级的瓶颈不在 Spring 本身，而在两个硬阻塞：Flowable 6.8.1 与 Kettle 8.3 都是 javax 世代，Boot 3 下无法启动；同时 `myutils` 框架层和 fastjson/druid/beetlsql 等依赖是自研重打包，拿不到上游 Boot 3 版本。在这种结构下强行升级，成本主要花在"重新打包 + 回归验证"，而不是"改代码"。所以策略是：老服务冻结 + 加固，新项目另起 Boot 3 模板线，两条线并行。

**Q2：JDK 21 配 Boot 2.7 能跑吗？为什么不推荐？**

能跑，但不是官方验证组合。关键点在 Spring Framework：Boot 2.7.12 带的 5.3.26 对 JDK 21 的 class 文件版本（65）支持不完整，CGLIB 代理 21 编译的类可能失败；5.3.30 之后才补齐（具体边界需核实）。所以如果必须留在 2.7，至少收敛到 2.7 线最后一版，并且避免对 21 编译的类做类代理。

**Q3：Boot 3 升级最痛的是什么？**

三个：① `javax.*` → `jakarta.*`，痛的不是业务代码（本项目只有 8 处），而是父 pom 里显式声明的 `javax.servlet-api 2.5`、`javax.persistence-api` 这些"看起来无害"的坐标，它们会和 Jakarta 版同时在 classpath；② Spring Security 6 移除 `WebSecurityConfigurerAdapter`，安全配置在框架层，必须重写；③ 配置项静默失效，比如 `spring.redis.*` 在 Boot 3 已移除，改成 `spring.data.redis.*` 才会生效，不改也能启动，是最难发现的一类问题。

**Q4：Spring Cloud Alibaba 版本怎么选？**

SCA 与 Spring Cloud 同号对齐（2023.0.x 对 2023.0.x）。所以不是"选最新的 SCA"，而是"先定 Cloud 代，再选同号的 SCA"。Boot 3.4 对应的 SC 2024.0.x 在 SCA 侧存在版本空档，因此 3.4 不是可靠组合；实际可选的是"Boot 3.3 + SC 2023.0 + SCA 2023.0.x"或"Boot 3.5 + SC 2025.0 + SCA 2025.0.0.x"。考虑到 3.3 的 OSS 窗口已过，新模板应优先验证后者。

**Q5：可观测性为什么保留 SkyWalking，不直接上 OTel + Tempo？**

因为要把两件事解耦。SkyWalking 是 `-javaagent` 无侵入接入，与 Boot 版本解耦，现有 ES/OAP/UI 已经跑通，复用成本最低；OTel 虽然和 Boot 3 的 Observation API 更契合，但要动代码、改采样、重新做日志关联，属于"第二件大事"。升级时同时改框架和可观测性，出问题无法判断是框架回归还是链路配置错误。所以一期保留 SkyWalking，二期再评估 OTel。

---

## 8. 全项目评估复盘（2026-11-14）

### 8.1 本轮已修复的真实故障

| # | 现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 启动报 `NoSuchFieldError: DbType gaussdb` | seata-all 传递 `com.alibaba:druid:1.2.6`，与 `cn.benma666:druid:1.2.22` 同名类冲突 | starter 中排除 `com.alibaba:druid` |
| 2 | IDE 报 `1.2.83_noneautotype conflict with 1.2.83` | 见 8.2：`1.2.83_noneautotype` 来自 Sentinel 1.8.6 `sentinel-transport-common` 的官方依赖；`cn.benma666:fastjson` 是**有代码定制**的版本，不能替换 | 在 druid-starter / sentinel-starter / seata 三处排除 `com.alibaba:fastjson`，只保留 `cn.benma666:fastjson:1.2.83` |
| 3 | `Client not connected, current status:STARTING` | seata 1.7.0 传 nacos-client 2.2.0，服务端 2.2.3 | `my-parent` 强制 2.2.3 |
| 4 | 容器跑旧 jar，新接口 404 | Dockerfile `WORKDIR /benma666/sjsj` 指向遗留子目录 | 改为 `/benma666` |
| 5 | 启动失败 `No qualifying bean of type GatewayFeignClient` | `@EnableFeignClients` 只扫 `cn.benma666.sjsj.cloud`，客户端在 `demo.cloud` | 扫描范围改为 `cn.benma666.sjsj` |
| 6 | 前端白屏、`reading 'reactive'` | 按包名手动 `manualChunks` 造成 vue 与 @kangc 的 chunk 循环依赖 | 交由 Rollup 自动分包 |

### 8.2 定制开源项目的事实核查

| 项目 | 仓库版本 | 与上游的差异（`git diff` 实测） | 是否有真实代码改动 | 处置建议 |
|---|---|---|---|---|
| `fastjson` | 1.2.83 | `src/main/java/com/alibaba/fastjson/JSONObject.java` +43 行 | **有**：新增 `JSONObject.set(String path, Object value)`（内部 `JSONPath.set`）按 JSONPath 赋值；`get`/`containsKey`/`getJSONObject`/`getJSONArray`/`getObject` 支持 `"$.a.b"` 路径；`containsKey` 兼容值为 null 的情况 | **必须保留定制版**，不能换官方；官方 1.2.83 与 `1.2.83_noneautotype` 都没有 `set()`，替换即编译失败 |
| `beetlsql` | 3.30.11-RELEASE | `DSTransactionManager.java` 10 增 10 删 | **有**：事务回滚未恢复非事务状态的修复 | 把该补丁合到官方最新后重打包 |
| `druid` | 1.2.22 | 仅 6 个 pom（坐标/打包） | 当前 `master` 分支上**只有 pom 差异** | 不直接替换；如需升级，按"合并官方新版本 + 保留打包配置"处理 |
| `xxl-job` | 2.4.1 | 8 个 pom + 2 个 md | 当前 `jingma` 分支上**只有 pom/文档差异** | 同上，不直接替换 |

> `1.2.83_noneautotype` 的来源已定位：`myutils-spring-boot-starter → cn.benma666:druid-spring-boot-starter → sentinel-transport-simple-http → sentinel-transport-common`，该依赖由 Sentinel 1.8.6 官方声明，不是本项目引入。
> `druid` / `xxl-job` 的差异来自当前检出的分支；若定制点在其它分支或未提交，以那个分支为准，不做"直接换官方"的处理。


### 8.3 待修问题清单

| 项目 | 问题 | 证据 | 影响 | 优先级 |
|---|---|---|---|---|
| my-parent | 定制包与官方同名包的排除规则分散在 starter 三处，新增依赖时容易再引入官方 fastjson | `myutils-spring-boot-starter/pom.xml` 的 druid-starter / sentinel / seata 三处 exclusion | 一旦漏排除，IDE 报冲突、运行期丢失定制方法 | 高 |
| my-parent | `modules` 全被注释，构建依赖手工安装顺序 | `pom.xml` L75-L80 | 新环境/CI 无法一条命令构建 | 高 |
| starter | Web 层代码（`IndexController`、`MyResponseBodyAdvice`）放在 starter 里 | `myutils-spring-boot-starter/src/main/java/.../web/` | 分层边界模糊，任何引 starter 的项目都被塞 Web 组件 | 中 |
| sjsj | 无独立全局异常处理，依赖 starter 的响应封装 | `grep ControllerAdvice` 在 `sjsj/src` 无命中 | 未捕获异常走默认错误页，可能泄露堆栈 | 高 |
| sjsj | 配置中明文口令（Nacos/Druid/xxl-job/SBA） | `application*.yaml` | 泄露风险 | 高 |
| sjsj | actuator 暴露 `env/configprops/heapdump` | `application.yaml` management 段 | 敏感信息与内存转储可被读取 | 高 |
| sjsj | demo 与业务代码同目录（`demo.mq`/`demo.seata`/`demo.cloud`） | `src/main/java/cn/benma666/sjsj/demo/` | 业务包污染，模板不干净 | 低 |
| sjsj-gateway | 硬编码内网 IP、默认 `admin/admin123` | `application.yaml` L13-L31、L74-L86 | 换环境要改代码 | 高 |
| sjsj-admin | 默认账号 `admin/admin123` | `application.yml` | 弱口令 | 高 |
| 前端 | dist 85MB，其中 `source-han-sans-normal.js` 44MB | 构建产物 | 首屏/带宽浪费 | 中 |
| 前端 | `vite-plugin-compression` 在 Windows 下打印/生成 `dist/F:/...` 路径 | `vite.config.ts` | 产物路径异常风险，CI 不稳定 | 中 |
| 全体系 | 脚本/常量依赖本机路径（`D:\devtool\...`、`F:\repository`） | `cloudctl.ps1` | 换机不可用 | 中 |

### 8.4 最需要先修的 8 条（按投入产出排序）

1. 把"定制包 vs 官方同名包"的排除规则写进 starter 注释并在 CI 加依赖树断言（已三处排除，需防止新增依赖再带回来）。
2. sjsj 补全局异常处理 + 统一错误响应（避免堆栈外泄，也是后续升级的回归基础）。
3. 口令与 IP 全部外置为环境变量，`application*.yaml` 只留占位符。
4. actuator 收窄到 `health,info,metrics,prometheus`（生产 profile）。
5. `my-parent` 恢复 modules 或用聚合 pom，保证"一条命令构建全体系"。
6. 网关/admin 默认口令改造 + 只监听内网。
7. 前端字体按需加载（vxe-table 字体拆包或改用系统字体），把 85MB 降下来。
8. 修 `vite-plugin-compression` 路径问题（或改用 build 后置脚本压缩），保证 Windows/CI 一致。

## 9. 新版本：在这上面重构，还是彻底重写？

**结论：骨架重写 + 资产复用（方案 B），不选原地升级，也不选彻底重写。**

| 方案 | 做法 | 优点 | 风险 | 判断 |
|---|---|---|---|---|
| A. 原地升级 | 在现有代码上直接改 Boot 3 | 改动最小 | 把 8.3 的结构问题全部带进新版本；`my-parent`/starter 的分层错误被固化 | 不选 |
| B. 骨架重写 + 资产复用 | 重建父 pom、starter、业务骨架；复用工具类、低代码引擎、前端 | 一次性修掉分层与安全问题，升级成本可控 | 需要 1 次明确的资产盘点 | **推荐** |
| C. 彻底重写 | 抛开现有代码重做 | 最干净 | 低代码引擎（ljq/sjdx）与业务沉淀全部重写，代价最高 | 不选 |

### 9.1 资产处置清单

| 资产 | 处置 |
|---|---|
| `myutils` 纯工具类 | **复用**（补 Mockito 测试后直接迁） |
| 低代码引擎（`ljq` / `sjdx` / `DefaultLjq` / `IndexController`） | **复用**，但拆成独立模块，不再塞进 starter |
| 统一响应/异常封装（`MyResponseBodyAdvice`） | 复用，移到业务模板层，并补 `@RestControllerAdvice` 全局异常 |
| `my-parent` 的版本管理 | 复用思路，重写为 Boot 3 版本链 |
| 定制 `fastjson` / `beetlsql` / `druid` / `xxl-job` | **不直接换官方**：把官方新版本代码合进各自 fork，保留定制代码与打包配置后重新打包 |
| Kettle 集成 | 独立专项，不参与主版本升级 |
| 前端 `sjsj-vue3-ts` | 复用页面与组件，重写构建配置（分包、字体、压缩） |
| demo 代码（Kafka/Seata/Feign） | 移入独立 demo 模块或直接删除，不进主模板 |

### 9.2 建议的执行顺序（封版后）

1. 先做 8.4 的 8 条，把当前模板"跑稳 + 安全"。
2. 在独立分支建 Boot 3 骨架（`my-parent-v4` + `myutils-spring-boot-starter-v4` + `sjsj-v4`），只迁 `myutils` 与低代码引擎。
3. 用 `cloudctl.sh init/deploy/verify` 起全新环境验收，通过后替换旧模板。
4. 定制组件替换放到骨架稳定之后，避免"同时改框架 + 改组件"两个变量叠加。

## 附录：核查方法与待核实清单

### A. 本文结论的核查方式（可复现）

```bash
# 1. 依赖基线（升级前后各跑一次，逐项 diff）
mvn -q dependency:tree -Dincludes=javax.*,jakarta.*,org.springframework.security
mvn -q dependency:tree -Dincludes=com.alibaba.cloud,org.springframework.cloud

# 2. 确认是否还有 javax 引用
#    代码：本项目实测 8 处 / 3 文件
#    配置：重点查 spring.redis、httptrace、javax

# 3. 中间件实际版本（以运行中的容器为准，不以文档为准）
docker ps --format "table {{.Names}}\t{{.Image}}"
```

### B. 本文标注"需核实"的项（升级前必须逐条确认）

| 项 | 核实方式 |
|---|---|
| Spring Framework 对 JDK 21 的完整支持从哪个 5.3.x 开始 | 查 Spring Framework 官方 Wiki 的 JDK 支持矩阵 |
| Boot 3 中 `httptrace` 是否已被 `httpexchanges` 取代 | 查 Boot 3 迁移指南的 Actuator 章节 |
| SCA 是否存在 2024.0.x，2025.0.0.x 是否 GA | 查 SCA 官方 release notes / 版本说明 |
| Nacos 3.x 对 2.x 客户端的兼容范围 | 查 Nacos 官方升级指南 |
| Sentinel 1.8.x 的 Jakarta 适配包版本 | 查 Sentinel 官方 release 与 SCA 对应依赖 |
| Seata 2.x 的 Boot 3 客户端支持与 AT 表结构兼容性 | 查 Seata 官方文档 + 实测 |
| Flowable 7.x 的 BPMN 兼容性与 API 变更 | 查 Flowable 7 迁移指南 |
| Pentaho/Kettle 10 的 JDK 与 Jakarta 支持 | 查 Pentaho 官方文档 |
| BeetlSQL 3.x 的 Boot 3 starter 名称与版本 | 查 Beetle 官方文档 |
| XXL-JOB 的 Boot 3 兼容版本 | 查官方 release |
| SkyWalking 9.7/10.x 对 Boot 3 的插件支持 | 查 SkyWalking 支持组件列表 + 实测 |
| ES 7.17 的生命周期节点 | 查 Elastic 官方支持矩阵 |
| Boot 3.3/3.4/3.5 的 OSS 支持截止月份 | 查 Spring 官方支持页面 |
