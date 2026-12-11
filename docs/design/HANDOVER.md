# 数据大师（sjsj）项目交接文档

> 生成日期：2026-12-09　维护者：Bob（架构师）
> 目标读者：后续接手本项目的 AI 助手 / 工程师
> 状态基准：截至本文档落盘时的真实进度（本地 git/服务器状态为准，本文仅描述不驱动）
> **2026-12-09 11:22 更新：用户已叫停全部开发任务、团队解散，进入交接模式。最后一项进行中工作（登录回归补丁验证）停在"补丁已部署服务器、浏览器验证未完成"，见 §5。**
> **2026-12-10 18:40 更新：环境搭建完成（真实 pentaho 依赖迁移 + 本地仓库统一 D:/repository）；第一轮 ③ 完成构建验证；④ 部署 sjds-my 新 jar/lib/镜像已生效，但 mysql 3416→3306 切换因表名大小写问题受阻已回滚（根因与修复路径见 §5.1）。本文档即移交基线。**
> **2026-12-11 更新：ys 登录问题已彻底定位并真机验证通过（根因是数据库 `sys_sjgl_sjdx.ljq` 残留 cn.trimdata 包名 + Kettle 引擎 jar 缺失/版本污染，见 §5 已更新为已完成）。当前处于第一轮 sb2 阶段，sb2 稳定后合并回 master 复用成果，再进入第二轮（设计不变，见 §2/§3）。**

## 0. 阅读顺序（接手者必读）

1. **AGENTS.md**（项目开发指引，工作区根目录，最高优先级）
2. 本文档（全局上下文 + 当前进度 + 遗留清单）
3. docs/README.md（docs 目录索引）
4. 按任务需要查阅 §8 关键文件索引中的专项文档

---

## 1. 项目与环境

| 项 | 内容 |
|---|---|
| 项目 | 数据大师（sjsj），Java 后端 + Vue3/TS 前端 + uni-app 移动端，monorepo |
| 本地工作区 | `D:/workspace/sjsj`（Windows，当前工作分支与状态见 §9） |
| 开发指引 | `AGENTS.md`（**接手者必读**） |
| 服务器 | 192.168.1.25（SSH root 直连） |
| Git 远端 origin | `http://192.168.1.25:3000/jingma/sjsj.git`（内网 Gitea，凭据在本机 Windows credential manager 可用） |
| 其他远端 | gitee 远端存在（`https://gitee.com/majinju/sjsj.git`）；mygit 即内网 Gitea 双远端之一（`http://192.168.1.25:3000/jingma/...`，已确认，见 §7 风险 9），改动须 origin/mygit 两边都推 |
| 内部依赖仓库 | Gitea 私有仓库：jingma/my-parent、myutils、myutils-spring-boot-starter、myutils-kettle、pentaho-kettle fork、xxl_job（见 §4） |

**服务器历史事故（重要背景）**：
- 曾发生 load 32 崩溃、重启后容器消失事故；
- 2026-12-09 09:19 用户重启恢复，容器全部自动拉起，load 仍在 10 左右偏高；
- 服务器网络近期不稳定：曾 SSH 不可达数小时、ping 丢包 66%。
- ⇒ 每次操作前先 `ping` / `ssh` 探活；关键操作前做备份（§7.8）。

---

## 2. 分支模型（用户拍板，铁律）

| 分支 | 职责 | 形态 | 部署 |
|---|---|---|---|
| **master** | 主线/基线（Spring Boot 4 / cn.trimdata / monorepo services 布局）。**各仓库的通用逻辑都在 master**；master 修改可合并到活跃特性分支（如 kettle） | **绝不含 kettle，绝不把 kettle 合并进 master** | 不单独部署（作合并源） |
| **sb2** | **历史阶段存档分支**（第一轮 sb2 阶段产物）：Spring Boot 2 / cn.benma666，当前在此分支测好、稳定 | git 事实：**sb2⊂master（祖先）**。**不是普通特性分支**：master 技术栈已变，不会 master→sb2；但 sb2 的有效修复（如 JsonUtil.clone）会在 master 阶段单向回灌 master。sb2 稳定后成果回灌 master 即复用第一轮成果，之后不再演进 | 不部署 |
| **kettle** | 开源版 kettle-manager（kettle 专项） | 同一套代码，配置切换单体/cloud | **sjds-ys：单体模式**（见下） |
| **kettle-my** | 自有定制版 | 同上 | **sjds-my：cloud 模式**（见下） |

