# AGENTS.md — 开发手册

> 本文件分两部分：第一部分「通用规则」与具体项目无关，新建项目可整段复制到分界线即可使用；第二部分「项目专属规则（数据世界 sjsj）」仅适用本项目，复制时整节删除。
> 本文档是开发指南而非流水账：按法律条文式逐条陈述，言简意赅、可执行、避免重复（见 0.1、0.2）。

---

# 第一部分　通用规则（新建项目可复制）

## 0. 总则

0.1 本文档的核心职责是开发指南，不记流水账。条文按法律条文式编写：逐条、言简意赅、可执行、避免重复。

0.2 **持续优化**：每次用户反馈问题或提出要求，必须分析能否提炼为规则；无论通用还是项目专属，都要补进本文档，并同步到工单与仓库资产。

0.3 分层原则：通用部分不得出现具体环境地址、账号、路径、命令参数等项目细节，确保复制后无需修改；项目差异一律写在第二部分。

## 1. 任务治理（Gitea 工单）

1.1 工单是唯一任务入口：所有需求、缺陷、用户指出的问题、部署报错、回归失败，立即在 Gitea 项目工单登记并跟踪，禁止只在对话中口头认领。工单按代码推送到的 Git 项目归集，一仓一项目。

1.2 标题格式 `[T-编号][分类] 任务名`：编号仓库内全局递增不复用；分类写标题中（如 `程序化测试`/`部署`/`脚本规范`/`文档`/`纠错`），不建分类标签。

1.3 标签字典固定，名称带类型前缀以便同类相邻，禁止自造或省略前缀：
- 优先级：`优先级-紧急`、`优先级-重要`、`优先级-一般`、`优先级-其他`（每个工单恰选一个）。
- 状态：`状态-未开始` → `状态-进行中` → `状态-开发完成`（每个工单恰选一个，反映当前阶段）。
- `状态-人工回复`：处理过但**未开发完成**、需用户给意见或决策才能继续的工单（如卡在部署窗口、需确认是否删数据）。与三态互斥，恰选其一；只在该单确实阻塞在人工时使用，禁止当"开发完成"的替身逃避验证。
- `状态-开发完成` 即待审核，保持 open；审核通过后关闭工单，不设"完成"状态标签。

1.4 里程碑按自然月 `YYYY年M月`：当月工单挂当月里程碑；月底未完成的移到下月；月末只留已关闭工单并关闭当月里程碑、创建下月。

1.5 工单正文写清：任务内容、状态、优先级、依赖、验收标准、备注/根因，可附图；禁止无验收标准的工单。

1.6 回复规范——所有工单回复与完成评论必须同时满足：
- **账号与凭据**：一律用仓库级通用机器人账号（与人类账号分离、署名可区分），禁止用人类账号代回复。机器人 token 禁止明文写入仓库/文档/脚本/工单，统一从环境变量（如 `GITEA_BOT_TOKEN`）或权限受限的凭据文件读取（本地/runner 用环境变量注入，服务器可在用户主目录放 600 权限凭据文件）；每次处理工单前先验凭据可用，禁止图省事用人类账号 token 代发。token 遗失/轮换时由管理员经 Gitea admin API 重建、scope 取最小够用。
- **对号入座**：先核对工单编号与标题，回复只讲本单；禁止把 A 单进展发到 B 单、禁止发无关内容；发错立即删除错评并在正确工单重发。
- **逐条回答（先重读最新评论）**：回复/打标前必须**重新拉取该单全部评论**（`GET /issues/<n>/comments`，按时间正序），逐条确认用户每个问题/意见都已文字回答；禁止只用早先快照或凭记忆判断。**禁止只打标签不回复问题**——打标与回答是两件事，缺一不可。已回复的问题要在结论里逐条对号。
- **完整证据链**：逐条对照本单「验收标准」给结论；能验证的附产物链接（commit/diff/文件 URL）、日志片段、截图与真实验证结果（命令+输出），让审核人就地可查；不能验证的明确阻塞与所需条件。禁止"已完成"空话，禁止用"仓库侧就绪/代码已改"代替用户要的部署结果。
- **人工验证方式**：除机器证据外，必须给出审核人**可自己复核的完整步骤**（访问地址/入口、操作路径、触发命令、预期现象）；具体地址写入项目专属固定章节（见第二部分模板 §P4.3），通用规则不写死地址。
- **亲自走查与截图（UI/端到端类必做）**：凡涉及登录、页面跳转、菜单/功能可用性，AI 必须**自己真实走一遍人工验证流程**（用真实浏览器而非 curl/HTTP 码臆测），提供操作过程与截图证据；禁止用"HTTP 200/401 正常"替代"能否真正进去/用起来"的结论，禁止把 skip 当 pass。仓库只保留最终有效证据截图，过程截图用完即删（见 2.9）。

