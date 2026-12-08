# docs/ 目录索引

> 数据大师（sjsj）文档与配置资产总入口。2026-12-08 按 `docs-governance.md` 完成治理整理。
> **命名规范**：工作区文件名不带日期（历史由 git 记录），格式 `<类型>-<主题>.md`。
> **归档时机**：交付验收通过 + 进入下一迭代时，移入 `archive/<主题>/` 只读。

## 目录结构

```
docs/
├── README.md                 本索引
├── docs-governance.md        docs 治理方案（单脚本版，2026-12-08）
├── prd/                      需求文档
│   └── prd-ui-refresh.md                     UI/UX 质量整改 PRD
├── design/                   架构与设计
│   ├── design-ui-refresh.md                  UI 整改架构设计与任务分解
│   ├── design-mobile-adaptation.md           移动端适配设计方案
│   ├── design-system-architecture-review.md  全系统复盘与架构改进建议
│   └── design-branch-merge-deploy.md         分支合并与部署设计
├── qa/                       测试交付
│   ├── checklist-ui-refresh.md               逐页截图核对清单 + 回归项
│   ├── global-test-plan.md                   全局测试计划
│   └── screenshots/ui-refresh/               UI 整改截图 + 索引 README
├── knowledge/                长期知识
│   ├── cloud/                 Spring Cloud 组件笔记 01~15 + README + 仓库清理计划
│   ├── kfsc/                  开发手册 / 开发规范 / 系统参数 / 思维导图
│   └── db/                    mysql / oracle 初始化脚本、升级脚本、笔记
├── dev/                      开发辅助
│   ├── api/                   IDEA HTTP Client 接口调试（.http）
│   ├── idea-run/              IDE 运行配置
│   └── pojo.json              代码生成配置
├── deploy/                   部署运维
│   ├── cloudctl.ps1 / .sh     统一部署入口（本地归集 → 远端启停）
│   ├── docker/                compose / dockerfile / 各组件配置 / 部署手册
│   └── dist-scripts/          老启动脚本 + 数据同步配置手册（≠ 构建产物 dist/）
├── migration/                系统配置迁移（详见该目录 README）
│   ├── README.md              执行清单 + 段结构 + 验证清单
│   ├── sjsj_config_all.sql    ★ 唯一总执行脚本（12 段）
│   ├── sample_data_TESTONLY.sql  测试数据（仅测试环境）
│   └── legacy/                48 个原始 SQL + 配套文件（只读归档）
├── cloud/                    历史遗留（治理保留）
│   ├── migration/             原始 48 个 SQL（与 migration/legacy/ 一致）
│   ├── migration.bak-original/ 执行前完整备份（SHA256 校验一致）
│   └── upgrade/               23 个构建日志（已从 git 跟踪移除，文件保留）
└── archive/                  归档（只读）
    ├── springcloud/           Spring Cloud 化改造计划与设计
    └── governance/            旧版 docs 治理方案
```

## 关键说明

- **系统配置迁移**：新增环境只需执行 `docs/migration/sjsj_config_all.sql`（按段、仅一次），详见 `docs/migration/README.md`。原始 48 个脚本一条未删，保留在 `cloud/migration/` 与 `migration/legacy/`。
- **部署入口**：`docs/deploy/cloudctl.ps1`（本地）→ `cloudctl.sh`（远端）；`AGENTS.md` 引用此路径。
- **两类 dist 辨析**：`docs/deploy/dist-scripts/` 是老启动脚本；`cloudctl.ps1` 的 `<项目根>/dist` 是构建产物目录，两者不可混同。
- **构建日志**：`cloud/upgrade/*.log` 已 `git rm --cached`，文件仍在磁盘，`.gitignore` 已忽略，不再入库。
- **QA 测试垃圾**：原 `qa/tmp/`（551 个 playwright 临时文件，gitignored）已删除；正式证据在 `qa/screenshots/ui-refresh/`。
- **执行中发现**：治理方案里列出的 `design-kettle-cloud-merge-2026-12-08.md` 在执行时已不在目录中（盘点后被其他成员删除/移动），故未改名、未纳入索引；如需恢复请从 git 历史查找。

## 长期规范

1. 文件名 `<类型>-<主题>.md`，不带日期；迁移 SQL 用 `两位序号_主题.sql`，序号取全局 max+1，禁止复用。
2. 交付文档在验收通过 + 下一迭代开始时移入 `archive/<主题>/`，文首标注"状态：已交付/已归档"。
3. `docs/` 下禁止提交 node_modules、构建产物、运行数据；QA 临时脚本放 gitignored 临时目录，任务结束即清；构建日志不入库。
4. 新增顶层文档必须登记到本索引；每迭代结束做一次根目录巡检。
