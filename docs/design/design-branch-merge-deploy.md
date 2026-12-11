# 分支合并链与部署设计（master → kettle → kettle-my）

> 日期：2026-12-08　作者：Bob（架构师）
> 状态：定稿（第二轮基线已确认选 A）；仅文档落地；未动任何 git 分支、未 commit、未动服务器

## 0. 分支职责与合并链（用户确认口径）

| 分支 | 职责 | 形态 | 最终部署 |
|---|---|---|---|
| master | 开源主线（Spring Boot 4 / monorepo），通用代码都写这里，**绝不含 kettle 专项** | 开源 cloud 全自包含（也支持单体配置） | 不单独部署（作为合并源） |
| kettle | 开源版 kettle-manager 专项分支，先后合并 sb2（第一轮验证）与 master（第二轮最终） | **同一套代码，配置切换单体/cloud**；ys 部署单体模式 | /data/sjds-ys |
| kettle-my | 自有部署定制版，两轮均合并 kettle | **同一套代码，配置切换单体/cloud**；my 部署 cloud 模式（完整 cloud + kettle） | /data/sjds-my |
| sb2 | Spring Boot 2 版 master，独立保留 | 第一轮验证基线 | 验证+存档后不再演进（历史阶段存档分支） |
| kettle-sb2 | 第一轮 kettle ← sb2 完成后、从 kettle 拆出的存档分支（ys 单体验证通过的形态） | 长期保留的存档分支（不删除），对应 `archive/v0.4.0-sb2-kettle` 标签 | 不部署，永久存档 |
| kettle-my-sb2 | 第一轮 kettle-my ← kettle 完成后、从 kettle-my 拆出的存档分支（my cloud 验证通过的形态） | 长期保留的存档分支（不删除），对应 `archive/v0.4.0-sb2-kettle-my` 标签 | 不部署，永久存档 |

**合并链：master（及第一轮 sb2）→ kettle → kettle-my。第一轮的 kettle 与 kettle-my 各拆一个存档分支（kettle-sb2 / kettle-my-sb2）。服务器最终只有 /data/sjds-my 与 /data/sjds-ys；8096 那套（/data/cloud）整体取消。**

**同一套代码、配置切换部署形态（用户确认"单体与 cloud 不矛盾"）**：合并后的 kettle / kettle-my 代码同时具备单体与 cloud 两套能力，靠 Spring profile 与 compose profile 切换，不需要两份代码：
- **单体模式（ys）**：`SPRING_PROFILES_ACTIVE=mysql`，不加载 application-cloud.yaml → nacos/seata/sentinel/admin 均不启用；compose 只启默认 sjsj 服务 + mysql 容器（`ys-mysql` profile；**redis 也不需要、不启动**），nginx 复用宝塔宿主服务。kettle 专项配置写在公共 application.yaml/private，**不依赖 cloud profile**，单体下也能演示 kettle-manager。
- **cloud 模式（my）**：`SPRING_PROFILES_ACTIVE=mysql,cloud`，加载 application-cloud.yaml → nacos/seata/sentinel 开启；compose 启 cloud profile（sjsj-cloud/sjsj-gateway/sjsj-admin），mysql 用宿主 3306、redis/nginx 用宝塔。
- 即：kettle 合并进 kettle-my 后以 cloud 模式部署，正是同一套代码切 profile 的结果。
- **前端统一**：前端只有一个项目 `web/sjsj-vue3-ts`，ys 与 my 共用同一套构建产物；后端接口未变，对所有分支通用，两套部署只是后端与配置不同，不存在专属/kettle 版前端。

**两轮流程**：第一轮（sb2 基线）→ 两分支各部署验证 → 各拆 kettle-sb2 / kettle-my-sb2 分支长期存档（并打版本标签）→ sb2 运行线终结；第二轮（master 基线）→ 延续第一轮已含 sb2 的分支继续合并 master，再部署形成最终形态。**第二轮基线已确认选 A：从已含 sb2 的第一轮 kettle 继续合并 master（详见 §1.3）；用户已知晓并接受最终链会含 sb2 内容。**

---

## 1. 两轮 git 合并命令与冲突预案

> 以下命令由执行人实施；执行前 `git status` 必须干净（当前工作区有多个未跟踪文件，可保留但不参与合并），建议先 `git fetch origin` 并记下基线 commit。
> 当前基线：master=cc340b2f（429 修复后）、origin/kettle=b9c98d97、origin/kettle-my=0b2d55dc、origin/sb2=5f78c684。