1.7 所有工单均需审核，不按标题是否含"审核"区分。提交审核的回复必须按 1.6 给出修改清单、完整证据链与人工验证方式，缺项不得声称完成。

1.8 状态流转与关闭：
- **每次处理工单（每次回复）都必须同时做两件事：文字回复 + 按当前最新状态重新打标签，二者缺一不可。** 打标不是回复的附属品，也不是只在"完成"时才做。
- 打标前先重拉该单最新评论与当前标签（见 1.6）：若用户刚回复、补充了意见或给了决策，原 `状态-人工回复` 已不再适用，必须按处理后的实际状态改标（`状态-进行中`/`状态-开发完成`/仍待人工则保留或重打 `状态-人工回复`）；禁止保留与最新状态不符的旧标签。
- 需要用户给意见/决策/确认才能继续时才打 `状态-人工回复`；不需要则按实际进度打三态之一。禁止把 `状态-人工回复` 当"完成"替身或长期挂起。
- 完成即打 `状态-开发完成` 并保持 open（禁止只回复不打标）；确阻塞在人工时打 `状态-人工回复`。
- 审核由用户进行：用户明确表示关闭（如"这个关闭"或审核通过）时，AI 可直接关闭该工单；未经用户明确的关闭指令，AI 不得自行关闭。

1.9 工单不零散新建：同一问题未关闭的，继续在原工单跟踪；已关闭后复现才开新单；多个同类小问题合并到一个工单，禁止一事一单刷数量。部署/测试/修复中发现的新问题按此规则归入既有单或合并建单。

1.10 开工先按里程碑/标签查工单，按优先级与依赖执行；进度、阻塞、证据全部回写工单评论。

## 2. 测试（系统化、自动化、持续完善）

2.1 三层测试体系，按成本与覆盖面分工：
- (a) 单元测试：Mockito mock 外部依赖，验证纯逻辑、参数组装、异常分支；构建/CI 阶段必跑，最快。
- (b) 集成测试：Testcontainers 起临时容器（DB 等）验证真实 SQL、映射、驱动行为；用 `@Tag("integration")` 默认排除，本地/CI 有 Docker 时开启；容器随测试销毁，不得指向正式实例。
- (c) 部署后真实环境测试：对已部署实例发起真实请求（地址/账号由环境变量或系统属性注入），校验真实响应与产物；这是每次部署自动执行的层。

2.2 **能力边界（能否测正式环境）**：Mockito 只 mock 依赖、Testcontainers 只起临时容器，两者都不能证明正式环境可用；正式环境只能由 (c) 层真实请求加脚本内容器断言（如 verify 的字体/端点检查）验证。禁止把 (a)(b) 通过当作上线通过。

2.3 检查项只维护在测试的「活检查清单」（测试类注释）中，不单设检查清单文档；每条人工检查项都要转自动断言，未转完的在工单（如 T-05）保留 open 并标注待自动化。修一个报错必须重测所有同类功能。

2.4 每次故障、用户反馈的坑都要补一条可复现的自动用例，防止回归；用例随项目持续完善。

2.5 部署脚本每次部署末尾自动对真实环境跑测试，失败即中止发布并保留现场；测试地址与账号注入，禁止写死正式环境密码；必要时用临时账号并在结束清理。

2.6 断言真实性：必须校验 HTTP 4xx/5xx、业务 `status`、弹窗文案、后端日志异常、英文错误（`doesn't exist`/`SQLSyntaxError`/`Unknown column` 等）；禁止只测"页面能打开"或只看页面文本尾部。