**合并链：master → kettle → kettle-my。同一套代码靠 profile 切换单体/cloud，不需要两份代码。**
**合并方向铁律（2026-12-11 用户拍板，勿混淆两类）**：
- **master → 活跃特性分支**：如 `master → kettle`（主线合并到 kettle 专项分支），kettle 是活跃特性分支。
- **sb2 → master（单向回灌）**：sb2 是**历史阶段存档分支**，不是普通特性分支；master 技术栈已变（Boot4/cn.trimdata），不会也不该 master→sb2。sb2 阶段的修复若对新版 master 仍有效（如 `JsonUtil.clone`），在 master 阶段统一回灌 master。
- 当前第一轮的 sb2 工作无偏差；sb2 稳定后成果回灌 master 复用第一轮成果，即进入第二轮。

- **单体模式（ys）**：`SPRING_PROFILES_ACTIVE=mysql`，不加载 application-cloud.yaml（nacos/seata/sentinel/admin 均不启用）；**仅 mysql + 宝塔 nginx（复用宿主），redis 都不启动**；对外演示 kettle-manager。
- **cloud 模式（my）**：`SPRING_PROFILES_ACTIVE=mysql,cloud`；完整 cloud + kettle；mysql 用宿主统一 3306，redis/nginx 复用宝塔；端口 **8190 后端 / 8191 前端**，gateway/admin 仅容器网络。
- **前端统一**：前端只有一个项目 `web/sjsj-vue3-ts`，ys 与 my 共用同一套构建产物；后端接口未变、对所有分支通用，仅后端/配置不同。
- **最终服务器只留两套**：`/data/sjds-my` 与 `/data/sjds-ys`；8096 那套 `/data/cloud`（sjsj-cloud/gateway/web/admin/nacos/seata/skywalking）**整体取消**（第二轮完成后执行；容器/镜像清单见盘点结论：13 容器含 skywalking×4，**注意 mysql(3306) 绝不能删**——gitea/nacos_config/xxl_job/kettle 系库都在里面）。

---

## 3. 两轮合并流程与状态清单

详细设计与冲突预案见 `docs/design/design-branch-merge-deploy.md`（定稿：第二轮基线选 A=延续第一轮）。

### 第一轮（当前进行中：sb2 阶段验证/稳定；sb2 稳定后成果合并回 master 复用，进入第二轮）

| # | 事项 | 状态 | 关键事实 |
|---|---|---|---|
| ① | kettle ← 合并 sb2 | ✅ 完成（本地已 push） | merge commit `536bc88f` + fix `78ca91b6`（jakarta→javax 回迁）；冲突仅 pom.xml，parent 取 sb2 0.4.0 + 保留 kettle 专项 |
| ② | 部署 /data/sjds-ys（单体模式） | ✅ 已部署（遗留 UI 回归，见 §5：补丁已上服务器、**浏览器验证未完成**） | thin jar + lib 全量替换 404 旧 jar；备份 `/data/sjds-ys/backup/sjsj-lib-jar-202612090937.tar.gz`（191MB）；kettle_default 在 3316 已存在 46 表无需导入 |
| ③ | kettle-my ← kettle | ✅ 完成（2026-12-10，merge commit `2131b135`，构建验证通过，已 push） | 冲突 3 个与设计预测一致：compose 取 my 侧绝对路径、pom 取 kettle antrun 修复（`<target>`+锁版本3.1.0）叠加 my 私有 gpg phase=none、测试类删除取 kettle 侧；合并后联网构建 42s + 纯离线复构建 27s 均 BUILD SUCCESS，产物 jar(70KB) + dependency 404 jar + ext-lib 431 jar |
| ④ | 部署 /data/sjds-my（cloud 模式） | 🔶 部署物已生效，**数据库切换受阻回滚**（根因与修复路径见 §5.1） | 新 jar/lib(427)/镜像（temurin27 基础 + cn.trimdata 主类）已部署且服务正常；mysql 3416→3306 切换后登录/权限全挂（大写表名 × 3306 大小写敏感），已回滚 3416；备份齐全（见 §5.1） |
| ⑤ | 临时保险标签清理 + sb2 成果合并回 master | ⬜ 待办 | 临时标签 `pre-merge/2026-12-09-{kettle,kettle-my,sb2}` **暂时保留作回滚基线，用处结束后即删除**；**不打 archive 标签**（用户不要归档标签，git 历史足够）；sb2 稳定后把有效修改（如 JsonUtil.clone）合并回 master 进入第二轮 |

