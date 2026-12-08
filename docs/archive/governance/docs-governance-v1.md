# docs/ 目录治理盘点与整理方案（2026-12-08）

> 性质：**只读盘点**，本文档仅为整理方案，未移动/删除任何文件；待用户确认后执行。
> 盘点范围：`D:/workspace/sjsj/docs` 全部 735 个文件、19 个业务目录。
> 盘点人：许清楚（产品经理）
> 红线：`docs/cloud/migration/*.sql`（46 个数据库升级脚本，含 43/44/45/46）为生产资产，**只能归类、绝不删除**。

---

## 1. 总量与分类统计

| 类别 | 位置 | 文件数 | 说明 |
|---|---|---:|---|
| **临时/草稿类** | `docs/qa/tmp/**`（诊断脚本 33 + playwright node_modules 517） | **550** | 全部被 .gitignore 忽略（第 65 行 `docs/qa/tmp/`），仅存于本地，未入库 |
| **数据库迁移 SQL** | `docs/cloud/migration/`（46 SQL + `07_fields_gen.ps1` + `ref_ajzl_keys.txt`） | **50** | 生产资产，原地保留 |
| QA 交付物 | `docs/qa/screenshots/2026-12-05/`（34 png）+ `docs/qa/*.md`（2） | 36 | UI 整改逐页截图与清单，已入库 |
| 部署运维 | `docs/docker/`（26）+ `docs/deploy/`（3）+ `docs/dist/`（4） | 33 | compose/dockerfile/部署手册/启动脚本 |
| 架构/学习笔记 | `docs/cloud/*.md`（17，01~15 组件笔记 + README + cleanup-plan） | 17 | Spring Cloud 组件学习与实践记录 |
| 构建日志 | `docs/cloud/upgrade/*.log`（23 个 build/smoke/deploy 日志） | **23** | **已被 .gitignore 忽略（第 54 行）但 23 个文件仍在 git 跟踪中**（加入忽略前已提交） |
| 开发辅助 | `docs/api/`（6 .http）+ `docs/idea-run/`（3）+ `docs/pojo.json`（1） | 10 | 接口调试、IDE 运行配置、代码生成配置 |
| 知识/手册 | `docs/kfsc/`（4：开发手册/规范/思维导图/系统参数） | 4 | 长期有效 |
| 数据库笔记 | `docs/db/`（mysql/note.md、oracle/note.md+upscript+SJSJ2_DEV.sql、`笔记.md`） | 6 | 内容互有重叠 |
| 交付文档（散落根目录） | `prd-ui-refresh-2026-12-05.md`、`design-ui-refresh-2026-12-05.md`、`mobile-adaptation-design.md`、`system-architecture-review.md` | 4 | UI 整改 PRD/设计已交付，复盘/适配设计已完成评审 |
| 阶段计划（已完成） | `docs/superpowers/plans+specs/`（2 个 2026-11-12 Spring Cloud 化改造） | 2 | 改造已落地（cloud 笔记与升级日志为证） |
| **合计** | | **735** | |

## 2. 识别出的问题（6 类，约 585 个文件受影响）

1. **临时产物堆积（最严重）**：`docs/qa/tmp/` 下 550 个文件（含整套 playwright `node_modules`、33 个 diag/verify 临时脚本、3 张过程截图）。虽被 gitignore，但污染工作区与 IDE 索引。→ **建议删除**。
2. **git 跟踪与 .gitignore 矛盾**：`docs/cloud/upgrade/` 已列入 .gitignore（第 54 行），但 23 个构建/冒烟/部署日志在忽略生效前已被跟踪，仍在仓库历史中持续占空间。→ 文件**归档**，并从 git 跟踪移除（`git rm --cached`，属整理而非删除内容）。
3. **迁移脚本序号重复**：`39_cjcj_fix.sql` 与 `39_wggl_table_order_reference.sql` 同号；`40_control_types.sql` 与 `40_wggl_op_column_default.sql` 同号。生产脚本可能已按现名执行，**不改名、不重编号**，仅登记索引并约束后续新增编号取全局 max+1。
4. **交付文档散落根目录**：PRD/设计/复盘/适配设计 4 个 md 直接躺在 `docs/` 根，无目录归类，根目录观感"乱"的主因之一。
5. **数据库笔记重叠**：`docs/db/笔记.md`（功能迁移 SQL 片段）与 `docs/db/mysql/note.md`（导出清理）、`oracle/note.md` 三处笔记主题交错，无索引。
6. **已完成阶段文档未归档**：superpowers 计划/设计（2026-11-12 Spring Cloud 改造，已完成）、`git-repo-cleanup-plan.md`（状态"待确认"，需确认是否已执行）仍混在活跃目录。

