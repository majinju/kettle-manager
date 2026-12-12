# AGENTS.md — 项目开发手册

> 本文件是长期规则手册，只写约束与动作。进度与根因见 `docs/系统架构文档.md`；部署检查与回归用例见 `docs/检查清单.md`；待办见 `docs/任务清单.md`；文档入口见 `docs/README.md`。

## 1. 模块与代码位置

| 模块 | 职责 | 独立版本代码位置 |
|---|---|---|
| `pom.xml` | 根 POM，统一依赖版本与 Maven reactor 聚合 | `f:/workspace/my-parent`（原 my-parent 独立仓库，分支 `master`） |
| `libs/myutils` | 基础工具库 | `f:/workspace/myutils`（sb2，分支 `sb2`） |
| `libs/myutils-spring-boot-starter` | Spring Boot starter | `f:/workspace/myutils-spring-boot-starter`（sb2，分支 `sb2`） |
| `libs/myutils-kettle` | Kettle 集成（`KettleManager`、日志监听），仅 kettle/my 线依赖 | `f:/workspace/myutils-kettle`（sb2，分支 `sb2`） |
| `services/sjsj` | 后端主应用（数据世界 `sjsj`），master 产物 `sjsj.jar` | — |
| `services/sjsj-gateway` | 网关（Spring Cloud Gateway + Sentinel） | `f:/workspace/sjsj-gateway` |
| `services/sjsj-admin` | 监控中心 | `f:/workspace/sjsj-admin` |
| `web/sjsj-vue3-ts` | 前端，ys/my 共用一套构建产物 | `f:/workspace/sjsj-vue3-ts` |
| `KettleEasyExpand` | Kettle 插件扩展，不并入 monorepo | `f:/workspace/KettleEasyExpand`（分支 `master`） |
| `pentaho-kettle` | Kettle 8.3 源码，不并入 monorepo | `f:/workspace/pentaho-kettle`（分支 `jingma-8.3.0.0-371`） |

1.1 独立版本代码在本项目所在工作空间 `f:/workspace/` 下，目录名与模块名一致；不存在 `libs-build` 目录，禁止引用或重建。

1.2 修改公共缺陷时，先在对应独立仓库分支修改并验证，再同步 monorepo；禁止跨版本直接复用。

1.3 sb2 代码坐标为 `cn.benma666` / `0.4.0-SNAPSHOT`；主线为 `cn.trimdata` / `0.5.0-SNAPSHOT`。禁止混用。

## 2. 分支管理

2.1 活跃主线：`master` → `kettle` → `kettle-my`。通用代码在 `master`，Kettle 增量在 `kettle`，my 定制在 `kettle-my`。

2.2 归档线：`master-sb2`（SpringBoot2 阶段的 `master`）→ `kettle-sb2` → `kettle-my-sb2`。sb2 已进入归档期，只明确分支职责、不再开发、不再回灌；文档对其点到为止。

2.3 历史分支 `0.1.x`、`0.2.x` 保留；其他非职责分支计划清理。禁止新建无明确职责的分支（如 `-build`）。

2.4 合并方向单向：`master → kettle → kettle-my`；归档线 `master-sb2 → kettle-sb2 → kettle-my-sb2`。禁止逆向合并；通用修复必须落主线。

2.5 并行开发一律用 `git worktree`：主目录跑 `master`，`kettle-worktree` 跑 `kettle`，`kettle-my-worktree` 跑 `kettle-my`。禁止在主工作区切分支。

2.6 标签：里程碑保留；`pre-merge/*` 用后即删（本地、双远端）；不打新归档标签。

2.7 gitee `origin` 与内网 `mygit`（`192.168.1.25:3000`）必须同步推送，禁止单边提交。

## 3. 命名与职责边界

3.1 `master` = 数据世界 `sjsj`：源码与产物统一 `sjsj` 语义，禁止 kettle、`sjds.jar`、`/sjds-*`、数据大师字样进入 master 源码或配置。

3.2 `kettle` 与 `kettle-my` 部署产物为 `sjds.jar`，与 ys 环境现状一致；这是 kettle 线命名，不属于 master 遗留。

