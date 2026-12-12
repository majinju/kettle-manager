# AGENTS.md — 数据大师（sjsj）开发指引

> 本文件是**长期规则手册**，只写约束与可执行指引。进度、根因、具体 commit/日期见 `docs/系统架构文档.md`；部署后逐项检查见 `docs/检查清单.md`；文档入口见 `docs/README.md`。

## 项目构成（Monorepo：单仓 `f:/workspace/sjsj`）

| 路径 | 说明 |
|---|---|
| `pom.xml` | 根 POM = 原 my-parent，统一依赖版本 + Maven reactor 聚合 |
| `libs/myutils`、`libs/myutils-spring-boot-starter` | 基础工具库与 starter |
| `libs/myutils-kettle` | Kettle 集成（KettleManager、日志监听等） |
| `services/sjsj` | 后端主应用，基于 Kettle 的数据流转/调度平台 |
| `services/sjsj-gateway` / `services/sjsj-admin` | 网关（Spring Cloud Gateway + Sentinel）/ 监控中心 |
| `web/sjsj-vue3-ts` | 前端：Vue 3 + TS + JSX + Element Plus + Vite + Pinia |
| `docs/` | 设计文档、SQL、Docker/部署配置 |
| `KettleEasyExpand` / `pentaho-kettle` | 独立仓库：Kettle 插件扩展 / Kettle 8.3 源码，不并入主仓 |

## 开发规则

- 依赖统一在根 `pom.xml`；禁止 fastjson 1.x，统一 fastjson2。
- **Kettle 依赖不可从官方仓库拉取**（已关闭）；Pentaho/Kettle 系 jar 来自历史 Maven 本地缓存（真实 POM+jar，不可更新），已完整迁移到本地仓库，kettle 分支可纯离线构建，第三方公共依赖走 aliyun。两套开发环境均有效、勿互相覆盖：笔记本 Maven 3.9.9 + `D:/repository`、独立仓库 `D:/workspace/libs-build`；25pc Maven 3.8.6 + `F:/repository`（settings.xml 指向）、独立仓库 `F:/workspace`（勿重新 clone）。Maven 3.9.9 不支持 `-llr`。
- 前端**禁止在 `computed` 中返回 vnode**（二次 patch 致弹层/顶栏错乱），动态内容用渲染函数；setup 中无 `this`。
- WebSocket 订阅按"连接"保存：token 变化必须销毁重建连接并重放订阅（`web/sjsj-vue3-ts/src/store/modules/socket.ts`）。
- Kettle 日志监听器注册必须在 `KettleEnvironment.init()`（`Kettle.use()`）**之后**，否则 NPE（`KettleManager.ensureLogListener()`）。
- Git 双远端：gitee origin + 内网 mygit（`192.168.1.25:3000`），改动两边都要推。
- **开源分支开箱即用原则**：master / kettle 及依赖库 sb2 分支自成体系、不依赖外部环境；部署物料（含初始化 SQL、Dockerfile 构建上下文）必须入库；`docker compose --profile bundled up -d` 能在全新服务器一键起全套；部署脚本幂等（可重复、不删业务数据、不重建未变化容器）。ys/my 复用宝塔 nginx 时，容器 nginx 由 profile 关闭，宿主反代配置写进 compose 注释。
- **独立仓库与 monorepo 双版本同步**：sb2 依赖库（myutils 系）在 Gitea 独立仓库、monorepo `libs/*` 是另一版本（包名独立 sb2=`cn.benma666`、master/monorepo=`cn.trimdata`）。修公共缺陷两边都改：独立仓库分支先改并验证提交，monorepo 同步改。
- **包名随阶段统一，禁止混用**：sb2 阶段全链路 `cn.benma666`（0.4.0-SNAPSHOT），出现 `cn.trimdata` 即版本引用错误（`Class.forName` 失败→菜单扁平→登录静默跳回；作业图 `NoClassDefFoundError`）；kettle 定制 jar 须用 sb2 版且 `kettle-engine` 随 `lib/*` 部署；作业插件也须 sb2 产物。master 阶段（Boot4/cn.trimdata）届时整体切包名。
- **ys 演示环境账户公开**（`sys/sys_123`），配置可能被篡改：排查"配置失效/类不存在"先用 `gxsj` 查异常时间后的改动，对照旧库恢复，勿归因"既有残留"。

## 分支与合并（铁律）

