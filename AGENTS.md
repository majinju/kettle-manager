# AGENTS.md — 数据大师（sjsj）开发指引

## 项目构成（Monorepo：单仓 `f:/workspace/sjsj`）

| 路径 | 说明 |
|---|---|
| `pom.xml` | 根 POM = 原 `my-parent`，统一依赖版本 + Maven reactor 聚合 |
| `libs/myutils`、`libs/myutils-spring-boot-starter` | 基础工具库与 starter |
| `libs/myutils-kettle` | Kettle 集成（KettleManager、日志监听等） |
| `services/sjsj` | 后端主应用，基于 Kettle 的数据流转/调度平台 |
| `services/sjsj-gateway` / `services/sjsj-admin` | 网关（Spring Cloud Gateway + Sentinel）/ 监控中心 |
| `web/sjsj-vue3-ts` | 前端：Vue 3 + TS + JSX + Element Plus + Vite + Pinia |
| `docs/` | 设计文档、SQL、Docker/部署配置 |
| `KettleEasyExpand` / `pentaho-kettle` | 独立仓库：Kettle 插件扩展 / Kettle 8.3 源码，不并入主仓 |

## 开发规范

- 依赖统一在根 `pom.xml`（原 `my-parent`）管理；禁止引入 fastjson 1.x，统一用 fastjson2。
- **Kettle 依赖不可从官方仓库拉取**：`https://repo.orl.eng.hitachivantara.com/artifactory/pnt-mvn/` 官方已关闭，不可再用作依赖来源。Pentaho/Kettle 系 jar 来自旧开发环境 `majinju@192.168.1.24:F:/repository` 的历史 Maven 本地缓存（真实 POM + jar，不可更新）。**2026-12-09 已把该缓存的 pentaho 系（pentaho/pentaho-kettle/pentaho-library/org/pentaho，4852 个 jar/pom）完整迁移到本地 Maven 仓库**，替换了此前的 9 个替身 POM 与服务器 jar 兜底（原清单 `docs/qa/libs-build-local-mods-inventory.md` 已于 2026-12-11 docs 整理时删除，历史可 git 回溯）。**存在两套开发环境，文档按笔记本环境描述、属实非过时，只需补充 25pc 差异，勿互相覆盖**：① 笔记本电脑：Maven 3.9.9 `D:/devtool/apache-maven-3.9.9`、本地仓库 `D:/repository`、独立仓库 clone 在 `D:/workspace/libs-build`；② 25pc（本机）：Maven 3.8.6 `D:/devtool/apache-maven-3.8.6`、`~/.m2/settings.xml` 的 `<localRepository>` 指向 `F:/repository`、独立仓库原目录在 `F:/workspace`（不要重新 clone）。sb2 版 Kettle 定制 jar（kettle-core/engine/ui-swt，cn.benma666 坐标）在 `F:/repository/cn/benma666/` 下。第三方公共依赖走 aliyun 镜像；kettle 分支现已可纯离线复构建。
- 前端 **禁止在 `computed` 中返回 vnode**（二次 patch 会导致弹层/顶栏错乱），动态内容一律用渲染函数；setup 中无 `this`。
- WebSocket 订阅按"连接"保存：token 变化必须销毁重建连接并重放订阅（见 `web/sjsj-vue3-ts/src/store/modules/socket.ts`）。
- Kettle 日志监听器注册必须在 `KettleEnvironment.init()`（`Kettle.use()`）**之后**，否则 NPE（见 `KettleManager.ensureLogListener()`）。
- Git 双远端：gitee origin + 内网 mygit（192.168.1.25:3000），改动完成后两边都要推送。
- **开源分支开箱即用原则**：开源分支（master / kettle 及其依赖的独立仓库 sb2 分支）要尽量开箱即用、自成体系、不依赖外部环境或服务，让用户最少操作就能把系统跑起来看到效果。具体：部署物料（含数据库初始化 SQL、各 Dockerfile 所需的构建上下文）必须入库；`docker compose --profile bundled up -d` 能在全新服务器一键起全套；部署脚本必须幂等（可重复执行、不删业务数据、不重建未变化容器）。ys/my 复用宝塔 nginx 时，容器 nginx 服务保留但用 compose profile 关闭、不生效，并把宿主 nginx 反代配置写进 compose 注释，便于后续合并或开源用户全自包含部署时直接启用。
- **独立仓库与 monorepo 双版本同步**：sb2 阶段依赖库（myutils / myutils-spring-boot-starter / myutils-kettle 等）是 Gitea 独立仓库（见 `docs/design/HANDOVER.md` §4），与 monorepo 的 `libs/*` 是不同版本（包名可能不同：独立 sb2=`cn.benma666`，master/monorepo=`cn.trimdata`）。修公共库缺陷时**两边都要改**：独立仓库对应分支（sb2/master）先改并验证提交（它们才是当时打包用的版本），monorepo 同步改供后续 master 阶段复用；不可只改一边。
- **当前处于 sb2 阶段：全链路统一 `cn.benma666` 包名（0.4.0-SNAPSHOT）**。sb2 阶段所有依赖、数据库配置、作业插件必须用 sb2 分支的 `cn.benma666` 整套产物；**sb2 环境里出现任何 `cn.trimdata` 引用都是版本引用错误，必须改回 `cn.benma666`，不得回退或混用 master/cn.trimdata 产物**。master（cn.trimdata）是后续阶段，届时再整体切包名。典型坑（2026-12-11 已修）：
  - 数据库 `sys_sjgl_sjdx.ljq` 列存旧包名 `cn.trimdata.sjsj.ljq.qxgl.QxxxLjq` → sb2 jar 里 `Class.forName` 找不到 → 拦截器降级到通用 getdata，菜单返回扁平 `{list}` 而非树形 → 前端 `data[0].children` 解析失败 → 登录后静默跳回登录页。sb2 部署必须全库把 `cn.trimdata.` 替换为 `cn.benma666.`。
  - Kettle 定制 jar（`kettle-core/engine/ui-swt-8.3.0.0-0.3.0-SNAPSHOT.jar`）须用 `F:/repository/cn/benma666/...` 的 sb2 版本；旧包内部硬编码 `cn.trimdata.sjzt.Db`，会导致作业图 jcxx 报 `NoClassDefFoundError`。切换 sb2 时 kube 引擎核心 jar（`kettle-engine` 含 `org.pentaho.di.job.Job`）必须随 `lib/*` 一起部署，不能只部署 `myutils-kettle` 扩展 jar。
  - 作业插件/扩展项目（KettleEasyExpand 等）也须用 sb2 分支产物，否则抛出 `cn.trimdata.exception.MyException: 类不存在 cn.benma666.kettle.job.JobManager`。
