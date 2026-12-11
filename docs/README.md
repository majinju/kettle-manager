# docs/ 目录索引

> 数据大师（sjsj）文档与配置资产总入口。治理规则见 `design/docs-governance.md`。
> **命名规范**：文件名不带日期（历史由 git 记录）。**不设归档目录**：过期内容直接删，git 历史即归档。

## 目录结构（4 个顶层目录）

```
docs/
├── README.md                    本索引
├── design/                      设计 / 交接 / 需求 / 测试计划（文档中心）
│   ├── HANDOVER.md                      项目交接（分支模型 / 两轮流程 / 风险清单）
│   ├── design-branch-merge-deploy.md    分支合并与部署设计
│   ├── design-system-architecture-review.md  全系统复盘与架构改进建议
│   ├── design-ui-refresh.md              UI 整改架构设计与任务分解
│   ├── prd-ui-refresh.md                 UI/UX 质量整改 PRD
│   ├── checklist-ui-refresh.md           UI 整改逐页核对清单 + 回归项
│   ├── global-test-plan.md               全局测试计划
│   └── docs-governance.md                docs 治理规则 + 执行记录（唯一版本）
├── dev/                         开发资料（接口 / 中间件笔记 / 数据库 / 规范 / 手册）
│   ├── api/                      IDEA HTTP Client 接口调试（.http + env.json）
│   ├── cloud/                    Spring Cloud 组件笔记（nacos/sentinel/gateway/seata/kafka/... ）
│   ├── db/                       数据库脚本与笔记（按库独立：mysql/、oracle/）
│   │   ├── mysql/                init.sql / kettle_default.sql / upscript.sql / note.md
│   │   └── oracle/               SJSJ2_DEV.sql / upscript.sql / note.md
│   ├── idea-run/                 IDE 运行配置
│   ├── kfsc/                     开发规范 / 开发手册 / 系统参数 / 思维导图
│   └── 使用手册/                 数据同步配置手册
├── deploy/                      部署运维
│   ├── cloudctl.ps1 / .sh        统一部署入口（本地归集 → 远端启停）
│   ├── docker/                   ★ 唯一 docker 编排目录：单 docker-compose.yml（15 服务 + profiles）
│   │                             + deploy.sh（oneclick/zip/bbqh...）+ 各服务配置模板 + infra_schema.sql
│   └── dist-scripts/             老启动脚本 + 数据同步配置手册（≠ 构建产物 dist/）
└── migration/                   系统配置迁移（详见该目录 README）
    ├── README.md                 执行清单 + 段结构 + 验证清单
    ├── sjsj_config_all.sql       ★ 唯一配置变更执行脚本（12 段，仅一次）
    ├── sample_data_TESTONLY.sql  测试数据（仅测试环境）
    └── ref_ajzl_keys.txt         按键字典参考数据（55 项）
```

## 关键说明

- **docs 只有 `deploy/docker/` 一个 docker 编排目录**（旧的 `docs/docker/` 已删）。主 `docker-compose.yml` 用 profiles 统一纳管全部 15 个服务：基础（mysql/redis/nginx/sjsj）+ cloud 基础设施（nacos/sentinel/seata/skywalking）+ 监控消息（kafka/prometheus/grafana）。用法见 `deploy/docker/部署手册.md` 与 `design/design-branch-merge-deploy.md`。
- **部署入口**：`deploy/cloudctl.ps1`（本地）→ `cloudctl.sh`（远端）；一键部署 `deploy/docker/deploy.sh oneclick [ys|cloud|bundled]`；打包复制到其他内网用 `deploy/docker/deploy.sh zip`。
- **系统配置迁移**：新增环境只执行 `migration/sjsj_config_all.sql`（按段、仅一次），详见 `migration/README.md`。原始 48 个配置 SQL 已合并后删除，git 历史可回溯。
- **SQL 按库/用途独立存放**：同库同用途的合并（配置总脚本、cloud infra），不同库各归其位（`dev/db/mysql/`、`dev/db/oracle/` 分别存放初始化与升级脚本）。清单见 `design/docs-governance.md` §1.2。
- **两类 dist 辨析**：`deploy/dist-scripts/` 是老启动脚本目录；`cloudctl.ps1` 的 `<项目根>/dist` 是构建产物目录，不可混同。

## 长期规范

1. 文件名不带日期；SQL 按库/用途独立存放，新增前先看 `design/docs-governance.md` §1.2。
2. 过期/被覆盖文档直接删除并 commit，不移动到任何归档目录；git 是唯一历史。
3. `docs/` 下禁止提交 node_modules、构建产物、运行数据（mysql data/upload 等）、AI 过程截图。
4. 新增顶层文档必须登记到本索引；每迭代结束做一次根目录巡检，确保只有 design/dev/deploy/migration 四类。