### 第二轮（master 最终形态；基线已确认选 A=延续第一轮已含 sb2 的 kettle）

| # | 事项 | 状态 | 关键事实 |
|---|---|---|---|
| ⑦ | kettle ← master | ⬜ 待办 | 结构级合并约 69 冲突：Java 类取 master services/sjsj、删除旧 src/；pom 取 master 骨架 + kettle 专项依赖 libs/myutils-kettle + KettleAppInit 加在 kettle 分支侧；compose 换单 compose+profiles；**绝不 -X theirs**；**pom/compose 需二次人工复核** |
| ⑧ | 部署 /data/sjds-ys（单体模式） | ⬜ 待办 | 同第一轮形态 |
| ⑨ | kettle-my ← kettle | ⬜ 待办 | 代码结构取 kettle 边、自有定制取 kettle-my 边 |
| ⑩ | 部署 /data/sjds-my（cloud 模式） | ⬜ 待办 | 8190/8191，最终形态 |
| ⑪ | 取消 8096 /data/cloud | ⬜ 待办 | 13 容器含 skywalking×4；**mysql(3306) 绝不能删** |

---

## 4. 构建环境（从零打通，可复现）

| 项 | 内容 |
|---|---|
| 历史环境 | 旧开发环境仍在：`majinju@192.168.1.24` 的 `F:/repository`（完整历史 Maven 本地缓存，含 pentaho/kettle 真实依赖）。**2026-12-09 已迁移到本地** |
| **两套开发环境（均有效，非过时）** | ① **笔记本电脑（本文档描述基准）**：JDK21 `D:/devtool/jdk21_win64` + Maven 3.9.9 `D:/devtool/apache-maven-3.9.9`，本地仓库 `D:/repository`，独立仓库 clone 在 `D:/workspace/libs-build/`；② **25pc（本机）**：Maven 3.8.6 `D:/devtool/apache-maven-3.8.6`，`~/.m2/settings.xml` 的 `<localRepository>` 指向 `F:/repository`，独立仓库原目录在 `F:/workspace/`（**不要重新 clone**），JDK21 同路径。两套环境差异按此表描述，勿互相覆盖 |
| 内部 artifact 源码 | 内网 Gitea 私有仓库：笔记本 clone 到 `D:/workspace/libs-build/`、25pc 用 `F:/workspace/` 原目录；已按序 install：jingma/my-parent、myutils、myutils-spring-boot-starter、myutils-kettle、pentaho-kettle fork、xxl_job |
| 关键版本事实 | myutils 系 **0.4.0-SNAPSHOT**（非服务器 lib 的 0.2.6 旧残影）；fork kettle **8.3.0.0-0.3.0-SNAPSHOT**（非 0.2.5） |
| 包名迁移 | 五仓库已做 cn.benma666→cn.trimdata 全量包名重命名（601 文件，本地改写**未提交**） |
| **pentaho 依赖（2026-12-09 升级）** | 官方仓库已死（NXDOMAIN）。已从 `192.168.1.24:F:/repository` 迁移真实依赖到本地仓库：pentaho 系 4 目录共 **4852 个 jar/pom（866MB）**，替换 9 个替身 POM、清除失败标记；第三方库走 aliyun 补齐。**替身 POM（fake-pentaho-parents）+ 服务器 jar 兜底方案已废弃** |
| **本地仓库统一路径（2026-12-09）** | 整个仓库已从 `~/.m2/repository` 迁到 **`D:/repository`**（笔记本，12592 文件 / 1.33GB；settings.xml 设 `<localRepository>D:/repository</localRepository>`）；**25pc 为 `F:/repository`**（其 settings.xml 设 `<localRepository>F:/repository</localRepository>`）。旧 C 盘仓库改名 `~/.m2/repository.bak-d20261209` 留作回退。迁移后 kettle 分支纯离线构建通过（86s）。笔记本中转物在 `D:/workspace/repo-migrate/` |
| **kettle 分支构建（2026-12-09 复验）** | **BUILD SUCCESS**：联网构建 54s、纯离线复构建 39s（`mvn -o -ntp -DskipTests clean package`）。产物 `target/sjds-0.4.0-SNAPSHOT.jar`（70KB thin jar）+ `target/dependency/` 404 jar + `target/ext-lib/` 431 jar。注意 Maven 3.9.9 不支持 `-llr`；master（Boot4）依赖未拉齐，离线构建会失败 |
| 构建改写清单 | `docs/qa/libs-build-local-mods-inventory.md`；starter 两处本地改写（formLogin disable、xtjcxx 回退补丁）也记入该 inventory，**等"构建固化"（kettle-build 集成分支）时统一入库——该固化暂缓，需用户确认** |
| 迁移脚本 | `D:/workspace/repo-migrate/pack-pentaho.ps1`（远端打包 pentaho 系 jar/pom → F:/tmp/pentaho-core.zip）；`pack-all.ps1`（试验，全仓库 12 万文件过重，未采用） |
| 部署物料 | `D:/workspace/libs-build/` 下 deploy-round1/ 与 libs-round1.tar.gz（211MB） |

