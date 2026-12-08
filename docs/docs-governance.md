# docs/ 目录治理方案（最终版）

> 本文取代旧版 `docs-governance-2026-12-08.md`（后者将归档为 `archive/governance/docs-governance-v1.md`）。
> 性质：**方案稿，未执行**。本文中的所有移动/重命名/删除/合并动作，均待用户确认后再执行。
> 红线：
> 1. `docs/cloud/migration/` 下的生产配置 SQL **在方案确认前一条都不删**；本文只出清单与合并稿设计，"可归档"指移入 `migration/legacy/` 只读保留，**不是删除**。
> 2. 23 个构建日志**文件保留**，仅从 git 跟踪移除。
> 3. 只删 550 个 gitignored 的 `docs/qa/tmp/` 测试垃圾。

---

## 1. 现状总量（盘点基线）

| 项 | 数值 |
|---|---:|
| `docs/` 文件总数 | **737**（其中 550 为 gitignored 测试垃圾） |
| git 实际跟踪文件 | **185** |
| 有效文档/脚本/资产（除测试垃圾） | **187** |
| 迁移 SQL | **48 个 .sql，254KB**（+ `07_fields_gen.ps1`、`ref_ajzl_keys.txt`） |
| 构建日志 | 23 个（936KB，`.gitignore:54` 已忽略但仍在 git 跟踪中） |
| QA 截图 | 34 张（10 张正式 before/after + 24 张 `qa_verify_*` 过程截图） |

问题文件约 **585 个**，根因集中在三处：`qa/tmp` 测试垃圾、48 个扁平编号 SQL 无索引、交付文档按日期命名且散落根目录。

---

## 2. 含日期命名清单与改名表

**原则**：工作区只保留最新，历史由 git 记录。文件名一律 `<类型>-<主题>.md`，不带日期；归档目录按主题命名，归档日期写入 `archive/README.md`。

| 现路径（含日期） | 新路径 | 动作 |
|---|---|---|
| `docs/prd-ui-refresh-2026-12-05.md` | `docs/prd/prd-ui-refresh.md` | 移动+改名 |
| `docs/design-ui-refresh-2026-12-05.md` | `docs/design/design-ui-refresh.md` | 移动+改名 |
| `docs/design-kettle-cloud-merge-2026-12-08.md` | `docs/design/design-kettle-cloud-merge.md` | 移动+改名 |
| `docs/mobile-adaptation-design.md` | `docs/design/design-mobile-adaptation.md` | 移动+规范前缀 |
| `docs/system-architecture-review.md` | `docs/design/design-system-architecture-review.md` | 移动+规范前缀 |
| `docs/qa/checklist-ui-refresh-2026-12-05.md` | `docs/qa/checklist-ui-refresh.md` | 改名（原地） |
| `docs/qa/global-test-plan-2026-12-08.md` | `docs/qa/global-test-plan.md` | 改名（原地） |
| `docs/qa/screenshots/2026-12-05/`（**目录**含日期） | `docs/qa/screenshots/ui-refresh/` | 目录改名 |
| `docs/superpowers/plans/2026-11-12-sjsj-springcloud.md` | `docs/archive/springcloud/plan-sjsj-springcloud.md` | 归档+改名 |
| `docs/superpowers/specs/2026-11-12-sjsj-springcloud-design.md` | `docs/archive/springcloud/design-sjsj-springcloud.md` | 归档+改名 |
| `docs/docs-governance-2026-12-08.md`（旧版方案） | `docs/archive/governance/docs-governance-v1.md` | 归档+改名 |

截图文件名（`01_定制首页_2after.png` 等）本身不含日期，**不改名**，仅随目录移动到 `screenshots/ui-refresh/`。

---

## 3. 九个互引用目录：重新评估与彻底整理

上版把 9 个目录列为"二期"，用户要求这次做彻底。已重新逐个核对其引用关系，结论是**全部可在本轮安全移动**，前提是按下表同步改相对路径。