## 3. 建议的目标目录结构

```
docs/
├── README.md            # 【新增】docs 索引：目录说明 + migration 序号索引 + 文档生命周期
├── prd/                 # 需求文档：prd-<主题>-<yyyymmdd>.md
├── design/              # 架构/设计文档：design-<主题>-<yyyymmdd>.md
├── qa/                  # 测试交付：checklist-*.md / global-test-plan-*.md / screenshots/<yyyymmdd>/
├── knowledge/           # 长期知识：kfsc 开发手册、cloud 组件笔记、db 笔记
├── dev/                 # 开发辅助：api(.http)、pojo.json、idea-run
├── deploy/              # 部署运维：docker/、cloudctl、dist 启动脚本、部署手册
├── cloud/migration/     # 数据库升级 SQL【原地保留，不动】
├── archive/             # 归档区：archive/<yyyy-mm>-<主题>/，只读不改
└── qa/tmp/              # 允许存在但任务结束即清空（已 gitignore）
```

分类规则：能指导"做什么"→ prd/；"怎么做/为什么"→ design/；"测了什么、结果"→ qa/；"长期要查"→ knowledge/；"怎么跑起来"→ deploy/；一次性过程产物 → 临时目录或归档。
命名规范：
- 文档：`<类型前缀>-<主题>-<yyyymmdd>.md`（如 `prd-ui-refresh-2026-12-05.md` ✓）。
- 迁移 SQL：`两位序号_<主题>.sql`，序号全局递增；若同日并行产生同号，后到者用 `_b` 后缀（如 `47b_xxx.sql`），**不回改历史序号**。
- 截图：`qa/screenshots/<yyyymmdd>/NN_<页面>_Nbefore/Nafter.png`（现行方式 ✓ 保留）。

## 4. 逐文件去向清单

### 4.1 保留原地（生产资产 / 低移动收益，共约 130 个文件）

| 路径 | 数量 | 去向 | 理由 |
|---|---:|---|---|
| `docs/cloud/migration/*.sql`（01~46） | 46 | **保留原地** | 生产升级脚本，PRD/设计文档均引用此路径；移动风险 > 收益 |
| `docs/cloud/migration/07_fields_gen.ps1`、`ref_ajzl_keys.txt` | 2 | 保留原地 | SQL 的配套生成脚本/参考数据，随目录保留；在 README 登记索引 |
| `docs/docker/**`、`docs/deploy/**` | 29 | 保留原地（候选并入 `deploy/`，二期） | compose/dockerfile 相对路径互相引用，移动需同步验证部署脚本，建议二期再做 |
| `docs/kfsc/**` | 4 | 保留原地（二期并入 `knowledge/`） | 长期有效手册，移动收益低 |
| `docs/api/**` | 6 | 保留原地（二期并入 `dev/`） | IDEA HTTP Client 按路径索引，避免破坏 |
| `docs/db/mysql/**`、`docs/db/oracle/**` | 5 | 保留原地（二期并入 `knowledge/db/`） | 升级脚本与笔记成对，暂不拆 |
| `docs/idea-run/**` | 3 | 保留原地 | IDE 运行配置，路径敏感 |
| `docs/cloud/*.md`（01~15 + README） | 16 | 保留原地（二期并入 `knowledge/cloud/`） | 编号成体系的学习笔记，互相引用 |
| `docs/qa/screenshots/2026-12-05/**` | 34 | 保留原地 | QA 交付证据，路径已在 checklist 中引用 |

### 4.2 移动归位（本轮核心动作，共 6 个文件）

| 现路径 | 建议去向 | 理由 |
|---|---|---|
| `docs/prd-ui-refresh-2026-12-05.md` | `docs/prd/prd-ui-refresh-2026-12-05.md` | 根目录散落 → 归入 prd/；文件名已合规 |
| `docs/design-ui-refresh-2026-12-05.md` | `docs/design/design-ui-refresh-2026-12-05.md` | 同上 |
| `docs/mobile-adaptation-design.md` | `docs/design/design-mobile-adaptation-20261204.md` | 归入 design/ 并补日期（原文档标注 2026-12-04） |
| `docs/system-architecture-review.md` | `docs/design/design-system-architecture-review-20261208.md` | 归入 design/ 并补日期，消除无日期命名 |
| `docs/pojo.json` | `docs/dev/pojo.json` | 代码生成工具配置，归入 dev/ |
| `docs/db/笔记.md` | `docs/knowledge/db-migration-notes.md` | 与 mysql/oracle 笔记重叠，改语义化命名并加"另见"交叉引用 |

