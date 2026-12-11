# docs/ 目录治理方案（执行版）

> 本文定义 docs/ 的**唯一治理规则**并已按此规则执行一轮（2026-12-11）。
> 旧版方案（`docs-governance-2026-12-08.md`）及其归档副本已删除，历史由 git 回溯。

## 0. 铁律（用户拍板，后续所有 AI / 工程师必须遵守）

1. **不建任何归档目录**：不设 `archive/`、`legacy/`、`old/`、`.bak` 等"暂存历史"目录。过期文档、被覆盖的脚本、过程性材料**直接删除**，git 提交历史就是唯一归档，需要时 `git log --all -- <path>` 取回。最新版本目录里不出现任何"已废弃/旧版/归档"字样。
2. **文件名不含日期**：git 记录时间。统一 `<类型>-<主题>.md`（类型：prd/design/qa/knowledge/dev/deploy/migration）。SQL 用 `序号_主题.sql`，序号只增不复用。
3. **SQL 按库/按用途组织，不硬凑数量**：同一库、同一用途、能按顺序一起执行的合并成一个总脚本（段注释标明用途+来源）；**不同数据库的初始化/升级 SQL 必须各归其位、独立存放**（如 MySQL 与 Oracle 的全量表结构不能合并——它们是完全不同的库和DML语法）。测试数据隔离独立。
4. **QA 只留正式交付证据**：`qa_verify_*` 等 AI 开发过程截图一律删除，只保留 before/after 正式截图和 checklist / plan。
5. **测试垃圾不入库**：`qa/tmp/`（playwright node_modules、诊断脚本）用 .gitignore 忽略，不 commit；磁盘上可留作本地缓存，但不作为交付物。

## 1. 本轮执行结果（2026-12-11）

### 1.1 删除

| 类别 | 数量 | 说明 |
|---|---:|---|
| `cloud/migration/*.sql`（48 个原始） | 48 | 内容已被 `migration/sjsj_config_all.sql` 按最终态重写合并 |
| `migration/legacy/*.sql`（48 个重复副本） | 48 | 上一轮"治理"复制出的冗余副本，与上面 48 个同源，删除 |
| `qa/screenshots/**/qa_verify_*.png` | 24 | AI 开发过程截图，非交付证据 |
| `archive/` 整个目录 | 3 | `docs-governance-v1.md` + 2 篇过期 springcloud 设计稿 |
| 旧版治理方案 `docs-governance-2026-12-08.md` | 1 | 已被本文取代 |

> 所有删除均为 `git rm`，文件可从 git 历史恢复：`git log --all --diff-filter=D --name-only -- <path>`。

### 1.2 SQL 清单（按库/用途独立存放，9 个）

| # | 路径 | 作用 | 来源/备注 |
|---|---|---|---|
| 1 | `migration/sjsj_config_all.sql` | **唯一配置变更执行入口**：UI 整改 12 段按序（DDL→字典→菜单权限→字段→状态→布局→按钮），每段注释标明来源；仅执行一次，段 11 默认注释 | 原 48 个配置 SQL 按最终态重写 |
| 2 | `deploy/docker/mysql/db/sjsj2_dev.sql` | **MySQL 全量建库+种子数据**（11.4MB），docker mysql 镜像初始化用 | 原样保留（部署必需） |
| 3 | `deploy/docker/infra_schema.sql` | Nacos + Seata 基础设施建表（同为 MySQL、cloud 模式依赖） | 合并原 `cloud/nacos/mysql-schema.sql`、`seata/sql/seata-server.sql`、`seata/sql/undo_log.sql`，分节注释 |
| 4 | `dev/db/mysql/init.sql` | **MySQL 建表初始化脚本**（旧版结构参考） | 2026-12-11 从 git 历史恢复（原 `doc/db/mysql/init.sql`，治理迁移时曾丢失） |
| 5 | `dev/db/mysql/kettle_default.sql` | **Kettle 库初始化脚本**（kettle_default 全量表） | 2026-12-11 从 git 历史恢复（原 `doc/db/mysql/kettle_default.sql`） |
| 6 | `dev/db/mysql/upscript.sql` | **MySQL 升级脚本**（sjsj2_zs→sjsj2_dev） | 原样保留（与 Oracle 升级脚本语法不同，不可合并） |
| 7 | `dev/db/oracle/SJSJ2_DEV.sql` | **Oracle 全量表结构**（迁移参考） | 原样保留（不同库，独立存放） |
| 8 | `dev/db/oracle/upscript.sql` | **Oracle 升级脚本**（sjsj1→sjsj） | 原样保留（不同库，独立存放） |
| 9 | `migration/sample_data_TESTONLY.sql` | 示例/测试数据，独立隔离，生产禁止执行 | 原样保留 |