3.3 所有分支都包含 cloud 代码；master 永远包含完整技术框架。`cloud` 是配置开关，不是分支特权；分支差异只体现在默认开或关。

3.4 产物名由构建统一产出，禁止上线时手工复制 jar 改名。

## 4. 开发与构建

4.1 依赖统一在根 `pom.xml`；禁止 fastjson 1.x，统一 fastjson2。Kettle/Pentaho jar 来自本地 Maven 仓库，第三方公共依赖走 aliyun。

4.2 环境：JDK `D:/devtool/jdk27_win64`；Maven `D:/devtool/apache-maven-3.8.6`（25pc 为 `F:/devtool/apache-maven-3.8.6`），本地仓库 `D:/repository`（25pc 为 `F:/repository`）；独立仓库 `D:/workspace`（25pc 为 `F:/workspace`）。笔记本只换盘符 `F:` → `D:`，其余与 25pc 完全一致。

4.3 构建命令：`mvn -o -ntp -DskipTests -pl services/sjsj -am install`。前端 Vite 构建前先 `mv dist dist_prev_时间戳`，产物归集 `web/sjsj-vue3-ts/dist` → `dist/web/dist`。

4.4 换行符由仓库 `.gitattributes` 统一为 LF，脚本按仓库状态使用；不做 CRLF/LF 手工转换。

4.5 前端禁止在 `computed` 中返回 vnode；动态内容用渲染函数；`setup` 中无 `this`。

4.6 WebSocket 订阅按连接保存：token 变化必须销毁重建连接并重放订阅（`web/sjsj-vue3-ts/src/store/modules/socket.ts`）。

4.7 Kettle 日志监听器注册必须在 `KettleEnvironment.init()`（`Kettle.use()`）之后，否则 NPE（`KettleManager.ensureLogListener()`）。

## 5. 部署

5.1 部署必须且只能使用两个脚本：本地 `docs/deploy/deploy.ps1`、服务器 `docs/deploy/deploy.sh`。所有生命周期动作由脚本参数完成；禁止手工 scp/docker 命令作为最终部署手段。

5.2 排查可手工；定位后必须把修复回写脚本。不新增脚本；新功能以参数形式加入并写清注释，保证脚本可管理完整生命周期。

5.3 参数设计以使用方便为准，基础功能不得强制加参数名；`deploy.ps1` 的 `-Target` 等反直觉参数必须重构为默认值简单可用。

5.4 本地代码仓库默认开源开箱即用：一条命令可在一台只有基础环境的服务器完整部署整个项目。25 自有服务器有特殊要求时通过参数或 docker 变量控制（如默认启用 nginx，25 关闭容器 nginx 复用宿主），不得把特殊逻辑写进默认配置。

5.5 备份统一放 `/data/backup/sjsj/`，按版本归类；每次部署递增版本号，脚本内完成备份、部署、校验；部署完成只保留上一次成功版本，更早版本由脚本删除。禁止散落备份。

5.6 MySQL 容器首次启动自动按序执行 `docs/deploy/mysql/db/01_schema_base.sql` → `02_iot_tables.sql` → `03_sys_config.sql`；新增初始化 SQL 按序编号追加，不另起手工执行目录。

5.7 `docs/deploy/docker-compose.yml` 是唯一 compose；profiles 是启动标签不是多套环境。容器 nginx 默认由 profile 启用，25 用变量关闭并复用宿主 nginx。

5.8 新环境必须能用本地构建产物 + 初始化 SQL 一键部署；禁止从线上拷贝前端静态文件或配置作为构建替代。

## 6. 测试

6.1 测试必须程序化：代码写在 `services/sjsj/src/test/java/` 下，由 `deploy.sh` 每次部署后自动执行，不依赖 AI 或人工点击。

6.2 测试地址与账号通过环境变量/系统属性注入，禁止写死正式环境密码；必要时使用临时账号并在结束后清理。