- **ys 演示环境（3316/kettle_default 等库）账户公开（`sys/sys_123`），任何人可登录并篡改配置**：曾发生互联网人员批量把 `sys_sjgl_sjdx` 的 `yxx` 改为 0、字段 `jtdx`、字典类别等配置删改，导致功能异常。排查"配置莫名失效/类不存在"时，先用 `gxsj` 找异常时间后的改动，对照 3416/my 旧库恢复正确配置；不要轻易归因于"既有残留"。
- **分支与合并方向铁律（2026-12-11 用户拍板，写入 HANDOVER.md）**：
  - **master 是主线/基线**，不是"后续才切"的分支。各仓库的通用逻辑都在 master。
  - **合并方向分两类，勿混淆**：
    - **master → 特性分支**：如 `master → kettle`（主线合并到 kettle 专项分支）。master 的修改可以合并进 kettle，kettle 是活跃特性分支。
    - **sb2 → master（单向回灌）**：sb2 是**历史阶段存档分支**（第一轮 sb2 阶段的产物），不是普通特性分支。master 技术栈已变（Boot4/cn.trimdata），**不会也不该 master→sb2**；但 sb2 阶段做的修复若对新版 master 仍有效（如 `JsonUtil.clone`），则在 master 阶段统一合并回 master。sb2 稳定后的成果回灌 master 即复用第一轮成果。
  - **通用缺陷修复**（如 `JsonUtil.clone`）：在 sb2 阶段改好验证，master 阶段第一步统一合并到 master；不要造成 mygit/master 与 origin/master 分叉。
  - **master 阶段的业务特性**（如 12-10 的 wlwgl 实体重构 `4a528dcd`）留在 master，属第二轮 master 阶段功能，sb2 阶段不处理、到 master 阶段再验证；不算违规、不回退。
  - **两阶段流程**（见 HANDOVER.md §2，设计不变）：当前进行的是**第一轮 sb2 阶段**（sb2 测好、稳定）。sb2 稳定后成果回灌 master（复用有效修改），进入第二轮 master 阶段；届时 sb2 作为历史阶段存档分支不再演进。**master 阶段第一步**：把 sb2 期间对 master 仍有效的修改统一合并过来（如 `JsonUtil.clone`，务必合入避免重复踩坑），只合有效的。
  - **`kettle` 为专项业务分支**，通用代码严禁只提交在 kettle 分支。
  - 两分支并行工作时用 `git worktree` 组织（如 `sjsj` 主目录跑 master、`F:/workspace/kettle-worktree` 跑 kettle 分支），避免切分支污染工作区。
  - **Git 标签**：只保留真正有效规划的里程碑标签；`pre-merge/*` 等临时保险标签暂时有用可留，**用处结束后即删除**，不建归档标签。