### 3.1 引用关系实测

| 目录 | 被谁引用 / 引用了谁 | 引用形式 |
|---|---|---|
| `docker/` | `cloudctl.ps1:68-70` → `docs\docker\{cloud,monitor,seata}`；`docker/dev.sh:15-17` → `../db/mysql/*`、`:27` → `../dist/**`；`docker/deploy.sh` 仅同目录 compose | 相对/项目根绝对文本 |
| `api/` | `kfsc/开发规范.md:141,178` → `../api/字典操作.http`、`../api/文件操作.http` | 相对路径（md 链接） |
| `kfsc/` | `cloud/14-nocobase-v2-migration.md:61` → `docs/kfsc/开发规范.md` | 项目根绝对文本 |
| `db/` | `docker/dev.sh:15-17` → `../db/mysql/upscript.sql` 等（其中 `sjsj2_dev.sql` **实为失效引用**：mysql/ 下只有 `note.md`、`upscript.sql`） | 相对路径 |
| `idea-run/` | 无外部引用 | — |
| `cloud/`(笔记) | `14-nocobase-v2-migration.md:9,61,97` → `docs/cloud/migration/`、`ref_ajzl_keys.txt`；`README.md:167` 有目录树文本 | 项目根绝对文本 |
| `dist/` | `docker/dev.sh:27` → `../dist/**`；`cloud/git-repo-cleanup-plan.md:12` → `docs/dist/lib`（历史大目录，已不存在） | 相对/绝对文本 |
| `deploy/` | `AGENTS.md` → `sjsj/docs/deploy/cloudctl.ps1`；`system-architecture-review.md:38`、`mobile-adaptation-design.md:365` → `docs/deploy/cloudctl.ps1` | 项目根绝对文本 |
| `qa/screenshots/` | `prd-ui-refresh:272`、`checklist:5`、`design-ui-refresh:151,496` → `docs/qa/screenshots/2026-12-05/` | 项目根绝对文本 |

**重要辨析**：`docs/dist/`（老启动脚本+使用手册）与 `cloudctl.ps1:56` 的 `$Dist = <项目根>/dist`（构建产物目录）**不是同一个目录**，绝不可合并，否则部署脚本会归集错产物。

### 3.2 完整移动与路径修正方案

目标结构：

```
docs/
├── README.md                      # 新增：总索引 + 命名规范 + 归档生命周期
├── docs-governance.md             # 本文
├── prd/                           # PRD
├── design/                        # 架构/设计/复盘
├── qa/                            # 测试交付（checklist、plan、screenshots/ui-refresh/）
├── knowledge/
│   ├── cloud/                     # 原 docs/cloud/*.md（16 篇笔记，不含 migration/upgrade）
│   ├── kfsc/                      # 原 docs/kfsc/
│   └── db/                        # 原 docs/db/
├── dev/
│   ├── api/                       # 原 docs/api/
│   ├── idea-run/                  # 原 docs/idea-run/
│   └── pojo.json                  # 原 docs/pojo.json
├── deploy/
│   ├── cloudctl.ps1 / cloudctl.sh # 原 docs/deploy/（原地不动）
│   ├── docker/                    # 原 docs/docker/
│   └── dist-scripts/              # 原 docs/dist/（改名强调"脚本"而非构建产物）
├── migration/                     # 合并后的 SQL（见第 4 节）
└── archive/                       # 归档（只读）
```

逐目录移动 + 引用修正清单：