2.6a **浏览器逐项走查与「先复现后修复」闭环（UI 类必做）**：功能/UI 类需求必须先用真实浏览器（agent-browser）从登录开始，把验收要求的功能、所有菜单项、每个按钮、子页面依次点击操作一遍，收集报错弹窗/console/network 4xx5xx；测试发现的问题先转成能稳定复现的自动化用例（确认用例能检测出该问题），再修复、部署、重跑用例确认通过。禁止用接口 200 代替页面可用——外网 nginx 反代缺失（POST 405）、未登录深链弹「没有权限」、登录后跳 404 等均属接口测试通过但浏览器实测失败的真实案例。测试地址必须是用户可访问的外网入口（如 §P4.3），禁止用内网端口测出「全绿」假象。

2.7 禁止测环境与生产不一致的假阳性：本地 AWT 字体检测之类不得冒充部署验证；中文渲染等部署相关断言必须在容器内或针对实际生成的图片/接口产物执行。

2.8 前端 UI 用元素级探针（DOM 检查 + 多轮往返切换），不能只看截图；弹层验证遮挡与 z-index。

2.9 QA 只保留 before/after 正式证据，过程截图与快照删除，测试垃圾不入库。

2.10 数据修改前的备份统一写入**专门的备份库/备份目录**，禁止在业务主库内建 `_bak_*`/临时备份表或就地留副本，避免主库混乱。备份对象、位置、恢复方式写清并可回滚；具体备份库名/目录写入项目专属章节（见 §P4）。

## 3. 文档治理

3.1 不建 `archive/`/`legacy/`/`.bak` 归档目录；过期文档/脚本直接删，git 历史是唯一归档；最新版本不出现"旧版/归档"字样。

3.2 文件名不含日期，格式 `<类型>-<主题>.md`。SQL：初始化按 `01_`/`02_`/`03_` 顺序，增量修复统一写入 `04_patch.sql` 并按执行顺序累加，禁止按问题或日期拆文件、禁止文件名带日期。

3.3 SQL 按库/用途独立存放，同库同用途能顺序执行的合并（段注释标来源），不同库不合并，测试数据隔离；每个补丁块写清【加入日期】【作用】【根因】【幂等条件】。

3.4 文档过时即更新；新增顶层文档登记到入口 README。

3.5 开发过程目录（`.codebuddy`/`.trae`/`.vscode`/`.workbuddy`/`.claude`/`.cursor`/`.idea`/`.history`）属本地 IDE/AI 工具配置与记忆流水账，一律 gitignore、禁止入库，尤其禁止推到 `origin` 开源分支（2026-12-14 已把这四个已跟踪目录用 `git rm -r --cached` 移出版本库、磁盘保留）。清理后须用 `git ls-tree --name-only <远端>/master -- <目录>` 验证远端已移除。

## 4. 部署与部署脚本

4.1 部署必须且只能使用一对固定命名的脚本：本地 `deploy.ps1`、服务器 `deploy.sh`，置于项目约定的部署目录；所有生命周期动作由脚本参数完成，禁止手工 scp/docker 命令或另建脚本作为最终部署手段。

4.2 排查可手工，定位后必须把修复回写脚本；不新增脚本，新功能以参数形式加入并写清注释。

4.3 参数以使用方便为准，基础功能不得强制加参数名。

4.4 一条命令可在只有基础环境的服务器完整开箱部署；特殊环境要求通过参数或变量控制，不得写进默认配置。

4.5 备份统一目录、按版本归类；每次部署递增版本，脚本内完成备份—部署—校验，只保留上一次成功版本，更早由脚本删除；禁止散落备份。

4.6 新环境必须能用本地构建产物 + 初始化 SQL 一键部署，禁止从线上拷贝静态文件或配置作为构建替代。