---

## 5. 已完成：sjds-ys 登录 UI 弹回回归（2026-12-11 真机验证通过）

- **现象**：浏览器 UI 登录后约 2 秒弹回 /login（API 单独 curl 全部正确）。
- **真正根因（原"YhdlLjq.xtjcxx 候选"已被推翻并回退）**：
  1. `sjsj2_zs.sys_sjgl_sjdx.ljq` 列有 29 条残留 `cn.trimdata.*` 包名 → sb2 的 cn.benma666 jar `Class.forName` 找不到 → 拦截器降级到通用 getdata，菜单返回扁平 `{list}` 而非树形 → 旧前端 `data[0].children` 解析为空 → 路由守卫踢回登录页。修复：全库 `cn.trimdata.`→`cn.benma666.`（备份 `/tmp/sjsj2_zs-bak-20261211.sql`），重启刷缓存。
  2. 作业图/基础作业报"类不存在 cn.benma666.kettle.job.JobManager" + `NoClassDefFoundError cn/trimdata/sjzt/Db`：lib 缺 Kettle 引擎 jar、且 kettle-core/engine/ui-swt 是 cn.trimdata 污染版。修复：补齐 154 个 Kettle 依赖 jar + 用 `F:/repository/cn/benma666/` 的 sb2 版替换三个 kettle jar。
  3. 作业列表 500（`um.hasAuth` 找不到方法）：myutils 旧版 `JsonUtil.clone` 丢嵌套 POJO 类型。修复：部署 myutils commit `72508d45`（master `323c8a5c`）构建 jar。
  4. 作业图中文变方块：容器无中文字体。修复：挂 `simhei.ttf` 到 `/usr/share/fonts/truetype/`。
- **验证结果（2026-12-11）**：Playwright 真机登录进入主界面（token 正常、无 500）、作业列表 51 条、作业图渲染 `START→sql→成功` 且中文正常、任务预警无新增异常。上述 4 项全部关闭，`YhdlLjq.xtjcxx` 临时改动已回退（原版即正确，根因在库/jar）。
- **验证工具已就绪（2026-12-10 准备并冒烟通过）**：脚本 `D:/workspace/repo-migrate/verify-login.js`（Playwright + 本机 Edge，headless）。运行方式：`node D:/workspace/repo-migrate/verify-login.js`（脚本内置从 `D:/workspace/repo-migrate/web-kettlmy-tmp/sjsj-vue3-ts/node_modules` 解析 playwright）。已知事实：
  - 前端入口是 **8191**（nginx），后端 8190/sjds-ht 带 HTTP Basic 认证（`jingma:jingma`）；
  - 登录页有**图形验证码**，脚本填空验证码会提示"用户名或密码不正确"——**自动化登录的卡点就是验证码**，需截图人工读码写入脚本、或临时放宽验证码、或请用户配合读码；验证后须还原；
  - my（8191）与 ys（8090 对应前端）登录页均实测渲染正常（2026-12-10）。