| 原目录 | 新目录 | 移动后必须修正的引用 |
|---|---|---|
| `docs/cloud/*.md` | `docs/knowledge/cloud/` | `14-nocobase…md`：③处 `docs/cloud/migration/` → `docs/migration/`；`docs/kfsc/开发规范.md` → `docs/knowledge/kfsc/开发规范.md`；`docs/cloud/migration/ref_ajzl_keys.txt` → `docs/migration/legacy/ref_ajzl_keys.txt`；`README.md:167` 目录树文本重画 |
| `docs/kfsc/` | `docs/knowledge/kfsc/` | `开发规范.md:141` `../api/…` → `../../dev/api/…`；`:178` 同理 |
| `docs/db/` | `docs/knowledge/db/` | `docker/dev.sh` 引用改为 `../../knowledge/db/mysql/upscript.sql`；`sjsj2_dev.sql` 失效引用改为实际存在的 `SJSJ2_DEV.sql`（oracle/）或删除该行 |
| `docs/api/` | `docs/dev/api/` | 被引用方见上两行；`http-client.env.json` 内部无路径依赖 |
| `docs/idea-run/` | `docs/dev/idea-run/` | 无外部引用，直接移动 |
| `docs/pojo.json` | `docs/dev/pojo.json` | `design-kettle-cloud-merge:66` 提及路径，改为 `docs/dev/pojo.json` |
| `docs/docker/` | `docs/deploy/docker/` | `cloudctl.ps1:68-70` `docs\docker\…` → `docs\deploy\docker\…`（`$PSScriptRoot/../..` 项目根不变，ps1 留在 docs/deploy/）；`dev.sh` 内 `../db`、`../dist` 按 3.1 修正；compose 内部均为同目录相对引用，随目录整体移动不失效 |
| `docs/dist/` | `docs/deploy/dist-scripts/` | `dev.sh:27` `../dist/**` → `../dist-scripts/**`；`git-repo-cleanup-plan` 的 `docs/dist/lib` 是历史路径，归档文中注明"已不存在" |
| `docs/deploy/`(ps1/sh) | 保持原地 | `AGENTS.md`、`design-*` 两处引用不变；仅 ps1 内部指向 docker 的 3 行改 |
| `docs/qa/screenshots/2026-12-05/` | `docs/qa/screenshots/ui-refresh/` | `prd-ui-refresh`、`checklist`、`design-ui-refresh` 共 4 处路径改为 `docs/qa/screenshots/ui-refresh/` |

移动后校验（执行阶段做）：`grep -rn "docs/cloud/migration\|docs/kfsc\|docs/dist\|docs/qa/screenshots/2026\|../api/\|../db/" docs AGENTS.md` 应无残留旧路径；`cloudctl.ps1 -Action stage` 干跑确认归集目录正确。

---

## 4. 48 个迁移 SQL：逐个核实 + 合并方案

### 4.1 定性

这 48 个脚本**不是建表脚本**，是 12-03～12-08 UI 整改期间"每个页面/功能一条"的**系统配置数据变更脚本**：操作 `sys_sjgl_sjdx/sjzd/dzd/tyzd`（对象、字段、按钮、字典、列宽）与 `sys_qx_qxxx/jsqxgl`（菜单、权限），夹杂 4 处 DDL 和 1 处测试数据导入。它们按时间线性叠加，**大量脚本被后续脚本覆盖**，但没有任何索引说明，导致"50 个文件感觉不靠谱"。

### 4.2 逐个核实清单

图例：**有效**＝当前最终态仍依赖；**已覆盖**＝效果已被后续脚本取代；**一次性**＝只在特定场景执行一次；**条件**＝默认不执行。

> 注：状态列中的"→NN"是上版 11 脚本草案的归属编号，本版已改为单脚本，其归属以 **4.3 分段表**为准（如原"→03 菜单权限"现为段 4、原"→05 状态"现为段 6、原"→07 按钮"现为段 8）；本表核心信息（用途/依赖/被覆盖关系）不变。