- **master 是主线/基线**，通用逻辑都在 master；`kettle`、`kettle-my` 是活跃特性分支。
- 合并方向分两类勿混：`master → kettle`（主线→特性）；`sb2 → master`（sb2 是历史阶段存档，有效修复单向回灌，**绝不 master→sb2**）。
- 通用缺陷修复（如 `JsonUtil.clone`）sb2 改好验证后，master 阶段统一合并回 master，勿造成 mygit/master 与 origin/master 分叉。master 阶段业务特性（wlwgl 实体重构等）留 master，sb2 阶段不处理。
- `kettle` 为专项分支，通用代码严禁只提交在 kettle 分支。
- 并行分支用 `git worktree`（如 `sjsj` 主目录跑 master、`kettle-worktree` 跑 kettle），避免切分支污染。
- 标签：有效里程碑保留，`pre-merge/*` 临时保险标签用处结束后删除，不打新归档标签。
- **两阶段流程与当前进度见 `docs/系统架构文档.md` §2/§3**。

## docs 治理规则

- 不建归档目录（`archive/`/`legacy/`/`.bak`）——过期文档/脚本直接删，git 历史是唯一归档；最新版本不出现"旧版/归档"字样。
- 文件名不含日期（历史由 git 记录），格式 `<类型>-<主题>.md`；SQL 用 `序号_主题.sql`，序号只增不复用。
- SQL **按库/用途独立存放、不硬凑数量**：同库同用途能顺序执行的合并（段注释标明来源）；不同数据库（MySQL/Oracle）不合并；测试数据隔离。
- QA 只留 before/after 正式证据，`qa_verify_*` 过程截图删除；测试垃圾不入库。
- 文档过时即更新；新增顶层文档登记到 `docs/README.md`。

## 构建

- 后端：根目录 `mvn.cmd`；JDK21 `D:/devtool/jdk21_win64` + Maven（笔记本 3.9.9 / 25pc 3.8.6）。
  - kettle 分支（0.4.0-SNAPSHOT，Boot2 单模块）：`mvn -o -ntp -DskipTests clean package` 纯离线可构建。
  - master 分支（0.5.0-SNAPSHOT，Boot4 六模块）：Boot4/SpringCloud 依赖需先联网拉齐，离线会失败。
- 前端：Vite 构建；dist 有 safe-delete guard，**先 `mv dist dist_prev_时间戳` 再 build**。
- 产物归集：`web/sjsj-vue3-ts/dist` → `dist/web/dist`。

## 测试要求

- **必须部署线上测试环境（192.168.1.25）并用浏览器真机完整测试**，本地构建通过不等于验证完成；每次改动功能逐一真机回归。
- 后端改动需本地编译通过；涉及 Kettle 需在 `KettleEnvironment.init()` 后验证监听/任务链路。
- 前端 UI 改动用 Playwright 元素级探针验证（DOM 检查+多轮往返切换），不能只看截图；弹层验证不被遮挡、z-index 正常。
- 涉及登录/权限：测试临时用户 → 登录 → 切系统 → 往返切换全流程。
- 服务端/网关配置改动：部署后观察应用与网关日志（`docker logs` / `deploy.sh logs`）确认无新报错。

## 部署 / 测试环境

- 服务器 `192.168.1.25`（SSH root）；对外 `https://trimdata.cn:2001/sjds/`，账号 `sys/sys_123`。单 compose + profiles 统一管理（`docs/deploy/docker-compose.yml`），ys 已按此运行；旧 `/data/cloud` 分散部署已取消。
- **仅两个部署脚本**：本地（Windows）`docs/deploy/deploy.ps1`（`stage|build|pack|upload|deploy|status|logs|bbqh|zip`）；服务器 `docs/deploy/deploy.sh`（`oneclick [ys|cloud|bundled]` + `status/logs/verify/backup/restore/init/start/stop/restart/destroy/prune`）。`deploy.sh` 必须 LF 换行（CRLF 远端报错），.ps1 上传前转 LF。
- MySQL 容器首次启动**自动按序执行** `docs/deploy/mysql/db/01_schema_base.sql`（基础表）→ `02_iot_tables.sql`（zhxf 物联网表）→ `03_sys_config.sql`（系统配置），无需人工导入；新增初始化 SQL 按序编号追加，不要另起手工执行目录。
- 配置中心 Nacos：`sjsj-gateway-gw-flow` 为网关流控规则（resourceMode 0=路由 1=API），`/sjsj-ht/default` 限流建议 ≥200 QPS，过低会 429。
- SkyWalking agent（`/data/cloud/app/skywalking-agent`，gateway/app 共享挂载）：9.7.0 的 `spring-webflux-6.x-webclient` 插件与 Spring 5.3 网关不兼容，已移入 `optional-plugins/`，勿移回。
- 作业实时日志走 WebSocket（`wsmddzc` 注册）而非 HTTP，排查别只看 nginx 访问日志。

## 已知既有问题（非本次引入，勿误判）

- 页面首载并发请求偶发 429（前端弹"网络请求异常"），刷新后恢复。
- 网关每 10s 一条 Sentinel 规则刷新日志噪音，不影响业务。
