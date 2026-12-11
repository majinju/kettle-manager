# docs/ 目录索引

> 数据大师（sjsj）文档与配置资产总入口。治理规则见 `docs-governance.md`（2026-12-11 执行版）。
> **命名规范**：文件名不带日期（历史由 git 记录），格式 `<类型>-<主题>.md`。
> **不设归档目录**：过期文档/被覆盖脚本直接删除，git 历史即归档；本目录不出现 `archive/`、`legacy/`、`.bak`。

## 目录结构

```
docs/
├── README.md                 本索引
├── docs-governance.md        docs 治理规则 + 执行记录（唯一版本）
├── HANDOVER.md               项目交接（分支模型 / 两轮流程 / 风险清单）
├── design-branch-merge-deploy.md  分支合并与部署设计
├── prd/                      需求文档
│   └── prd-ui-refresh.md                     UI/UX 质量整改 PRD
├── design/                   架构与设计
│   ├── design-ui-refresh.md                  UI 整改架构设计与任务分解
│   ├── design-mobile-adaptation.md           移动端适配设计方案
│   └── design-system-architecture-review.md  全系统复盘与架构改进建议
├── qa/                       测试交付（只留正式证据，无过程截图）
│   ├── checklist-ui-refresh.md               逐页截图核对清单 + 回归项
│   ├── global-test-plan.md                   全局测试计划
│   └── screenshots/ui-refresh/               UI 整改 before/after 截图
├── knowledge/                长期知识
│   ├── cloud/                 Spring Cloud 组件笔记 + 仓库清理计划
│   ├── kfsc/                  开发手册 / 开发规范 / 系统参数
│   └── db/                    mysql/（升级脚本）、oracle/（表结构+升级脚本），按库独立存放
├── dev/                      开发辅助
│   ├── api/                   IDEA HTTP Client 接口调试（.http）
│   ├── idea-run/              IDE 运行配置
│   └── pojo.json              代码生成配置
├── deploy/                   部署运维
│   ├── cloudctl.ps1 / .sh     统一部署入口（本地归集 → 远端启停）
│   ├── docker/                compose / dockerfile / 部署手册 / infra_schema.sql
│   └── dist-scripts/          老启动脚本 + 数据同步配置手册（≠ 构建产物 dist/）
└── migration/                系统配置迁移（详见该目录 README）
    ├── README.md              执行清单 + 段结构 + 验证清单
    ├── sjsj_config_all.sql    ★ 唯一配置变更执行脚本（12 段，仅一次）
    ├── sample_data_TESTONLY.sql  测试数据（仅测试环境）
    └── ref_ajzl_keys.txt      按键字典参考数据（55 项）
```

## 关键说明

- **系统配置迁移**：新增环境只执行 `docs/migration/sjsj_config_all.sql`（按段、仅一次），详见 `docs/migration/README.md`。原始 48 个 SQL 已合并后删除，历史可 `git log --all --diff-filter=D -- docs/cloud/migration/` 回溯。
- **SQL 按库/用途独立存放**：同库同用途的合并（如配置总脚本、cloud infra），不同库的初始化/升级 SQL 各归其位（MySQL 与 Oracle 不可合并）；清单见 `design/docs-governance.md` §1.2。
- **部署入口**：`docs/deploy/cloudctl.ps1`（本地）→ `cloudctl.sh`（远端）；一键部署用 `docs/deploy/docker/deploy.sh oneclick [ys|cloud|bundled]`。
- **两类 dist 辨析**：`docs/deploy/dist-scripts/` 是老启动脚本；`cloudctl.ps1` 的 `<项目根>/dist` 是构建产物目录，不可混同。
- **QA 截图**：只保留 before/after 正式证据；`qa_verify_*` 过程截图已删除。

## 长期规范

1. 文件名 `<类型>-<主题>.md`，不带日期；SQL 按库/用途独立存放，同库同用途才合并，新增前先看 §1.2 清单。
2. 过期/被覆盖文档直接删除并 commit，不移动到任何归档目录；git 是唯一历史。
3. `docs/` 下禁止提交 node_modules、构建产物、运行数据、AI 过程截图；QA 临时脚本放 gitignored 目录，任务结束即清。
4. 新增顶层文档必须登记到本索引；每迭代结束做一次根目录巡检。