| # | 文件 | 用途（实测） | 依赖 | 被谁覆盖 | 状态 |
|---|---|---|---|---|---|
| 1 | `01_action.sql` | WGGL 对象 ljq 拦截器 + qxpz 三个动作按钮 + 菜单项 | 03 菜单 | control 按钮被 30/32；collect 被 39_cjcj | 部分有效→拆入 03+07 |
| 2 | `02_action_grant.sql` | 物联网菜单授权给两管理员角色 | 03 菜单 | — | 有效→03 |
| 3 | `03_menu.sql` | 建"物联网管理/系统管理/数据接入"三个二级菜单 | WLWGL 根菜单 | 04 改父级 | 有效（**不幂等**，裸 INSERT）→03 |
| 4 | `04_menu_parent.sql` | 修正 6 个菜单的父级 | 03 | — | 有效→03 |
| 5 | `05_dict.sql` | 注册 WLWGL_ZT/WLWGL_YWLX 字典类别+项、字段绑定 | — | ZT 项被 12/19/21 覆盖 | 部分有效→02+05 |
| 6 | `06_dict_more.sql` | 给 WLWGL_ZT 加 停用/离线/故障 | 05 | **被 21 删除** | 已覆盖→legacy |
| 7 | `07_fields.sql` | 175 行：WGGL 字段初始配置（名称/显示/控件/字典） | 05/10 字典 | 基础脚本，未被整体覆盖 | 有效→04 |
| 8 | `08_copy_sample_data.sql` | 从 wlwglpt 库导入 1000 条**测试数据** | 外部库 | — | 一次性/仅测试→隔离 `sample_data_TESTONLY.sql` |
| 9 | `09_field_order.sql` | WGGL 列顺序 V2 | 07 | **被 36→39_wggl 覆盖** | 已覆盖→legacy |
| 10 | `10_assoc_dict.sql` | 关联字典 WLWGL_XQ/WLWGL_CZFS + 字段绑定 | 业务表 | — | 有效→02+04 |
| 11 | `11_row_buttons.sql` | 行内操作列按钮基础配置（WGGL/CJCJ） | 01 | 27/29/39_cjcj 修正 | 有效→07 |
| 12 | `12_status_switch.sql` | 状态字典 true/false、zt 改 `$switch` | 05 | **被 17→19 覆盖** | 已覆盖→legacy |
| 13 | `13_fix_button_config.sql` | dzd.mc 必须存纯 JSON（Conf.getVal 读 mc） | 11 | — | 有效（关键坑）→07 |
| 14 | `14_op_column_first.sql` | 操作列排首列 px=1 | 11 | **被 40_wggl 删除 px** | 已覆盖→legacy |
| 15 | `15_status_display.sql` | SYS_COMMON_LJPD 加 true=✓/false=空 | 12 | **被 17 删、20 恢复为 是/否** | 已覆盖→legacy |
| 16 | `16_add_fzjl_auth.sql` | 补 fzjl 复制按钮权限+授权 | 01/11 | — | 有效→03 |
| 17 | `17_fix_status_control.sql` | zt 改 `$checkbox`、字典 mc 改 是/否 | 12/15 | **被 19 改为 $select** | 已覆盖→legacy |
| 18 | `18_field_widths.sql` | WGGL 列宽 | 07 | **被 33/39_wggl 覆盖** | 已覆盖→legacy |
| 19 | `19_status_final.sql` | zt 改 `$select` + WLWGL_ZT（**最终态**） | 17 | — | 有效→05 |
| 20 | `20_restore_ljpd.sql` | 恢复 LJPD true/false（否则 dictCache 空报错） | 15/17 | — | 有效→05 |
| 21 | `21_clean_status_dict.sql` | 删 WLWGL_ZT 的 2/3/4（**最终态**） | 06 | — | 有效→05 |
| 22 | `22_field_mapping.sql` | 创建人/设备型号/控制解析方式中文映射 | 10 | — | 有效→04 |
| 23 | `23_control_dialog.sql` | 建 WLWGL_KZ 对象+字段、control→该对象 | 07 | **被 30/32 取代（方案废弃）** | 已覆盖→legacy |
| 24 | `24_control_exec_button.sql` | WLWGL_KZ 的 myKzan 执行按钮 | 23 | 随 23 废弃 | 已覆盖→legacy |
| 25 | `25_control_auth.sql` | WLWGL_KZ 对象权限 | 23 | 随 23 废弃 | 已覆盖→legacy |
| 26 | `26_control_fix.sql` | myKzan btns 改数组 | 24 | 随 23 废弃 | 已覆盖→legacy |
| 27 | `27_row_btn_fix.sql` | 行内按钮 sfxyxzjl=0 | 11 | — | 有效→07 |
| 28 | `28_fix_creator.sql` | 6 张业务表 created_by_id 改 varchar(64)+回填 | 08 | — | 有效（DDL，一次性）→01 |
| 29 | `29_fix_detail_buttons.sql` | 详情/编辑按钮去掉 dxjcxx 重载（否则表单空） | 11 | — | 有效→07 |
| 30 | `30_control_page.sql` | control 改 newTab #/wlwgl/control，建 WLWGL_CONTROL 菜单 | 23 | **被 32 取代** | 已覆盖→legacy |
| 31 | `31_control_auth.sql` | WLWGL_CONTROL 菜单授权 | 30 | 随 30 废弃 | 已覆盖→legacy（待确认） |
| 32 | `32_control_tcck.sql` | control 改 tcck + `dz=/wlwgl/control`（**与当前前端代码一致，最终态**） | 30 | — | 有效→07 |
| 33 | `33_full_align.sql` | 单位表+55 按键字典+单位字典+列顺序+列宽 | — | 列顺序/列宽被 39_wggl 覆盖 | 拆分有效部分→01+02+06 |
| 34 | `34_ycsb_assoc.sql` | YCSB 加 5 列 + 回填 + 字段配置 | 业务表 | — | 有效（DDL，**不幂等**）→01+08 |
| 35 | `35_ycsb_columns.sql` | YCSB 冗余列显示 lbzs=1 | 34 | **被 38 部分改回 0** | 已覆盖→legacy |
| 36 | `36_wggl_reference_order.sql` | 列顺序，myLbcz=5000 | 07 | **被 39_wggl 覆盖** | 已覆盖→legacy |
| 37 | `37_edit_mode_permissions.sql` | 补 qxbj/plbc 权限 | 01 | — | 有效→03 |
| 38 | `38_ycsb_align.sql` | YCSB 最终列顺序/显示（**最终态**） | 34/35 | — | 有效→08 |
| 39a | `39_cjcj_fix.sql` | 采集页移除 collect 按钮+详情修复 | 11 | — | 有效→07 |
| 39b | `39_wggl_table_order_reference.sql` | WGGL 列顺序**最终态**（myLbcz=1、隐藏 myLbxh） | 36 | — | 有效→06 |
| 40a | `40_control_types.sql` | bz→textarea、xgtp 附件列 | 07 | — | 有效→01（DDL）+04 |
| 40b | `40_wggl_op_column_default.sql` | 删 myLbcz.px（恢复默认末列）+宽 300 | 14/39b | 被 41 加宽 | 有效→06 |
| 41 | `41_wggl_op_fixed_right.sql` | myLbcz fixed=right、width=320（**最终态**） | 40b | — | 有效→06 |
| 42 | `42_longtext_field_controls.sql` | sbsj→jsoneditor、dtpzcs→textarea 占整行 | 07 | — | 有效→04 |
| 43 | `43_xhaj_model_keys.sql` | XHAJ 建表+字典+对象+字段+菜单+授权+样例 | 10/33 | — | 有效→09 |
| 44 | `44_xhaj_layout.sql` | XHAJ 列宽/占行/折叠/多选（幂等） | 43 | — | 有效→09 |
| 45 | `45_xhaj_crud_permissions.sql` | XHAJ 5 子权限+授权+按钮（含已修复的 sfxyxzjl=FALSE） | 43 | — | 有效→09 |
| 46 | `46_notice_auth_patch.sql` | 通知鉴权兜底模板，全文注释 | — | — | 条件→10 |