- **若修复失败回滚**：方案在 `docs/deploy/round1-ys-deploy.md` 第六节（lib.pre-round1 即时副本 + tar 双保险，约 10 分钟）。
- **接手者必查**：先在浏览器实测 ys 登录是否弹回，判定补丁是否有效并留下截图证据，再继续后续步骤。

### 5.1 ④ 部署 sjds-my 现状与 3306 切换受阻（接手者必读）

**当前状态（2026-12-10 18:30 核实）**：
- `benma666-sjsj-my` 容器运行正常（新 jar 0.4.0-SNAPSHOT / cn.trimdata 主类 / lib 427 jar / 镜像基于 `eclipse-temurin:27-jre`，dockerfile 已改主类+基础镜像，备份 `sjsj/dockerfile.bak-preround1`）。
- 数据源已**回滚到 3416 容器库**（`application-mysql.yaml` url=`benma666-mysql-my:3306`，密码 `password`）；配置文件备份 `.bak-preround1` 在同目录。`application.yaml`/`application-xxljob.yaml` 已换为新 jar 内置版（nacos/sentinel disabled，profile=mysql,private,xxljob）。
- 回滚保险：`/data/sjds-my/backup/sjsj-my-preround1-20261210000723.tar.gz`（193MB，旧 jar/lib/配置）；**数据库 dump 原在 `/tmp/my-db-backup-20261210000723.sql`（26MB），服务器 12-10 15:16 疑似重启后 /tmp 已清空丢失——重新做数据库 dump 前勿做任何 DB 变更**。
- 服务器 12-10 15:16 左右疑似重启过（所有容器 Up 3h+），重启后全部容器自动拉起正常。

**3306 切换受阻根因（已查实，证据链完整）**：
1. 应用报错 `Table 'sjsj2_zs.SYS_QX_QXXX' doesn't exist`——SQL 表名来自数据字典表 `sys_sjgl_sjdx` 的 **`jtdx` 字段**（dxlx=table 时 jtdx 即表名），不是代码 `@Table` 注解。
2. 2026-10-21 myutils 提交 `14706fc 统一实体表名注解为小写，兼容大小写敏感的MySQL实例`（master 与 sb2 均含）只改了 **11 个实体类的 `@Table` 注解**；用户判断当时的库/脚本改造可能做在了别的库实例上。**`sys_sjgl_sjdx.jtdx` 仍是大写 `SYS_*`**（3306 与 3416 两库一致，各 78 个大写对象代码）。
3. `lower_case_table_names`：3416 容器=`1`（不敏感，大写 SQL 能命中小写表，所以从未暴露）；3306 宿主=`0`（敏感，切换即挂）。**不是数据差异，是参数差异**。
4. 数据前提本身成立：3306 sjsj2_zs 57 表 > 3416 的 46 表；kettle_default 两库均 53 表。