### 1.1 第一轮（sb2 基线：验证 + 存档 + 废弃）

用户确认顺序：**① kettle ← 合并 sb2 → ② 部署 /data/sjds-ys（单体模式）测试通过后从 kettle 拆 kettle-sb2 存档 → ③ kettle-my ← 合并 kettle → ④ 部署 /data/sjds-my（cloud 模式）测试通过后从 kettle-my 拆 kettle-my-sb2 存档 → ⑤ 两处存档分支+版本标签保留 → ⑥ sb2 线不再演进（历史存档）。**

```bash
git fetch origin
# ① kettle ← sb2（在 kettle 分支上做，第一轮验证基线）
git checkout -b kettle origin/kettle                   # b9c98d97
git merge --no-ff origin/sb2 -m "merge: sb2 验证（第一轮）"
# 冲突解决 → git add -A && git commit
# ② 部署 /data/sjds-ys（单体模式 SPRING_PROFILES_ACTIVE=mysql）并测试
#    测试通过后从 kettle 拆存档分支（ys 单体验证通过的形态）
git checkout -b kettle-sb2 kettle                      # 分支长期保留，不删除
git tag archive/v0.4.0-sb2-kettle                      # kettle-sb2 存档标签
git checkout kettle
# ③ kettle-my ← kettle（在第一轮含 sb2 的 kettle 基础上合并）
git checkout -b kettle-my origin/kettle-my             # 0b2d55dc
git merge --no-ff kettle -m "merge: kettle(sb2 验证版) 并入 kettle-my（第一轮）"
# 冲突解决 → git add -A && git commit
# ④ 部署 /data/sjds-my（cloud 模式 SPRING_PROFILES_ACTIVE=mysql,cloud）并测试
# ⑤ 测试通过后从 kettle-my 拆存档分支并打标签
git checkout -b kettle-my-sb2 kettle-my                # 分支长期保留，不删除
git tag archive/v0.4.0-sb2-kettle-my                   # kettle-my-sb2 存档标签
git tag archive/v0.4.0-sb2                             # sb2 基线存档标签
# ⑥ sb2 运行线终结：kettle-sb2 / kettle-my-sb2 两分支 + archive 标签永久存档；第二轮按 §1.2 重来
```

**冲突面（dry-run 实测）与推荐取边**：

| 合并 | 冲突文件 | 推荐处理 |
|---|---|---|
| kettle ← sb2 | **仅 1 个：pom.xml**（两边 parent 版本/JDK/依赖树差异） | 取 sb2 的 Boot2 骨架 + 保留 kettle 专项配置；第一轮是验证性质，不追求长期可维护 |
| kettle-my ← kettle（第一轮，含 sb2 的 kettle） | 当前 kettle(未合 sb2) → kettle-my dry-run 为 3 个：doc/docker/docker-compose.yml、pom.xml、src/test/.../SjsjApplicationTests.java（modify/delete）；含 sb2 后约 4 个（增加 doc/docker/sjsj/dockerfile，参照 kettle-my←sb2 实测） | compose/dockerfile 取 my 侧部署形态（端口 8190/8191、宿主服务）；pom 以 kettle 侧为骨架叠加 my 私有依赖；测试类取 kettle 侧；存档后这些冲突解决结果随 sb2 线一起废弃 |

### 1.2 第二轮（master 基线：最终形态）

用户确认："sb2 完成后，测试好了，没问题，分支拆出去了，再重新来一遍相当于，就是基于 master 再来一遍。"顺序：**⑦ 第一轮已含 sb2 的 kettle ← 合并 master（pom/compose 二次人工复核）→ ⑧ 部署 /data/sjds-ys（单体模式）→ ⑨ kettle-my ← kettle → ⑩ 部署 /data/sjds-my（cloud 模式）**。**基线已确认选 A（延续第一轮，见 §1.3）**：