**统计**：仍有效 33 个（含 2 个需拆分）、已被覆盖 15 个、条件执行 1 个（46 归在"有效/条件"里，合计 48）。

### 4.3 合并方案：48 → 1 个总执行脚本 + README + legacy 只读区

> 按用户追加要求调整："最好合并为一个，按顺序执行不就行了？"——因此不再拆成 11 个脚本，改为**一个总脚本、按执行顺序排列、注释分段标明用途与来源文件**，配一个 README 执行清单。

**核心原则：合并 = 取每个主题的"最终态"重写，绝不是把原文件首尾拼接。** 例如状态字段若把 05→06→12→15→17→19→20→21 顺序拼接，会重演"删了又加、加了又删"的中间错误态；合并稿只写最终态（`WLWGL_ZT: true=是/false=否`，`SYS_COMMON_LJPD: true=是/false=否`，`zt: $select + WLWGL_ZT`）。

```
docs/migration/
├── README.md                     # 执行清单：整体用途/执行方式/各段索引+来源/幂等与验证 SQL/回滚
├── sjsj_config_all.sql           # 唯一总执行脚本，按下方段序排列，每段注释标明用途+来源文件
├── legacy/                       # 48 个原 SQL 原样 + 07_fields_gen.ps1 + ref_ajzl_keys.txt，只读，供追溯
│                                 #   （15 个"已覆盖"脚本只在此只读保留，不进主执行文件）
└── sample_data_TESTONLY.sql      # 08 测试数据，独立隔离、不进主脚本；标注"仅测试环境，生产禁止执行"
```