4.7 脚本必须覆盖完整生命周期动作，命名统一：`init`（初始化）、`build`（构建）、`stage`、`clean`、`pack`、`zip`、`upload`、`copy`、`deploy`、`oneclick`、`port`（端口放行）、`base`（基础服务）、`app`（应用）、`start`、`stop`、`restart`、`status`、`logs`、`verify`、`backup`、`restore`、`rmc`（移除容器）、`del`（删数据）、`bbqh`（备份回滚）、`destroy`、`prune`。项目按此全集实现，缺失动作须说明理由；禁止各项目另起动作名。

4.8 关键验收（端点、容器、字体等）由脚本 `verify` 统一执行并输出明确 OK/FAIL，任一失败退出非零；验收结论即发布结论。

4.9 部署后自动跑测试（见 2.1、2.5），失败即中止并保留现场。

4.10 手工操作必须脚本化：任何在某环境手工执行的修复（改配置/改表/改数据/临时命令）都是过程而非结论，必须写回仓库资产（源码/配置/SQL/脚本/测试）并用脚本真实跑通；一次性、非通用的手工排查可例外，但不得作为完成交付。脚本须可重复执行（幂等），部署脚本最终以一次跑通 + 重复跑一遍验证为准。

## 5. 分支与协作

5.1 合并方向单向：主线到特性线，禁止逆向合并；通用修复必须落主线。

5.2 并行开发用 `git worktree`，禁止在主工作区切分支。

5.3 里程碑标签保留，临时标签用后即删；不为归档新建标签。

5.4 多个远端必须同步推送，禁止单边提交。

5.5 禁止新建无明确职责的分支。

---

# 第二部分　项目专属规则（模板固定编号 P1–P5）

> **编号固定规则**：项目专属章节一律用 `P1`–`P5` 固定编号，通用部分引用专属信息时只写 `§Px`，永不受项目/行数变化影响。新建项目复制第一部分后，按本模板补齐 P1–P5（标题保留、内容按项目填写）；新增专属主题在模板末尾追加 `P6…`，不改动既有编号。当前项目=数据世界 sjsj。
> 本节只写与通用规则的差异，能通用的见第一部分。

## P1. 工单地址与模块（模板：工单系统地址、仓库远端、源码链接规则、模块清单、坐标）

P1.1 工单地址 `http://192.168.1.25:3000/jingma/sjsj/issues`；工单按此项目归集，五个远端的推送职责见 P1.4。该 Gitea 仅 issue/label/milestone API 可用，web 页与 commit/文件链接打不开；工单需要给出可点击的源码/commit 链接时，用 gitee：`https://gitee.com/majinju/sjsj/commit/<commit>`、`https://gitee.com/majinju/sjsj/blob/master/<路径>`。

P1.2 模块与独立仓库：根 POM 源自 `my-parent`。独立仓库一律在 `f:/workspace/` **顶层，用完整绝对路径，禁止写成 `f:/workspace/libs/...`**——该目录根本不存在：`myutils`→`f:/workspace/myutils`、`myutils-spring-boot-starter`→`f:/workspace/myutils-spring-boot-starter`、`myutils-kettle`→`f:/workspace/myutils-kettle`、`sjsj-gateway`→`f:/workspace/sjsj-gateway`、`sjsj-admin`→`f:/workspace/sjsj-admin`、`sjsj-vue3-ts`→`f:/workspace/sjsj-vue3-ts`。仅 monorepo 内部路径才带前缀，如 `f:/workspace/sjsj/libs/myutils-kettle`、`f:/workspace/sjsj/services/sjsj`、`f:/workspace/sjsj/web/sjsj-vue3-ts`；worktree 同理带 worktree 名前缀。`KettleEasyExpand`、`pentaho-kettle` 不并入 monorepo，位于 `f:/workspace/KettleEasyExpand`、`f:/workspace/pentaho-kettle`。不存在 `libs-build`，也不存在 `f:/workspace/libs`。

P1.3 坐标：主线 `cn.trimdata` / `0.5.0-SNAPSHOT`，sb2 归档线 `cn.benma666` / `0.4.0-SNAPSHOT`，禁止混用。