**修复路径（接手者按序执行，边做边验证）**：
1. 先重做 3416 的 mysqldump 备份（上次的丢了）。
2. 在 `docs/migration/` 与 git 历史中查当年"统一小写"的 SQL 脚本（git log --all --grep="小写"；注意 `f96496cc 更新数据库脚本，表名统一小写` 只在 backup/pre-monorepo-20261203 分支），确认当年脚本是否含 `sys_sjgl_sjdx.jtdx` 小写化 UPDATE。
3. 有脚本 → 直接在 3306 执行；无脚本 → 生成 `UPDATE sjsj2_zs.sys_sjgl_sjdx SET jtdx=LOWER(jtdx) WHERE dxlx='table' AND jtdx<>LOWER(jtdx);`（**先在 3306 用事务/单对象灰度验证**：改 1 个对象→重启 my→浏览器登录→恢复→全量）。注意 `dxdm`（对象代码）保持大写不动，只动 `jtdx`。
4. 同样核查 3306 是否还有其他存大写表名的配置字段/作业脚本；kettle_default 的 R_/r_ 表路径引用一并确认。
5. 切换 application-mysql.yaml/application-private.yaml 到 3306（密码 `ma1990`，url=`192.168.1.25:3306`，容器内可达已验证）→ 重启 → **浏览器全链路验证（§5 工具）** → 通过后才算 ④ 完成。
6. 修复用到的 SQL 必须回填入 `docs/migration/` 入库，防止同一坑再埋一次。

---

## 6. 已完成的 parallel 工作（master 线）

**master 提交链**：`c0e0ea29`（合并远端 7d48127e + UI 整改 bee3653f）→ `cc340b2f`（429 前端兜底）→ `1810e1e7`（删 index.html 无用 exceljs 引用）→ `00f3c80b`（docs 治理）→ `bd6b53b8`/`ccf57f08`（合并设计文档定稿）→ `c1b97b23`（交接文档 HANDOVER）。

**429 问题**：
- 前端兜底（cc340b2f）：axios 429 提示 + 查询重试 2 次/写不重试、列表失败保留旧数据、启动白屏兜底 BootError 页。
- 真因（用户质疑后复查）：**Sentinel 熔断 DegradeException，非流控**；规则 Nacos dataId=`sjsj-gateway-degrade`（grade=0 慢比例，已放宽 RT 300→1000ms / 比例 0.5→0.7 / 样本 10→20；回滚备份 `docs/qa/tmp/nacos_sjsj-gateway-degrade_rollback_20261208.json`）。
- **元凶是后端慢 SQL**：sys_log_htrz 同步 INSERT 173 秒、Flowable ACT_RU_JOB 22 秒、单请求 RT 最高 8.8 秒——后端性能修复为遗留项（未立项，用户知晓风险）。
- Nacos 凭证：`NACOS_USERNAME=nacos / NACOS_PASSWORD=Sjsj@2026`；其他 dataId（gw-flow 200QPS 等）未动。

**docs 治理**：docs 重组为 prd/design/qa/knowledge/dev/deploy/migration/archive + README 索引；48 个 SQL 合并为 `docs/migration/sjsj_config_all.sql`（12 段按序 + 幂等守卫 + 仅执行一次声明，段 11 默认注释）+ legacy/ 只读区；原始备份 `docs/cloud/migration.bak-original/`（gitignored）。

**文件名规范**：**不含日期**（git 记历史）；SQL 只新增不重命名。

---

## 7. 遗留与风险清单

| # | 事项 | 状态/说明 |
|---|---|---|
| 1 | 登录回归修复 | ✅ **已完成（2026-12-11 真机验证通过）**：根因是数据库 ljq 残留 cn.trimdata + Kettle jar 缺失/污染，已修复；详见 §5。`YhdlLjq.xtjcxx` 临时补丁已回退 |
| 2 | 分支推送 | 各改动均已推双远端（origin 内网 Gitea + gitee）；通用修复（如 JsonUtil.clone）master 与 sb2 两边都要有，勿造成 mygit/master 与 origin/master 分叉 |
| 2a | ④ 数据库切换受阻 | §5.1：`sys_sjgl_sjdx.jtdx` 大写 × 3306 lower_case_table_names=0；已回滚 3416；修复路径已写明；**DB dump 已丢失需重做** |
| 3 | 后端慢 SQL 修复未立项 | 正式环境熔断风险（sys_log_htrz 173s、ACT_RU_JOB 22s、RT 8.8s），用户知晓 |
| 4 | sys.yxq 字典过期（20250105180101） | 普通用户无法登录，仅 sys 旁路；**非本次引入**，用户未拍板放开 |
| 5 | `06_新增修复_2after.png` 截图待补 | 登录 UI 已修复验证通过（§5），此截图为旧计划遗留、docs 治理后不强制补（QA 只留正式 before/after） |
| 6 | 全局逐页测试未开始 | 计划在 `docs/design/global-test-plan.md`（PC 17 菜单页 + 移动端），依赖 8096 或 sjds-my 可用环境 |
| 7 | 8096/前端修复未部署验证 | master 上的 429 兜底代码会随后续构建生效 |
| 8 | 服务器网络/负载不稳定 | SSH 曾数小时不可达；**12-10 15:16 疑似重启**（/tmp 清空）；操作前探活、操作前备份 |
| 9 | mygit 远端来源（已澄清） | mygit 即内网 Gitea 双远端之一（`192.168.1.25:3000/jingma/...`），与 origin 同为推送目标；改动两边都要推 |
| 10 | kettle 测试作业 job 29 启动报错 | `Table 'sjsj2_zs.user' doesn't exist`：kettle_default 测试作业指向不存在的表，属测试数据残留（用户已拍板 kettle_test 系数据不清理不迁移），非阻塞 |
| 11 | 构建固化（starter 本地改写入库）暂缓 | formLogin disable、xtjcxx 回退补丁等在 `D:/workspace/libs-build/` 源码内未提交任何 git，等用户确认的 kettle-build 集成分支统一入库 |