**`sjsj_config_all.sql` 的分段结构**（每段用 `-- ============ 段 N：<名称>（来源：<原文件号>）============` 注释分隔；只含 33 个有效脚本的最终态，**15 个已覆盖脚本不进入此文件**）：

| 段 | 名称 | 来源原文件（写入时逐段注释） |
|---|---|---|
| 0 | 幂等守卫与执行前置说明 | 全局（见 4.4，含 03/08/34 处理） |
| 1 | 环境校验 SELECT | 新增（库名/MySQL 版本/6 张核心表存在性） |
| 2 | DDL 一次性 | 28、33（建单位表）、34（加列）、40a（xgtp 动态 ALTER）、43（建表） |
| 3 | 字典种子 | 05（YWLX 部分）、10、22（字典）、33（单位/55 按键）、43（字典） |
| 4 | 菜单与权限 | 01（菜单）、02、03、04、16、25、31（待确认）、37、45（权限） |
| 5 | 字段基础 | 07、10（字段绑定）、22（字段映射）、40a（字段）、42 |
| 6 | 状态字段最终态 | 05/06/12/15/17/19/20/21 合并重写 |
| 7 | 列顺序/列宽最终态 | 09、18、33（后半）、36、39b、40b、41、44 |
| 8 | 按钮与控制最终态 | 01（按钮）、11、13、27、29、39a、32（弃 23-26/30） |
| 9 | 用传上报最终态 | 34（后半）、35、38 |
| 10 | 型号按键 | 43、44、45（`sfxyxzjl=FALSE` 最新版） |
| 11 | 通知兜底 | 46 原文，默认整段注释、仅 403 时手工放开 |

分段注释示例（写文件时用此格式，正文为真实 SQL）：
`-- ============ 段 6：状态字段最终态（来源：05/06/12/15/17/19/20/21.sql）============`

### 4.4 幂等性与执行顺序（风险最大的部分）

**幂等性分级**（合并稿必须逐句标注）：

