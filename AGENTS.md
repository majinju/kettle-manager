# AGENTS.md — 项目开发手册

> 本文件是长期规则手册，只写约束与可执行动作。进度、根因、commit/日期见 `docs/系统架构文档.md`；部署后检查项见 `docs/检查清单.md`；文档入口见 `docs/README.md`。

## 1. 项目构成与代码位置

| 模块 | 职责（主线） | 独立版本代码位置 |
|---|---|---|
| `pom.xml` | 根 POM，统一依赖版本与 Maven reactor 聚合 | — |
| `libs/myutils` | 基础工具库 | sb2 及更早为独立仓库：25pc `F:/workspace/libs-build`、笔记本 `D:/workspace/libs-build`；当前 monorepo 版本在 `libs/myutils` |
| `libs/myutils-spring-boot-starter` | Spring Boot starter | 同上，独立仓库历史版本 + monorepo 当前版本 |
| `libs/myutils-kettle` | Kettle 集成（`KettleManager`、日志监听），仅 kettle 线依赖 | 历史独立仓库同 `myutils`；主线代码在本仓 `libs/myutils-kettle` |
| `services/sjsj` | 后端主应用（数据世界 `sjsj`），产物 `sjsj.jar` | — |
| `services/sjsj-gateway` / `services/sjsj-admin` | 网关（Spring Cloud Gateway + Sentinel）/ 监控中心，仅 cloud 线启用 | — |
| `web/sjsj-vue3-ts` | 前端产物，ys/my 共用一套构建结果 | — |
| `docs/` | 设计文档、初始化 SQL、Docker/部署配置、检查清单 | — |
| `KettleEasyExpand` / `pentaho-kettle` | Kettle 插件扩展 / Kettle 8.3 源码 | 独立仓库，不并入 monorepo；按工作空间实际路径使用 |

- 独立仓库代码与本仓 `libs/*` 属不同版本（sb2=`cn.benma666`，主线=`cn.trimdata`）。修改公共缺陷：先在独立仓库对应分支改并验证，再同步 monorepo；禁止直接复用错误版本。
- 包名随线固定：主线 Boot4 用 `cn.trimdata`、版本 `0.5.0-SNAPSHOT`；归档 sb2 用 `cn.benma666`、版本 `0.4.0-SNAPSHOT`。禁止混用。

## 2. 分支管理（铁律）

- 活跃主线只有三条：`master` → `kettle` → `kettle-my`。通用代码在 `master`，Kettle 增量在 `kettle`，my/cloud 定制在 `kettle-my`。
- 归档线只有：`master-sb2`（原 `sb2`，SpringBoot2 阶段的 master）→ `kettle-sb2` → `kettle-my-sb2`。sb2 已进入归档期，只保留存在感与职责，不再开发、不再回灌、不再引用其资料做新决策。
- 历史 `0.1.x`、`0.2.x` 及任何 `-build` 等临时分支按计划清理，不得新建；不得在归档线上提交新功能。
- 合并方向单向：`master → kettle → kettle-my`；归档线 `master-sb2 → kettle-sb2 → kettle-my-sb2`。禁止逆向合并；通用修复必须落主线，禁止只提交特性分支。
- 并行开发一律用 `git worktree`：主目录跑 `master`，`kettle-worktree` 跑 `kettle`，`kettle-my-worktree` 跑 `kettle-my`。禁止在主工作区切分支。
- 标签：里程碑保留；`pre-merge/*` 用后即删（本地 + 双远端）；不打新归档标签。
- gitee `origin` 与内网 `mygit`（`192.168.1.25:3000`）必须同步推送，禁止单边提交。

## 3. 命名与职责边界

- `master` = 数据世界 `sjsj`：源码、产物、配置统一 `sjsj` 语义，产物名 `sjsj.jar`。禁止在 master 引入 kettle、`sjds.jar`、`/sjds-*`、数据大师字样；历史遗留按迁移清单逐步清除。
- 仅 `kettle` 线允许 Kettle 依赖、类名与配置；仅 `kettle-my` 线允许 cloud 组件（Nacos/Sentinel/Seata/Gateway/Admin）配置。
- 任何环境不得因命名不一致临时复制 jar 改名；产物名由构建统一产出。

## 4. 开发规则

- 依赖统一在根 `pom.xml`；禁止 fastjson 1.x，统一 fastjson2。
- Kettle/Pentaho jar 来自本地 Maven 仓库，不从官方仓库拉取；第三方公共依赖走 aliyun。Maven 3.9.9 不支持 `-llr`。
- 构建环境：主线 Boot4 用 JDK27（`D:/devtool/jdk27_win64`）；Maven 25pc 3.8.6 + `F:/repository`，笔记本 3.9.9 + `D:/repository`。
- 构建命令：`mvn -o -ntp -DskipTests -pl services/sjsj -am install`；前端 Vite 构建前先 `mv dist dist_prev_时间戳`，产物归集 `web/sjsj-vue3-ts/dist` → `dist/web/dist`。
- 前端禁止在 `computed` 中返回 vnode；动态内容用渲染函数；`setup` 中无 `this`。
- WebSocket 订阅按连接保存：token 变化必须销毁重建连接并重放订阅（`web/sjsj-vue3-ts/src/store/modules/socket.ts`）。
- Kettle 日志监听器注册必须在 `KettleEnvironment.init()`（`Kettle.use()`）之后，否则 NPE（`KettleManager.ensureLogListener()`）。
- 新环境必须能用本地构建产物 + 初始化 SQL 一键部署；禁止从线上拷贝前端静态文件或配置作为构建替代。