> 2026-12-11 修正：曾误把 #4/#5/#6 合并为 `db_upgrade_ref.sql`，已撤销——MySQL 与 Oracle 是完全不同的库，其初始化/升级 SQL 必须各归其位独立存放。

**合并原则**：不是把原文件首尾拼接（会重演"删了又加、加了又删"的中间态），而是取每个主题的**最终态**重写，并在段注释里标明来源文件号，便于追溯。幂等风险（裸 INSERT / ADD COLUMN）在总脚本段 0 写明"仅执行一次 + 执行前备份 6 张核心表"。

### 1.3 目录结构（执行后）

```
docs/
├── README.md              # 总索引
├── design/                # 设计/交接/需求/测试计划（文档中心，本文在此）
├── dev/                   # 开发资料：api/cloud/db/idea-run/kfsc/使用手册
├── deploy/                # 部署：cloudctl + docker/（唯一 docker 编排目录）+ dist-scripts/
└── migration/             # 配置迁移
└── （无 archive/、legacy/、qa/、knowledge/、prd/ 顶层目录；无日期命名文件）
```

### 1.4 文件名与目录整改（去日期 + 目录收敛，本轮完成）

| 原名/原位置 | 新位置 |
|---|---|
| `prd-ui-refresh-2026-12-05.md` | `design/prd-ui-refresh.md` |
| `design-ui-refresh-2026-12-05.md` | `design/design-ui-refresh.md` |
| `HANDOVER.md`、`design-branch-merge-deploy.md` | 统一收敛到 `design/` |
| `qa/checklist-ui-refresh.md`、`qa/global-test-plan.md` | 收敛到 `design/` |
| `qa/screenshots/ui-refresh/`（10 张）、`qa/README.md` | 已删（AI 过程截图，不入库） |
| `knowledge/cloud/*`、`knowledge/db/*`、`knowledge/kfsc/*` | 收敛到 `dev/` 对应子目录 |
| `docs/docker/`（旧脚本 + 运行时数据 1174 文件） | 已删（职能并入 `deploy/docker/`） |

## 2. 后续新增文件规则

- **文档**：放 `design/`（设计/需求/计划）或 `dev/`（开发资料），文件名不含日期；临时分析写在工作区外，不进 docs/。
- **SQL**：按库/用途独立存放，先对照本文 §1.2 清单；不同库不合并，新增须在清单补登记。
- **截图**：只提交 before/after 正式证据，`qa_verify_*` / 调试截图提交前删除。
- **过期内容**：直接删文件并 commit（message 写明"移除过期 XX，历史可 git 回溯"），不移动到任何归档目录。

## 3. 校验

```powershell
# SQL 清单核对（应等于 §1.2 的 9 个，按库/用途独立）
git ls-files 'docs/**/*.sql'
# 不得存在归档目录 / 日期命名 / 过程截图
git ls-files docs | Where-Object { $_ -match 'archive/|legacy/|20\d\d-\d\d-\d\d|qa_verify_' }
```