| 级别 | 判定 | 涉及脚本 |
|---|---|---|
| A 幂等 | `INSERT … WHERE NOT EXISTS` / `INSERT IGNORE` / `ON DUPLICATE KEY` / `UPDATE` / `JSON_SET` | 02,04,05,06,10,11,13,16,19,20,21,22,27,29,32,37,38,39a,39b,40b,41,42,43,44,45,46 |
| B 不幂等 | 裸 `INSERT … SELECT` 无去重、裸 `ALTER TABLE ADD COLUMN` | **03_menu**（重跑重复菜单）、**08_copy_sample_data**（主键冲突）、**34_ycsb_assoc**（加列报错） |

**合并为单文件后的幂等风险（关键）**：单文件意味着执行者可能整份重跑，B 类语句重跑必出错。三重防护，缺一不可：

1. **段 0 幂等守卫头部**：在 `sjsj_config_all.sql` 开头写明"本脚本设计为**仅执行一次**；如需重复执行，必须先备份 6 张核心配置表，或将库重置到执行前状态"。
2. **SQL 级守卫**：03 的菜单 INSERT 补 `WHERE NOT EXISTS`、34 的加列补 `information_schema.COLUMNS` 判定（参考 40a 的动态 ALTER 写法），使其即便重跑也不报"重复键/列已存在"。
3. **隔离**：08 测试数据移到 `sample_data_TESTONLY.sql`，不进主脚本，标注"仅测试环境、生产禁止执行"。

**正确执行顺序**（单文件内段序即执行顺序，依赖不可颠倒）：

```
段 0 幂等守卫与前置 → 段 1 环境校验
 → 段 2 DDL（表/列先存在）
 → 段 3 字典种子（字段配置引用字典）
 → 段 4 菜单与权限（按钮授权引用菜单）
 → 段 5 字段基础 → 段 6 状态 → 段 7 布局（顺序/列宽最后落地，避免被中间态覆盖）
 → 段 8 按钮与控制
 → 段 9 用传上报（依赖段 2 加列）
 → 段 10 型号按键（依赖段 2 建表 + 段 4 授权）
 → 段 11 通知兜底（默认注释，仅 403 时手工放开）
```

**生产风险与必做防护**：

1. 这些脚本直接改 `sys_sjgl_sjdx/sjzd/dzd/tyzd`、`sys_qx_qxxx/jsqxgl` 六张核心配置表，改错会影响全系统菜单与列表渲染。**执行前必须备份这 6 张表**（`CREATE TABLE …_bak AS SELECT * FROM …`）。
2. **必须在测试库全量跑一遍**并做页面烟测（网关管理/型号按键/用传上报/控制弹窗/移动首页），确认无 403、无空表单、列顺序正确，再上生产。
3. MySQL 版本差异：44 号脚本注释明确记录本环境 MySQL 8.0.43 的 `JSON_SET` 无法一次创建多级父节点，必须用 `JSON_MERGE_PATCH` 深合并。合并稿统一采用深合并写法。
4. 缓存：配置变更后需重启 `sjsj-cloud` 或清字典缓存，否则页面读旧配置（46 注释与既有排障记录均提到）。
5. **合并稿不删原文**：legacy/ 完整保留 48 个原文件，任何"已覆盖"判断都可回溯；若单脚本在生产出问题，可回滚到原始脚本序列（按原文件名序号顺序执行）。
6. 合并稿只改"脚本组织与幂等守卫"，**不改业务语义**：`45` 的 `sfxyxzjl=FALSE`（已修复的缺陷）、`32` 的 `dz=/wlwgl/control`（当前前端渲染依据）等关键值必须原样保留。
7. **单文件执行注意**：建议用客户端"单语句逐条执行"或分段执行，避免整份一次性提交；段 11 默认注释不可随其它段一起放开；执行前后各做一次 6 张表的行数/关键字段快照比对。

### 4.5 39_/40_ 编号撞车的说明与规范化

经逐文件核对，**不是版本冲突，是同一天两个独立主题取了同一个序号**：