```bash
# A 方案：延续第一轮已含 sb2 的 kettle 分支（第一轮合并 sb2 后的 HEAD）
git checkout kettle                                     # 第一轮 kettle ← sb2 已完成并测试
git merge --no-ff origin/master -m "merge: master 开源主线并入 kettle（第二轮最终，延续 A）"
# 解决冲突（pom.xml / compose 需二次人工复核，见下表）→ git add -A && git commit
# ⑧ 部署 /data/sjds-ys（单体模式）并测试
git checkout kettle-my                                  # 延续第一轮 kettle-my（已含 sb2，存档分支已拆）
git merge --no-ff kettle -m "merge: kettle(master 版) 并入 kettle-my（第二轮最终，延续 A）"
# 解决冲突 → git add -A && git commit
# ⑩ 部署 /data/sjds-my（cloud 模式）并验收；通过后取消 8096 /data/cloud
```

**kettle ← master 冲突面（dry-run 实测约 69 个文件）**：master 已完成 monorepo 化（src/ → services/sjsj/、doc/ → docs/、Boot4 + cn.trimdata 包体系），kettle 仍是旧单体布局。冲突分类与取边原则：

| 类别 | 典型文件 | 推荐取边 |
|---|---|---|
| 双份 Java 类 | src/main/java/cn/benma666/sjsj/** 与 services/sjsj/src/main/java/cn/trimdata/sjsj/**（SjsjApplication、demo/*、controller/*） | **取 master（services/sjsj / cn.trimdata）**，删除 kettle 侧旧 src/ 副本；kettle 专项能力在 libs/myutils-kettle（master 已有模块，一期迁移完成），不需要旧 src 里的 bdhc 类 |
| 目录改名冲突 | doc/db/mysql/init.sql、doc/db/oracle/init.sql、doc/cloud/11-tech-stack-comparison.md（master 删除/kettle 修改）、doc/dist/start.bat | 取 master 的 docs/ 结构；仅保留 kettle 独有的且 master 无对等的文档（迁移到 docs/），其余删除 |
| pom 构建 | pom.xml（Boot2/单模块 vs Boot4/六模块） | 取 master 边（parent 0.5.0-SNAPSHOT、java 27、modules）；**在 services/sjsj/pom.xml 显式增加 libs/myutils-kettle 依赖**——这是 kettle 分支唯一必要的专项代码增量（master 主线禁止加） |
| 配置 | docs/deploy/docker/sjsj/conf/application-private.yaml、application.yaml | 取 master 结构，叠加 kettle 增量：benma666.datasource.kettle_default（3306 的 kettle_default）、benma666.km.app-init-start=true；新增 cn.trimdata.sjsj.KettleAppInit（ApplicationRunner 调 KettleManager.init） |
| 部署脚本/compose | docs/deploy/docker/docker-compose.yml、docs/deploy/dist-scripts/*、docs/deploy/* | **取 master 边并按本文件 §3 替换为统一单 compose**；kettle 旧 doc/docker/* 整体删除 |
| 开发痕迹 | .trae/skills/**、.workbuddy/memory/**、docs/pojo.json | 取 master 边 |

合并后 kettle 分支 = master 全量 + kettle 专项依赖/配置，以**单体 profile** 部署到 /data/sjds-ys（对外演示 kettle-manager）。

### 1.2.1 kettle-my ← kettle（第二轮最终，部署 sjds-my）

以 §1.2 的第二轮 `kettle`（已含 sb2+master）为输入，合并到延续第一轮已含 sb2 的 `kettle-my` 分支（命令见 §1.2），不再重复。

**冲突面**：kettle 合并 master 后与 kettle-my（0.2.6 单模块、cn.benma666、自有部署配置）差异巨大。当前 kettle(未合 master) → kettle-my 的 dry-run 仅 3 个冲突：doc/docker/docker-compose.yml、pom.xml、src/test/.../SjsjApplicationTests.java（modify/delete）；kettle 吸收 master 后还会叠加 monorepo 结构冲突（services/sjsj vs src/、docs/* vs doc/*、Boot4 yaml/配置）。取边原则：

- **代码结构取 kettle 边**（Boot4 monorepo、cn.trimdata、services/sjsj + libs/myutils-kettle），保留 kettle 分支中已加好的 kettle 专项依赖与 KettleAppInit。
- **自有定制取 kettle-my 边**：私有数据源/账号/端口、宝塔宿主服务连接（3306 公共 mysql、redis）、nginx 反代配置、my 环境专属脚本；把这些定制迁移到 §3 的 `.env.25my` 与 private yaml，**不要**保留 kettle-my 的旧容器定义。
- `pom.xml`：以 kettle 的 Boot4 六模块为骨架，重新应用 kettle-my 的私有仓库/定制依赖（若仍需要），不要把 0.2.6-SNAPSHOT parent 带回来。
- `SjsjApplicationTests.java`：取 kettle 边（保留 master 体系的测试类）。
- `doc/docker/docker-compose.yml` vs `docs/deploy/docker/docker-compose.yml`：删除旧 doc/docker，统一到 §3 的单 compose。

### 1.3 第二轮基线：已确认选 A（延续第一轮）

**用户已拍板：选 A——从第一轮已含 sb2 的 kettle 继续合并 master**（kettle-my 同样延续第一轮已含 sb2 的分支）。用户已知晓并接受：受 git 祖先关系影响，最终链会包含 sb2 的代码内容。

**git 事实（实测，A 方案的客观依据）**：
- `git merge-base --is-ancestor origin/sb2 origin/master` 返回 0 —— **sb2（5f78c684）已是 master 的祖先**（sb2 相对 master：0 ahead / 693 behind）。master 完全包含 sb2 的 14 个分支特有提交，因此无论从哪条分支合并 master，sb2 的内容都会随 master 进入最终链——"零 sb2 痕迹"在本合并模型下不存在，用户对此已知晓并接受。
- origin/kettle 与 origin/sb2：106 ahead / 14 behind，base=e9cde34e（kettle 不是 sb2 的后代）；origin/kettle 与 origin/master：106 ahead / 707 behind，base 同为 e9cde34e。
- A 方案实际影响：最终链多保留第一轮合并提交及其冲突解决痕迹（pom 取边等）；由于 sb2⊂master，A 与重新起基线在**代码内容**上没有差异，差异仅在历史路径。**执行要点：`pom.xml` 与 `docker-compose.yml` 必须二次人工复核**（第一轮取边与 master 结构会再次冲突），不可一键取边。

未采纳备选：从原始 kettle 重开第二轮（B 方案）及 cherry-pick 精选提交重建基线，均不再执行；第一轮成果已由 `kettle-sb2`、`kettle-my-sb2` 长期存档分支及 `archive/v0.4.0-sb2`、`archive/v0.4.0-sb2-kettle`、`archive/v0.4.0-sb2-kettle-my` 标签完整存档。

---

## 2. 每轮部署步骤与验证清单

### 第一轮①：kettle ← sb2 后部署 /data/sjds-ys（单体模式）

1. 构建合并产物；`SPRING_PROFILES_ACTIVE=mysql`（不加载 application-cloud.yaml、cloud-infra、redis），compose 只启默认 sjsj + `ys-mysql`（仅 mysql 独立容器），nginx 复用宝塔。
2. 目录：/data/sjds-ys/{app,conf,logs,upload,data} + compose.yml + .env。
3. 验证清单：① Boot2 单体启动无依赖冲突；② kettle-manager 演示链：登录 → 资源库 → 作业列表 → 启动作业 → 实时日志 → 停止；③ 对外访问只经宝塔 nginx；④ 记录问题清单。

### 第一轮②：kettle-my ← kettle 后部署 /data/sjds-my（cloud 模式）

1. 构建；`SPRING_PROFILES_ACTIVE=mysql,cloud`，compose 启 cloud profile（sjsj-cloud/gateway/admin），mysql=宿主 3306，redis/nginx=宝塔；端口 8190/8191。
2. 验证清单：① cloud 注册/配置中心（nacos/seata/sentinel）按 sb2 形态可用；② 登录 + 主数据 CRUD；③ 反代 8191 → 8190 正常；④ kettle 演示链通过；⑤ 记录问题清单。
3. 两处均通过后：从 kettle 拆 `kettle-sb2`、从 kettle-my 拆 `kettle-my-sb2` 分支长期保留，并打 `archive/v0.4.0-sb2`、`archive/v0.4.0-sb2-kettle`、`archive/v0.4.0-sb2-kettle-my` 版本标签；sb2 运行线终结。第一轮验证环境随后被第二轮产物覆盖，存档保留在 git 分支/标签中。

### 第二轮③：kettle ← master 后部署 /data/sjds-ys（单体模式）

1. 构建第二轮合并后的 monorepo（含 kettle 专项依赖/配置）；`SPRING_PROFILES_ACTIVE=mysql`，cloud 相关服务与配置均不开启——**同一套代码，仅配置切换**。
2. /data/sjds-ys 目录：app/{sjsj.jar,lib}、conf/application-private.yaml、upload/、logs/、compose.yml、.env（**仅 mysql 用独立容器**隔离，redis 不启动，nginx 复用宝塔）。
3. 验证清单：① 单体模式启动；② kettle-manager 演示链：登录 → 资源库 → 作业列表 → 启动作业 → 实时日志 → 停止；③ kettle_default 连 3306（或择优结果）；④ 对外访问只经宝塔 nginx；⑤ mysql 容器不对外暴露端口（仅内网/127.0.0.1），redis 未启动。

### 第二轮④：kettle-my ← kettle 后部署 /data/sjds-my（cloud 模式，最终）

1. 构建合并后的完整 cloud 版；确认 services/sjsj/lib 含 myutils-kettle + kettle-core/kettle-engine。
2. /data/sjds-my：cloud 服务全保留（gateway/admin 仅容器网络），mysql=统一 3306 宿主服务，redis/nginx=宝塔；端口 8190 后端、8191 前端。
3. 验证清单：① cloud 注册（nacos/seata/sentinel）正常且与主站不串；② 8096 旧 /data/cloud 停用前双跑对照；③ kettle 演示链同第二轮③；④ 回滚演练（见 §4）；⑤ 确认后整体取消 8096 /data/cloud。

---

## 3. 单 compose + profiles 规范

### 3.1 机制与服务清单

一个 `docs/deploy/docker/docker-compose.yml` 管理**全部服务**，用 profiles 区分环境（master 开源分支自带全自包含形态）：

| 服务 | profile | 说明 |
|---|---|---|
| mysql（sjsj2_zs 初始化） | bundled, ys-mysql | 开源全新服务器 / ys 独立容器（ys 只启这一个基础设施服务）；my 用宿主 3306 |
| redis | bundled | 仅开源全新服务器；my 用宝塔、ys 不启 redis |
| nginx（静态+反代） | bundled | 仅开源全新服务器；my/ys 复用宝塔 |
| sjsj | 无（默认启动） | 单体应用（kettle 分支 ys 用） |
| sjsj-cloud、sjsj-gateway、sjsj-admin | cloud | cloud 版应用三件套；gateway/admin 不映射宿主端口 |
| nacos（standalone + mysql 持久化）、sentinel | cloud-infra | 配置/注册中心与限流台 |
| seata-naming-server、seata-server | cloud-infra | 事务控制台 8081 / TC |
| kafka、kafka-ui | cloud-extra | 消息与观测台（按需） |
| prometheus、grafana | cloud-extra | 监控（另可含 skywalking ES/OAP/UI，按现有 /data/cloud/skywalking 配置平移） |

### 3.2 三环境启动命令

```bash
# 开源全新服务器（全自包含，开箱部署）
docker compose --profile bundled --profile cloud --profile cloud-infra --profile cloud-extra up -d
# 25-my（复用宿主 mysql3306/redis/nginx；cloud 服务全保留，只跑应用容器）
docker compose --profile cloud up -d
# 25-ys 单体（仅 mysql 独立容器；不加载 redis/cloud/cloud-infra；nginx 复用宝塔）
docker compose --profile ys-mysql up -d
```

### 3.3 环境变量（.env.example 入库，各环境 .env 不入库）

`SPRING_PROFILES_ACTIVE=mysql[,cloud]`、`MYSQL_HOST/PORT`、`MYSQL_DB=sjsj2_zs`、`MYSQL_USER/PASSWORD`、`KETTLE_DB=kettle_default`、`REDIS_HOST/PORT`、`NACOS_ADDR`、`NACOS_USER/PASSWORD`、`SENTINEL_DASHBOARD`、`SEATA_NAMING_ADDR`、`SEATA_NAMING_USER/PASSWORD`、`KAFKA_SERVERS`、`SBA_URL`、`SJSJ_PORT`（my=8190）、`SJSJ_CLOUD_PORT`、`JAVA_OPTS`（headless/kettle add-opens）。配置文件统一放 `docs/deploy/docker/{sjsj,mysql,redis,nginx,cloud,seata}/`，部署目录统一 `/data/sjds-{my,ys}/{app,conf,logs,upload,data}`。

---

## 4. 回滚方案

1. **第一轮失败**：回滚到分支合并前的 HEAD（pre-merge 标签）；ys/my 旧产物备份可随时切回；第二轮尚未开始，零影响。
2. **ys 部署失败（两轮均适用）**：保留 /data/sjds-ys 旧产物备份；compose down 后切回旧镜像/旧目录；宝塔 nginx 反代切回原后端。
3. **my 部署失败（两轮均适用）**：第一轮可回滚到合并前版本；第二轮可临时回滚到 kettle-my-sb2 存档分支（archive/v0.4.0-sb2-kettle-my）的产物承接（或旧 8096 /data/cloud 保持运行直到最终验收通过）；确认后再退役 8096。
4. **数据库**：只做增量、不删库（3416 老库停用不删）；每阶段前 mysqldump 备份 sjsj2_zs 与 kettle_default。
5. **全局最后保险**：合并前对 kettle/kettle-my 当前 HEAD 打标签 `pre-merge/2026-12-08-{kettle,kettle-my,sb2}`，任何时候可从标签重建。

---

## 5. 风险与已确认事项

| # | 风险/事项 | 等级 | 处置 |
|---|---|---|---|
| 1 | kettle ← master 是 69 文件结构级冲突（monorepo 迁移 + 9.4 万行旧文件删除） | 高 | 专人在新分支合并；按 §1 取边原则逐类处理，禁止 -X theirs 一把梭 |
| 2 | kettle-my ← kettle(post-merge) 冲突面会显著大于当前 3 文件 dry-run | 高 | 每轮先完成 kettle ← master/sb2 再做 kettle-my ← kettle；以 kettle 结构为骨架，kettle-my 定制迁入 .env/private yaml |
| 3 | 第一轮 sb2 内容进入最终链 | 高（已接受） | 用户已确认选 A 并知晓 sb2⊂master、最终链必含 sb2 内容；第一轮成果存 kettle-sb2 / kettle-my-sb2 长期分支 + archive/v0.4.0-sb2、archive/v0.4.0-sb2-kettle、archive/v0.4.0-sb2-kettle-my 标签；第二轮合并时对 pom.xml/compose 做二次人工复核（§1.3） |
| 4 | 3306 与 3416 两份 kettle_default 数据版本差异 | 中 | 部署前比对表结构/作业数据，以 3306 为准；旧库不删 |
| 5 | 8096 /data/cloud 取消后基础设施（nacos/seata/skywalking）依赖 | 中 | 确认 25-my 复用现有容器；取消前先完成双跑对照 |
| 6 | sb2 版本"最终不要"的处置口径 | 已确认 | **保留 `kettle-sb2`、`kettle-my-sb2` 两个分支**（不删除），并按版本打 `archive/v0.4.0-sb2`、`archive/v0.4.0-sb2-kettle`、`archive/v0.4.0-sb2-kettle-my` 存档标签；sb2 运行线终结但存档长期保留 |
| 7 | ys 单体模式的服务范围 | 已确认 | ys 不加载 cloud/cloud-infra，**也不需要 redis**；compose 只启默认 sjsj + mysql 独立容器（`ys-mysql` profile），nginx 复用宝塔宿主服务 |
| 8 | 前端 | 已确认 | **前端只有一个项目 `web/sjsj-vue3-ts`**，ys 与 my 共用同一套构建产物；后端接口未变、对所有分支通用，仅后端/配置不同，不存在专属/kettle 版前端 |
| 9 | **第二轮基线** | **已确认：A（延续第一轮）** | 从第一轮已含 sb2 的 kettle/kettle-my 继续合并 master；git 依据见 §1.3；sb2⊂master，用户知晓并接受最终链含 sb2 内容 |

---

## 6. 执行顺序一览

```
第一轮(sb2): kettle ← sb2 ──> 部署 ys(单体：仅 mysql + 宝塔 nginx、无 redis) ──> 拆 kettle-sb2 存档 ──> kettle-my ← kettle ──> 部署 my(cloud) ──> 拆 kettle-my-sb2 存档 ──> archive 标签 ──> sb2 运行线终结
第二轮(master，已确认 A): 第一轮已含 sb2 的 kettle ← master（pom/compose 二次复核）──> 部署 ys(单体) ──> kettle-my ← kettle ──> 部署 my(cloud) ──> 取消 8096 /data/cloud
两轮同一套代码：单体/cloud 由 SPRING_PROFILES_ACTIVE=mysql / mysql,cloud 与 compose profiles 切换；前端统一 web/sjsj-vue3-ts 一套产物，ys/my 共用
```