- **docs/ 治理铁律**（详见 `docs/design/docs-governance.md`，随开发持续维护）：
  - 不建任何归档目录（`archive/`、`legacy/`、`.bak`）——过期文档/被覆盖脚本**直接删除**，git 历史是唯一归档；最新版本里不出现"旧版/归档"字样；临时保险标签用完即删。
  - 文件名不含日期（git 记历史），格式 `<类型>-<主题>.md`；SQL 用 `序号_主题.sql`。
  - SQL **按库/按用途独立存放，不硬凑数量**：同库同用途、能顺序执行的合并为一个总脚本（段注释标明来源）；**不同数据库的初始化/升级 SQL 必须各归其位**（MySQL 与 Oracle 完全独立，不可合并）。清单见 `docs/design/docs-governance.md` §1.2。
  - QA 只留 before/after 正式证据，`qa_verify_*` 过程截图一律删除；`qa/tmp/` 测试垃圾不入库。
  - 文档随开发进度持续完善，**过时即更新**，确保保持最新状态（如登录修复验证后即更新 HANDOVER 状态）。

## 构建

- 后端：根目录 `mvn.cmd` 或 `mvnw.cmd` 构建（Windows 用 `.cmd`，Bash 下直接调 `/d/devtool/apache-maven-3.9.9/bin/mvn.cmd`；`mvnw` 无扩展名脚本在 Git Bash 下不可用）。工具链：JDK21 `D:/devtool/jdk21_win64` + Maven 3.9.9 `D:/devtool/apache-maven-3.9.9`。
  - **kettle 分支**（0.4.0-SNAPSHOT，Boot2 单模块）：`mvn -o -ntp -DskipTests clean package` 可纯离线构建（依赖已完整落地）；联网时第三方库走 aliyun 补齐。
  - **master 分支**（0.5.0-SNAPSHOT，Boot4 六模块）：Boot 4.0.10 / Spring Cloud 2025.1.4 等依赖尚未下载，离线构建会失败，需先联网拉齐。
  - Maven 3.9.9 已移除 `-llr`/`--legacy-local-repository`（传入即报错），旧文档中的 `-o -llr -Dmaven.repo.local=...` 写法已作废。
  - **本地仓库（两套环境）**：笔记本 `D:/repository`；25pc `F:/repository`（其 `~/.m2/settings.xml` 的 `<localRepository>` 指向 F:/repository）。两者都是有效环境，非过时；Kettle/Pentaho 依赖与 sb2 版 kettle 定制 jar（cn.benma666）在各自仓库对应路径下。kettle 分支可纯离线构建。