- `39_cjcj_fix.sql`（数据采集按钮修复）与 `39_wggl_table_order_reference.sql`（网关列表列顺序）——12-03 两个不同页面各写各的，都取了 39。
- `40_control_types.sql`（网关字段控件类型）与 `40_wggl_op_column_default.sql`（操作列排序）——同为 12-03 两个主题，都取了 40。
- 证据：四者操作的表/字段主题完全不同，文件中无互相覆盖声明，也无"第 2 版"语义。

规范化处理（不改动历史执行语义）：

1. 合并为单脚本后，两者按主题归入不同段（39_cjcj_fix → 段 8 按钮，39_wggl → 段 7 列宽顺序，40_control_types → 段 2+段 5，40_wggl → 段 7），**按段排列即自动消解撞车**，新体系里不再有 39/40 并列。
2. legacy/ 原文件名**一字不改**保留，`migration/README.md` 索引中明确标注："39 与 40 各有两个文件，主题不同，非版本关系；历史执行时按文件修改时间先后执行即可"。
3. 今后新增脚本用 `两位序号_主题.sql`，序号从当前最大值往后取，禁止复用。

---

## 5. 保留原地（不移动）

| 路径 | 内容 | 理由 |
|---|---|---|
| `docs/deploy/cloudctl.ps1`、`cloudctl.sh` | 部署入口 | 原地不动仅改内部 3 行 docker 路径；`AGENTS.md` 已引用该路径 |
| `docs/cloud/upgrade/*.log` 23 个 | 构建日志 | 文件保留（移到 `archive/springcloud/upgrade-logs/` 可选），**`git rm --cached` 移出跟踪**，使 `.gitignore:54` 生效 |
| `docs/cloud/git-repo-cleanup-plan.md` | 仓库瘦身计划 | 自述"待确认"，暂留 `knowledge/cloud/`，确认清理已执行后再归档；文内历史大目录路径注明"已不存在" |

---

## 6. 建议删除（仅一项）

`docs/qa/tmp/**` 共 **550 个文件**（playwright node_modules 517 + 诊断脚本 33），16MB，全部被 `.gitignore:65` 忽略、未入库，正式证据已在 `qa/screenshots/`。删除只影响本地，可 `npm i playwright` 复原。**不含任何 git 跟踪文件，不含任何 SQL。**

顺带指出两处**失效引用**（执行阶段修正）：`checklist-ui-refresh.md` 提到 `06_新增修复_2after.png`，但 34 张截图中无此文件（实际为 `qa_verify_*` 中的一张，需补命名）；`design-ui-refresh` 提到 `screenshots/2026-12-05/README.md` 索引文件也不存在，需在 `screenshots/ui-refresh/` 补一个 README 索引或删该引用。

---

## 7. 执行摘要与顺序

| 动作 | 数量 |
|---|---:|
| 文件总数 | 737 |
| 建议删除 | **550**（qa/tmp 测试垃圾，gitignored） |
| 移出 git 跟踪（文件保留） | **23**（构建日志） |
| SQL 合并 | **48 → 1 个总执行脚本 `sjsj_config_all.sql`（分段注释标来源）+ 1 README + 1 legacy 只读区 + 1 测试数据隔离文件** |
| SQL 归档（非删除，移入 legacy） | 15 个"已覆盖"脚本 + 2 个配套文件 |
| 文档改名（去日期） | 11 个文件 + 1 个目录 |
| 目录彻底整理 | 9 个（全部本轮完成，含相对路径修正） |

建议执行顺序：
1. 删 `qa/tmp/`（550）；
2. 建目标目录，按第 2/3 节移动+改名+修路径；
3. 备份 6 张配置表 → 测试库验证合并稿 → 上生产；
4. `git rm --cached docs/cloud/upgrade/`（日志留盘）；
5. 写 `docs/README.md`（总索引 + migration 索引含 39/40 说明 + 命名规范 + 归档时机）与 `archive/README.md`；
6. 全仓 grep 校验无旧路径残留。