P1.4 **五个远端职责固定（2026-12-14 用户拍板），严格按规划推送，禁止越界推分支**：
- `gitee-sy`（`https://gitee.com/majinju/sy-sjsj.git`）：**完全等同本地 Gitea（mygit）的远程备份**——每次本地 push 必须同时推送 mygit 与 gitee-sy（如设双 pushurl 或分别显式 push），保持两远端分支与提交一致。当前 mygit 分支集：`0.1.x`/`0.2.x`/`kettle`/`kettle-my`/`kettle-sb2`/`master`/`master-sb2`。
- `mygit`（本地 Gitea `http://192.168.1.25:3000/jingma/sjsj.git`）：工单归集仓库 + 备份，全量备份 sjsj 各分支。
- `kettle`（`https://gitee.com/majinju/kettle-manager.git`）：**只推送 `kettle` 分支，且该分支必须与本地 kettle 完全一致**；`master` 是 kettle-manager 自己的东西、与本地不是一回事，不管不动；`sb2` 分支已按规则删除。禁止推送本地其它分支到该远端。
- `kettle-github`（`https://github.com/majinju/kettle-manager.git`）：**只允许推送 `kettle` 分支**，且该分支必须与本地 kettle 完全一致（与 `kettle` 仓库同规则）；master 是 kettle-manager 自己的，不动。
- `origin`（`https://gitee.com/majinju/sjsj.git`）：框架开源，**只保留 `0.1.x`/`0.2.x`/`master`/`master-sb2` 四个分支**，其余分支禁止推送。
- 推送前先 `git status -sb` 与 `git remote -v` 核对目标远端与分支是否符合上表；`git push` 必须显式写 `<远端> <分支>`，禁止 `git push --all` / `git push --mirror` 一把梭导致越界分支被推到不该去的远端。远端越界历史分支经用户确认后即可 `git push <远端> --delete <分支>` 清理（删除前引用已备份到 `.git/remote-refs-backup-20261214/`）。

## P2. 分支与命名（模板：活跃分支单向链、命名、产物名）

P2.1 活跃线 `master` → `kettle` → `kettle-my`（通用/Kettle 增量/my 定制），单向合并；归档线 sb2 系列只存档不开发。worktree：主目录 `master`、`kettle-worktree`、`kettle-my-worktree`。

P2.2 `master` 产物 `sjsj.jar`、统一 `sjsj` 语义；`kettle`/`kettle-my` 产物 `sjds.jar`。`cloud` 是配置开关非分支特权；产物名由构建统一产出，禁止手工改名。

P2.3 **分支 upstream 一律取 mygit（备份主库，gitee-sy 与它完全镜像），实际推送遵守 P1.4 职责表**：`master`→`mygit/master`（开源另显式 `git push origin master`），`kettle`→`mygit/kettle`（`kettle`/`kettle-github` 两个 kettle-manager 仓库的 kettle 分支必须与本地 kettle 完全一致，2026-12-14 已强推同步到 `53a3e43f`；此处 upstream 仍取 mygit，推这两个仓库须显式 `git push --force kettle kettle:kettle` / `git push --force kettle-github kettle:kettle`，强推前先做 bundle 备份），`kettle-my`→`mygit/kettle-my`（my 定制线属备份；origin 只留 4 分支、kettle 系只收 kettle，均不得推 kettle-my）。**禁止把 sjsj 分支 pull/merge 自外部独立仓库**（如 `kettle`/`kettle-github` 的 kettle-manager 历史、`gitee-sy` 未同步前的旧 sy-sjsj 历史）——仅凭分支名相同就 pull/merge 会把另一仓库历史合进来，造成 ahead/behind 上千提交、树结构文件（`.gitignore`/`pom.xml`）巨型冲突、外部 `doc/`+jar+旧包名源码污染。2026-12-14 曾因 kettle-my 错误追踪并 merge sy-sjsj 旧历史使 kettle-my-worktree 卡在冲突未解决状态（260 个暂存 A、.gitignore 含 `>>>>>>> 55ee19b1` 标记），清理方式：`git reset HEAD -- .` + `git checkout -- .gitignore pom.xml` + `git clean -fd`（确认是外部污染后）+ 重设正确 upstream。处理合并前先 `git status -sb` 核对 upstream 与 ahead/behind（正常应 0/0 或小幅领先），异常先查远端归属，禁止盲目 `git add -A` 收尾。