---

## 8. 关键文件/路径索引

| 路径 | 用途 |
|---|---|
| `AGENTS.md` | 项目开发指引（必读） |
| `docs/design/HANDOVER.md` | 本文档 |
| `docs/design/design-branch-merge-deploy.md` | 分支合并 + 部署定稿设计（含冲突预案/回滚/compose 规范） |
| `docs/deploy/round1-ys-deploy.md` | 第一轮 ys 部署步骤 + 回滚方案（第六节） |
| `docs/design/global-test-plan.md` | 全局逐页测试计划 |
| ~~`docs/qa/libs-build-local-mods-inventory.md`~~ | 构建环境本地改写清单（2026-12-11 docs 整理已删，git 历史可回溯） |
| `docs/migration/sjsj_config_all.sql` | 48 SQL 合并版（12 段幂等） |
| `docs/README.md` | docs 目录索引 |
| `D:/workspace/libs-build/` | 构建环境 + 物料（deploy-round1/、libs-round1.tar.gz 211MB、server-jars/、fake-pentaho-parents/——fake 方案已废弃仅留档） |
| `D:/workspace/repo-migrate/` | 依赖迁移与验证工具：pentaho-core.zip、unpacked/、local-backup/（替换前原目录备份）、pack-pentaho.ps1（迁移可复现脚本）、**verify-login.js（浏览器登录验证）**、web-kettlmy-tmp/（含 playwright node_modules）、deploy-my-round1/（④ 部署物料 jar+lib427） |
| 本地分支/标签 | master / kettle / kettle-my（均含 pre-merge/2026-12-09-* 保险标签，已推送）；kettle-my=`2131b135`（③ 合并）、kettle=`78ca91b6`（①） |

---

## 9. 接手者第一步建议（严格按序，勿跳步）

1. 读 `AGENTS.md` + 本文档；`git fetch origin && git log --oneline -8` 确认拿到 2026-12-10 移交基线（master/kettle/kettle-my 已推送双远端）。
2. `ping` / `ssh root@192.168.1.25` 探活；确认 `benma666-sjsj-my`（8190/8191）与 `benma666-sjsj`（8090）在跑、数据源为 3416/3316（见 §5.1 现状）。
3. ~~先做 §5：ys 浏览器登录验证~~ **已于 2026-12-11 完成（真机通过，见 §5）**。
4. **§5.1：修复 3306 大写 `jtdx` → 切换数据源 → my（8191）浏览器全链路验证** → 至此 ④ 收口。之前任何一步失败都可按 §5.1/round1 手册回滚。
5. ① sb2 阶段成果稳定后，把有效修改（如 `JsonUtil.clone`）合并回 master（**master 阶段第一步**）；`pre-merge/2026-12-09-*` 临时保险标签用处结束后删除，**不打 archive 标签**。
6. 按第三节清单进入第二轮 ⑦-⑪（kettle ← master 结构级合并等）。