### 4.3 归档（已完成阶段，共 25 个文件）

| 现路径 | 数量 | 建议去向 | 理由 |
|---|---:|---|---|
| `docs/superpowers/plans/2026-11-12-sjsj-springcloud.md` | 1 | `archive/2026-11-springcloud/plans/…` | Spring Cloud 化改造已落地（docs/cloud 笔记、升级日志为证），计划文档使命结束 |
| `docs/superpowers/specs/2026-11-12-…design.md` | 1 | `archive/2026-11-springcloud/specs/…` | 同上；归档后 `docs/superpowers/` 整目录消失 |
| `docs/cloud/upgrade/*.log`（sjsj-build、final-build2、local-*-smoke、deploy.log 等） | 23 | `archive/2026-11-springcloud/upgrade-logs/` | 升级已完成的过程日志，无长期查阅价值；同时执行 `git rm --cached docs/cloud/upgrade/` 使 .gitignore 生效，**瘦身仓库而非删内容** |
| `docs/cloud/git-repo-cleanup-plan.md` | 1 | **暂留原地**，在 README 标记"待确认" | 文档自述"确认后再执行"，需用户先确认清理是否已做；确认后归档 |

### 4.4 建议删除（临时产物，共约 550 个文件）

| 路径 | 数量 | 理由 |
|---|---:|---|
| `docs/qa/tmp/**`（node_modules 517 + diag/verify 脚本 33 + 过程截图 3 等） | 550 | 全部被 .gitignore 忽略、未入库；QA 任务（2026-12-05/12-08）已结束，正式证据已存 `qa/screenshots/`；删除仅影响本地，可随时重装 playwright |

> 删除红线复核：本清单不含任何 `docs/cloud/migration/` 文件、不含任何被 git 跟踪的业务文件；被 git 跟踪且建议移动/归档的 25 个文件均只移动不删除。

### 4.5 新增（2 个文件）

| 路径 | 内容 |
|---|---|
| `docs/README.md` | 目录导航、migration 序号索引（01~46，标注 39/40 重复号与执行顺序）、命名规范、归档生命周期 |
| `docs/archive/README.md` | 归档规则说明（每批归档附日期与原路径清单） |

## 5. 长期规范（写入 docs/README.md 生效）

1. **命名**：文档 `<类型>-<主题>-<yyyymmdd>.md`；迁移 SQL `两位序号_主题.sql`，序号取全局 max+1，并行同日以 `_b` 后缀区分，历史文件不回改。
2. **归档时机**：交付文档在「验收通过 + 进入下一迭代」时移入 `archive/<yyyy-mm>-<主题>/`，归档区只读；每个 PRD/设计在结案时在文首补"状态：已交付/已归档"。
3. **临时产物红线**：`docs/` 下禁止提交 node_modules、构建产物、运行数据；QA 临时脚本只允许放 `docs/qa/tmp/`（已 gitignore），**任务结束必须清空**；构建日志一律不提交（写明结论进 md，日志留本地或归档）。
4. **SQL 纪律**：迁移脚本只新增不重命名；每批升级在 `docs/README.md` 索引中登记"序号/主题/是否已执行"。
5. **索引维护**：新增顶层文档必须在 `docs/README.md` 登记；每次迭代结束由产品经理做一次根目录巡检（本次盘点即首期基线）。

## 6. 执行摘要（供确认）

- 文件总数：**735**；问题文件约 **585**。
- 建议删除：**~550**（全部为 gitignored 的 qa/tmp 临时产物，零仓库风险）。
- 建议归档：**25**（23 个构建日志 + 2 个 superpowers 文档），并顺带完成 `git rm --cached` 仓库瘦身。
- 建议移动归位：**6**（根目录 4 个交付文档 + pojo.json + db 笔记）。
- 原地保留：**~154**（含 50 个生产迁移 SQL、docker/deploy/api/kfsc/db 等，二期待目录成型后再低风险并入）。
- 新增：`docs/README.md` 索引 + archive 说明。

> 确认后执行顺序建议：① 清空 qa/tmp → ② 移动归位 6 文件 → ③ 归档 25 文件 + git rm --cached → ④ 新增 README 索引 → ⑤ 复盘 git-repo-cleanup-plan 是否已执行。