- 前端：Vite 构建；dist 有 safe-delete guard，**先 `mv dist dist_prev_时间戳` 再 build**。
- 产物归集：前端 `web/sjsj-vue3-ts/dist` → `dist/web/dist`。

## 测试要求

- **必须部署线上测试环境（192.168.1.25）并用浏览器真机完整测试**，本地编译/构建通过不代表验证完成；每次工作涉及的改动功能必须逐一在真实浏览器中回归验证。
- 后端改动需本地编译通过；涉及 Kettle 的改动需在 `KettleEnvironment.init()` 后验证监听/任务链路。
- 前端 UI 改动必须用 Playwright 做元素级探针验证（DOM 检查 + 多轮往返切换），不能只看单张截图；弹层要验证不被其他元素遮挡、z-index 正常。
- 涉及登录身份/权限的改动，需测试：临时用户 → 登录 → 切系统 → 往返切换全流程。
- 涉及服务端/网关配置改动的，部署后要观察应用与网关日志（如 `docker logs` / cloudctl logs）确认无新报错。

## 线上部署 / 测试环境

- 服务器：`192.168.1.25`（SSH root）。**2026-12-09 已清空旧的 `/data/cloud` 分散式 cloud 部署**（备份：`/data/backup/cloud-20261209-204927.tar.gz`，7.4G）。2026-12-11 已把仓库模板 `docs/deploy/docker/docker-compose.yml` 合并为单 compose + profiles 统一管理全部服务（mysql/redis/nginx/sjsj + nacos/sentinel/seata/skywalking/kafka/prometheus/grafana，共15个）；服务器侧 ys 已用该单 compose 运行。`cloudctl.ps1`/`cloudctl.sh` 的旧远端分散部署路径已失效，勿直接执行 deploy。
- 统一入口脚本（历史方案，待统一 compose 后重写）：`sjsj/docs/deploy/cloudctl.ps1`（本地）→ `cloudctl.sh`（远端）。
  常用：`stage` 归集 / `pack` 打包 / `deploy -Server 192.168.1.25` 部署 / `status` / `logs` / `restart -Target app,web`。
  ⚠️ `cloudctl.sh` 必须 LF 换行（CRLF 远端报错），修改后用 `perl -pi -e 's/\r\n/\n/'` 或 git autocrlf 检查。
- 配置中心：Nacos（`sjsj-gateway-gw-flow` 为网关流控规则，gw-api-group resourceMode 0=路由 1=API）。限流阈值：`/sjsj-ht/default` 建议 ≥200 QPS，过低会 429。
- SkyWalking agent（`/data/cloud/app/skywalking-agent`，gateway 与 app 共享挂载）：9.7.0 的 `spring-webflux-6.x-webclient` 插件与 Spring 5.3 网关不兼容（NoSuchMethodError），已移入 `optional-plugins/`，勿移回。
- 测试账号：`sys/sys_123`；临时用户（登录前）为 lsyh。
- 演示环境：https://trimdata.cn:2001/sjds/ （sys/sys_123）。
- 链路提示：作业实时日志走 WebSocket（`wsmddzc` 注册）而非 HTTP，排查时别只看 nginx 访问日志。

## 已知既有问题（非本次引入，勿误判）

- 页面首载并发请求偶发 429（前端弹"网络请求异常"），刷新后恢复。
- 网关每 10s 一条 Sentinel 规则刷新相关日志噪音，不影响业务。
