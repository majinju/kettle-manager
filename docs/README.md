# docs/ 文档索引

> 数据大师（sjsj）文档总入口。本文件只做导航，具体设计与测试内容在下面两个合并文档中（均为 git 原文全量合并，未摘要删减）。
> 治理规则见 [`系统架构文档.md`](系统架构文档.md) 第六章；历史原文可 `git log --all -- docs/design/` 回溯。

## 文档导航

| 文档 | 内容 | 何时看 |
|---|---|---|
| [`系统架构文档.md`](系统架构文档.md) | 项目交接、分支合并与部署设计、架构复盘、UI 整改 PRD 与架构设计、docs 治理规则、compose profile 说明 | 接手项目、改分支/部署/UI、查设计决策时 |
| [`检查清单.md`](检查清单.md) | 全局测试计划（BUG-01 根因、页面清单、P0/P1/P2 全量用例）、UI 刷新自检与缺陷修复记录、部署后快速检查 | 每次部署后照单检查、回归验证、排查历史异常时 |
| [`任务清单.md`](任务清单.md) | 当前待办、优先级、依赖、验收标准与状态 | 每次开工前确认任务、完成后更新状态时 |
| [`deploy/部署手册.md`](deploy/部署手册.md) | 部署脚本与 compose 操作 | 实际部署操作时 |

## 目录结构

```
docs/
├── README.md              本索引
├── 系统架构文档.md         设计/交接/治理合并（原文全量）
├── 检查清单.md             PC+移动端测试计划/自检/部署后快速检查（原文全量）
├── deploy/                部署运维：deploy.ps1(本地) + deploy.sh(服务器) + docker-compose.yml + 各服务配置 + SQL
│   ├── mysql/db/                 mysql 容器首次启动自动导入（按文件名顺序）：
│   │   ├── 01_schema_base.sql       系统基础表 47 张
│   │   ├── 02_iot_tables.sql        物联网业务表 7 张 zhxf_
│   │   └── 03_sys_config.sql        系统配置（菜单/权限/字典/字段/按钮）
│   ├── nacos/mysql-schema.sql    nacos 建表
│   └── seata/sql/*.sql           seata 建表/undo_log
└── dev/                   开发资料：api / 学习(Spring Cloud 笔记) / db / idea-run / kfsc / 使用手册
```

命名规范：文件名不含日期（历史由 git 记录）；不设归档目录（过期直接删，git 即归档）；SQL 按库/用途独立存放。
禁止入库：node_modules、构建产物、运行数据（mysql data/upload）、AI 过程截图。

## 快速速查

- 环境：25 服务器 `192.168.1.25`；对外 `https://trimdata.cn:2001/sjds/`，账号 `sys/sys_123`。
- 脚本：本地（Windows）`deploy/deploy.ps1`；服务器（Linux）`deploy/deploy.sh oneclick [ys|cloud|bundled]`。
- Git 双远端：`gitee`(origin) + 内网 Gitea(mygit)，改动两边都要推。
- Profile 含义与 SQL 各脚本的执行场景：见 [`系统架构文档.md`](系统架构文档.md) §7。所有初始化 SQL 由 mysql 容器首次启动自动执行，**无需人工导入**。