## P3. 开发与构建（模板：JDK/Maven/仓库、依赖、前端、框架特项）

P3.1 JDK `D:/devtool/jdk27_win64`、Maven `D:/devtool/apache-maven-3.8.6`、本地仓库 `D:/repository`（25pc 换 `F:`）；构建 `mvn -o -ntp -DskipTests -pl services/sjsj -am install`。

P3.2 依赖统一根 POM；禁 fastjson 1.x 统一 fastjson2；Kettle/Pentaho jar 走本地仓库。换行符由 `.gitattributes` 统一 LF。

P3.3 前端：Vite 构建前先 `mv dist dist_prev_时间戳`，产物归集到 `dist/web/dist`；禁止 `computed` 返回 vnode；WebSocket 订阅按连接保存，token 变化重建并重放（`socket.ts`）。

P3.4 Kettle：日志监听器注册必须在 `KettleEnvironment.init()`（`Kettle.use()`）之后；作业图/转换图用镜像内置 Noto Sans SC（配置 `benma666.km.image-font-name`），物料携带字体目录，禁止依赖宿主放字体。

## P4. 部署与环境（模板：脚本/compose/SQL初始化、环境地址与验证入口、组件特项）

P4.1 唯二脚本 `docs/deploy/deploy.ps1`（本地）、`docs/deploy/deploy.sh`（服务器）；备份 `/data/backup/sjsj/<版本>/`；唯一 compose `docs/deploy/docker-compose.yml`（profiles 是启动标签）。

P4.2 MySQL 首次启动按序 `01_schema_base.sql` → `02_iot_tables.sql` → `03_sys_config.sql` → `04_patch.sql`。

P4.3 两环境（对外地址，已实测 200；工单回复给审核人的人工验证入口只用这些，见 1.6）：ys 演示 `https://trimdata.cn:2001/sjds/`（前端入口；后端 API 上下文 `/sjds-ht`，`sys/sys_123` 公开，profile `mysql`，sjsj+mysql）；my 正式 `https://trimdata.cn:2000/`（前端入口；后端 API 上下文 `/sjds-ht`，profile `mysql,cloud`，完整 cloud 组件，密码非公开）。**注意上下文是 `/sjds-ht` 不是 `/sjsj-ht`**：后者只在服务器内网 `819x` 端口可访问、对外返回 401 且审核人无法定位，禁止写入工单。两环境以外旧部署（含 8096 `/data/cloud`）已取消，不得参考。

P4.4 作业实时日志走 WebSocket（`wsmddzc` 注册）；Nacos `gw-flow` 限流 ≥200 QPS；SkyWalking 9.7.0 的 `spring-webflux-6.x-webclient` 插件不兼容，勿移回。

P4.5 数据库配置/数据修改前的行级备份统一入专门备份库 `sjsj2_backup`（3306 实例），禁止在业务主库 `sjsj2_zs` 内建 `_bak_*` 临时表。环境数据源：ys→`192.168.1.25:3316`、my→宿主 `192.168.1.25:3306`（两环境非同一库，勿混用判断）。**Kettle 资源库数据源 `kettle_default` 的账号/密码必须与主数据源完全一致**（`application-private.yaml` 用 `${MYSQL_USER}/${MYSQL_PASSWORD}` 变量，禁止写死不同密码）——否则 `KettleManager.init()` 连接资源库 Access denied，回退 JNDI 报 `Unable to find datasource by JNDI name: kettle_default`、作业不自动启动。Kettle 资源库表（kettle_default 库）表名大小写须与 `lower_case_table_names` 匹配：my 宿主 3306=0（区分大小写，Kettle 代码查小写 `r_user`，表名保持小写），ys 3316=1（不敏感）。

## P5. 已知噪音（非缺陷，模板：明确用户拍板不清理的项）

P5.1 页面首载偶发 429 刷新恢复；网关每 10s Sentinel 规则刷新日志；合计显示 0.00、树无配置不展开、fytjxs=2 首次"统计中"、kettle job 29 报 `user` 表缺失（用户拍板不清理）。