## 5. 部署规则

- 部署必须且只能使用两个脚本：本地 `docs/deploy/deploy.ps1`、服务器 `docs/deploy/deploy.sh`。所有生命周期动作（构建、上传、启停、备份、还原、校验）由脚本参数完成；禁止手工 scp/docker 命令作为最终部署手段。
- 排查过程可手工操作；定位后必须把修复回写脚本。脚本不新增；新功能以参数形式加入并写清注释，保证完整生命周期可管理。
- `deploy.sh` 必须 LF 换行；`.ps1` 上传前转 LF。
- 部署前必须备份：统一放服务器 `/data/backup/sjsj/`，命名 `<env>-<component>-<timestamp>`，保证可还原；确认发布无误后按保留策略统一删除，禁止散落备份。
- MySQL 容器首次启动自动按序执行 `docs/deploy/mysql/db/01_schema_base.sql` → `02_iot_tables.sql` → `03_sys_config.sql`；新增初始化 SQL 按序编号追加，不另起手工执行目录。
- my 环境必须按设计启用完整 cloud 体系（`SPRING_PROFILES_ACTIVE=mysql,cloud`，含网关/Nacos/Sentinel/Seata/Admin），禁止以 mysql-only 降级作为最终状态。
- `docs/deploy/docker-compose.yml` 是唯一 compose；profiles 是启动标签不是多套环境。ys/my 复用宿主 nginx 时容器 nginx 由 profile 关闭，宿主反代配置写入 compose 注释。

## 6. 测试规则

- 测试必须程序化：代码写在 `services/sjsj/src/test/java/` 下，每次部署由 `deploy.sh` 自动执行一遍，不依赖 AI 或人工点击。
- 测试账号与地址通过环境变量/系统属性注入，禁止写死正式环境密码；测试 reliance 不得破坏业务数据，必要时用临时账号并在结束后清理。
- 最小用例集（随功能迭代补充）：登录（含验证码处理）、菜单树加载、切系统往返、作业列表、作业图、转换管理、WebSocket 订阅、Kettle 任务链、权限边界、网关/配置中心健康检查、后端日志无新增异常。
- 前端 UI 用元素级探针（DOM 检查 + 多轮往返切换），不能只看截图；弹层验证遮挡与 z-index。
- QA 只保留 before/after 正式证据，`qa_verify_*` 过程截图与快照删除，测试垃圾不入库。

## 7. 线上环境（两个，按设计）

| 环境 | 访问 | 后端/前端 | 数据库 | Profile | 组件 | 账号 |
|---|---|---|---|---|---|---|
| ys 演示 | `https://trimdata.cn:2001/sjds/` | 宿主 nginx 2001 → 容器 nginx 8091 → app 8090 | 容器 `benma666-mysql`（3316） | `mysql` | 仅 sjsj + mysql，redis/nginx 容器不启 | `sys/sys_123` 公开演示 |
| my 正式 | `https://trimdata.cn:2000/`（根路径） | 宿主 nginx 2000 → 容器 nginx 8191 → app 8190 | 按设计使用宿主 MySQL 3306 | `mysql,cloud` | sjsj + gateway/admin + nacos/sentinel/seata + mysql/redis/nginx | 非公开，密码不得写入文档/测试代码 |

- 两个环境以外的旧部署（含 8096 `/data/cloud`）已取消，不得作为参考源。
- 作业实时日志走 WebSocket（`wsmddzc` 注册），排查不能只看 nginx 访问日志。
- 配置中心 Nacos `sjsj-gateway-gw-flow`：resourceMode 0=路由 1=API；`/sjsj-ht/default` 限流建议 ≥200 QPS。
- SkyWalking 9.7.0 的 `spring-webflux-6.x-webclient` 插件与 Spring 5.3 网关不兼容，已移入 `optional-plugins/`，勿移回。

## 8. 文档治理

- 不建 `archive/`/`legacy/`/`.bak` 归档目录；过期文档/脚本直接删，git 历史是唯一归档；最新版本不出现“旧版/归档”字样。
- 文件名不含日期，格式 `<类型>-<主题>.md`；SQL 用 `序号_主题.sql`，序号只增不复用。
- SQL 按库/用途独立存放：同库同用途能顺序执行的合并（段注释标明来源），不同数据库不合并，测试数据隔离。
- 文档过时即更新；新增顶层文档登记到 `docs/README.md`。

## 9. 已知噪音（非缺陷，勿误判）

- 页面首载并发请求偶发 429（前端提示“网络请求异常”），刷新后恢复。
- 网关每 10s 一条 Sentinel 规则刷新日志噪音，不影响业务。