6.3 最小用例集（随功能迭代补充）：登录（含验证码处理）、菜单树加载、切系统往返、作业列表、作业图、转换管理、WebSocket 订阅、Kettle 任务链、权限边界、网关/配置中心健康检查、后端日志无新增异常。

6.4 前端 UI 用元素级探针（DOM 检查 + 多轮往返切换），不能只看截图；弹层验证遮挡与 z-index。

6.5 QA 只保留 before/after 正式证据，`qa_verify_*` 过程截图与快照删除，测试垃圾不入库。

## 7. 线上环境（两个，按设计）

| 项 | ys 演示 | my 正式 |
|---|---|---|
| 访问 | `https://trimdata.cn:2001/sjds/` | `https://trimdata.cn:2000/`（根路径） |
| 链路 | 宿主 nginx 2001 → 容器 nginx 8091 → app 8090 | 宿主 nginx 2000 → 容器 nginx 8191 → app 8190 |
| 数据库 | 容器 `benma666-mysql`（3316），`lower_case_table_names=1` | 按设计使用宿主 MySQL 3306，`lower_case_table_names=0`，须解决大写 `SYS_*` 表名引用 |
| Profile | `mysql` | `mysql,cloud` |
| 作业 | `JobManager` 等系统作业，见 `docs/检查清单.md` | 同 ys，作业与权限按正式库配置 |
| 组件 | sjsj + mysql；redis/nginx 复用宿主，容器不启 | 完整 cloud：sjsj + gateway/admin + nacos + sentinel + seata + skywalking + es/kibana + kafka + prometheus/grafana；nginx、redis 复用宿主，不列入容器组件 |
| 账号 | `sys/sys_123` 公开演示 | 非公开，密码不得写入文档或测试代码 |
| 备份 | `/data/backup/sjsj/`，按版本归类 | 同左 |

7.1 两环境以外旧部署（含 8096 `/data/cloud`）已取消，不得作为参考源。

7.2 作业实时日志走 WebSocket（`wsmddzc` 注册），排查不能只看 nginx 访问日志。

7.3 Nacos `sjsj-gateway-gw-flow`：resourceMode 0=路由 1=API；`/sjsj-ht/default` 限流建议 ≥200 QPS。

7.4 SkyWalking 9.7.0 的 `spring-webflux-6.x-webclient` 插件与 Spring 5.3 网关不兼容，已移入 `optional-plugins/`，勿移回。

## 8. 任务治理

8.1 `docs/任务清单.md` 是唯一任务入口；所有新需求、缺陷、用户指出的问题、部署报错、回归失败，必须立即写入任务清单，禁止只在对话中口头认领。

8.2 任务状态流转为“待办 → 进行中 → 待审核 → 已完成任务”。完成后先标“待审核”，用户审核通过后移入“已完成任务”章节；上方始终只展示未完成工作。

8.3 任务必须写清：任务内容、状态、优先级、依赖、验收标准、备注/根因。禁止无验收标准的任务。

8.4 每次开工先读任务清单，按优先级和依赖执行；完成后立即更新状态、证据与变更记录。

8.5 同一问题重复出现时，必须写入任务清单并追根因、固化到仓库资产（源码、配置、SQL、脚本、测试），禁止只在某个环境手工修补。

8.6 部署、测试、修复过程中发现的新问题，自动纳入任务清单，不得边做边遗漏。

## 9. 文档治理

9.1 不建 `archive/`/`legacy/`/`.bak` 归档目录；过期文档/脚本直接删，git 历史是唯一归档；最新版本不出现“旧版/归档”字样。

9.2 文件名不含日期，格式 `<类型>-<主题>.md`；SQL 用 `序号_主题.sql`，序号只增不复用。

9.3 SQL 按库/用途独立存放：同库同用途能顺序执行的合并（段注释标明来源），不同数据库不合并，测试数据隔离。

9.4 文档过时即更新；新增顶层文档登记到 `docs/README.md`。

## 10. 已知噪音（非缺陷，勿误判）

10.1 页面首载并发请求偶发 429（前端提示“网络请求异常”），刷新后恢复。

10.2 网关每 10s 一条 Sentinel 规则刷新日志噪音，不影响业务。
