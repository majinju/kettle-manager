# 数据大师（sjsj）项目总览

> 本文件是项目唯一的总索引 + 交接基线 + 设计/治理汇编（2026-12-11 合并 6 份 design 文档而成，内容不丢不重）。
> 部署后逐项检查见 [`检查清单.md`](检查清单.md)。历史细节可 `git log --all -- <原路径>` 回溯。

---

## 一、目录结构

```
docs/
├── README.md        本文件（总览 / 交接 / 设计 / 治理）
├── 检查清单.md       部署后系统检查清单（持续完善）
├── deploy/          部署运维：deploy.ps1(本地) + deploy.sh(服务器) + docker-compose.yml + 各服务配置模板 + SQL
└── dev/             开发资料：api / 学习(Spring Cloud 组件笔记) / db / idea-run / kfsc / 使用手册
```

命名规范：文件名不含日期（历史由 git 记录）；不设归档目录（过期直接删，git 即归档）；SQL 按库/用途独立存放。
禁止入库：node_modules、构建产物、运行数据（mysql data/upload）、AI 过程截图。

---

## 二、技术栈与服务器

- 后端：monorepo，Java 21 + Spring Boot（master Boot4 / sb2 Boot2），Maven 3.8.6~3.9.9；前端 `web/sjsj-vue3-ts`（Vue3+TS+JSX+Element Plus）与 `web/sjsj-mobile`（uni-app）。
- 服务器：`192.168.1.25`（SSH root）；对外 `https://trimdata.cn:2001/sjds/`，账号 `sys/sys_123`。
- Git 双远端：`gitee`（origin）+ 内网 Gitea `192.168.1.25:3000/jingma/sjsj.git`（mygit），**改动两边都要推**。
- 构建环境两套（均有效）：笔记本 JDK21 `D:/devtool/jdk21_win64` + Maven3.9.9 + 仓库 `D:/repository` + clone `D:/workspace/libs-build/`；25pc Maven3.8.6 + 仓库 `F:/repository`（settings.xml 指向）+ 原目录 `F:/workspace/`（勿重 clone）。
- Kettle/Pentaho 真实依赖（4852 jar/866MB）从 `192.168.1.24:F:/repository` 迁移至本地仓库，可纯离线构建；**Maven 3.9.9 不支持 `-llr`**（旧脚本写法作废）；kettle 系定制 jar 版本 `8.3.0.0-0.3.0-SNAPSHOT`，myutils 系 `0.4.0-SNAPSHOT`。

---

## 三、分支模型与合并方向（铁律，用户拍板）

| 分支 | 定位 | 说明 |
|---|---|---|
| **master** | 主线/基线（Boot4 / cn.trimdata / 通用逻辑） | 绝不含 kettle、不部署（作合并源）；master 修改可合并到活跃特性分支 kettle |
| **sb2** | 历史阶段存档（Boot2 / cn.benma666） | `sb2⊂master`；不再演进；有效修复（如 JsonUtil.clone）`sb2→master` 单向回灌，**绝不 master→sb2** |
| **kettle** | 专项业务分支 → 部署 `sjds-ys`（单体） | 同一套代码 profile 切形态 |
| **kettle-my** | 定制版 → 部署 `sjds-my`（cloud） | 合并链 `master → kettle → kettle-my` |

- 合并方向两类勿混：`master→kettle`（主线→活跃特性）；`sb2→master`（存档回灌主线）。
- **两轮流程**：第一轮 sb2 阶段（当前收尾）→ 成果回灌 master → 第二轮 master 阶段（kettle←master，约 69 冲突，**绝不 `-X theirs`**，pom/compose 必须二次人工复核）。第二轮基线选 A（sb2 已是 master 祖先，内容无差异）。
- 前端只有 `web/sjsj-vue3-ts` 一套产物，单体/cloud 共用。
- 标签：`pre-merge/2026-12-09-*` 临时保险标签用处结束后删除；**不打 archive 归档标签**。
- ys 单体仅 `mysql` + 宝塔 nginx（**redis 不启**）；cloud 用 `mysql,cloud`，mysql 宿主 3306；最终服务器只留 `/data/sjds-my`、`/data/sjds-ys`，取消旧的 `/data/cloud`（其中 mysql3306 含 gitea/nacos/xxl_job/kettle 等库，**绝不能删**）。

---

## 四、部署

- **本地（Windows）**：`deploy/deploy.ps1` — `-Action stage|build|pack|upload|deploy|status|logs|...`，构建→归集 `dist/`→上传→调远端。`bbqh` 切版本、`zip` 打离线包。
- **服务器（Linux）**：`deploy/deploy.sh` — `oneclick [ys|cloud|bundled]` 一键幂等（默认 ys）、`status/logs/verify/backup/restore/init/start/stop/restart/destroy/prune` 运维。
- **单 compose + profiles**：`deploy/docker-compose.yml` 一个文件管全部 15 服务。profile 分组：`bundled`（全自包含全新环境）、`ys-mysql`（ys 独立 mysql 容器）、默认（sjsj 单体）、`cloud`（sjsj-cloud/gateway/admin）、`cloud-infra`（nacos/sentinel/seata/skywalking）、`cloud-extra`（kafka/prometheus/grafana）。`.env.example` 入库，实际 `.env` 不入库。
- **SQL 各归其位**：mysql 容器初始化 `deploy/mysql/db/sjsj2_dev.sql`；nacos/seata 建表在各自服务目录；新环境配置初始化 `deploy/sql/sjsj_config_all.sql`（48 个配置 SQL 按最终态合并为 12 段幂等脚本，段 11 默认注释）；开发参考与测试数据在 `dev/db/{mysql,oracle}/`（含 `sample_data_TESTONLY.sql`、`ref_ajzl_keys.txt`）。
- **回滚**：pre-merge 标签 + 旧产物/旧镜像 + 宝塔反代切回；数据库只增量不删库，每阶段 mysqldump。
- 当前待办：my 的 3416→3306 切换因表名大小写受阻已回滚（DB dump 需重做）；第二轮 kettle←master 合并待启动。

---

## 五、UI/UX 整改（已完成，技术真相源）

范围红线：不新增接口、不改业务表、不改 `REQUIRED_BY_CODE`、不引新 UI 库、不做小程序；组件零改动，全靠元数据 + 权限落地。

- **移动端**：新增定制首页（dashboard）、原首页改业务页，tabBar 三项"首页/业务/我的"。
- **PC 型号按键**：完全靠元数据/权限。查询折叠 `zscxxsl` 6→5；多选下拉用 `cllxkz.insert/update.kjkz` 覆盖；补 5 个子权限；列宽 `kzxx.kjkz.width`（200/220/180/200）。
- **PC 控制弹窗**：只改 render 布局（协议四段、按键 7 组 55 键），逻辑一字不动。
- **配置覆盖优先级**：`cllxkz[cllx].kjkz > 公共 kzxx.kjkz > zdkd > 语义默认`。
- **权限判定**：按钮配置 且 `hasAuth(authCode+'_'+cllx)`。
- **不回归红线**：`isBlank`/`validateRequired`/`run`/`DEMO_MENU_DM`/主色 `#415BFD` 不改。
- **关键决策**：统计卡总量取 `res.data.totalRow`（非 `page.total`），失败显"-"；故障 value 2/44 不改名，用 title 显编码 + `lastCode` 消歧；通知报文不加 authCode；快捷入口 dm 映射 网关`WLWGL_WGGL`/上报`WLWGL_YCSB`/采集`WLWGL_CJCJ`/字典`KFZFW_QTGN_MOBDEMO_ZDGL`。
- **验收结论**：P0-1~8 全通过；CRUD/必填校验/按键执行(HTTP200)/移动跳转四项回归通过。缺陷复盘：45 号 SQL 第 63 行 `sfxyxzjl=TRUE` 曾导致新增不弹表单，改 FALSE 重跑解决。

---

## 六、架构演进建议（中长期，未立项）

现状：统一入口 `/sjsj-ht/default` 是最大资产；短板是单体化/硬编码/配置无版本化/跨端零复用/自动化验证缺失。
主线：绞杀者模式，**P0 优先**——`LjqManager` 并发安全（`ConcurrentHashMap.computeIfAbsent`）、拆 `DefaultLjq` God Class（保留同名委托）、前端字段语义收敛 `fieldSemantic.ts` + 快照单测、配置 SQL 幂等（修重复编号 39/40、UPDATE 加影响行数断言）。
P1-P3 方向：`packages/core` 纯 TS 语义层、`packages/api-sdk` 端点/DTO 单一来源、starter 分组、动作按钮模型化、配置驱动级联、SPI 化拦截器、design token、自动化测试矩阵。

---

## 七、docs 治理铁律（用户拍板，必须遵守）

1. **不建任何归档目录**（`archive/legacy/old/.bak`）——过期文档/被覆盖脚本直接删，git 历史是唯一归档（`git log --all -- <path>`）；最新版目录不出现"旧版/归档"字样；临时保险标签用完即删。
2. **文件名不含日期**，格式 `<类型>-<主题>.md`；SQL 用 `序号_主题.sql`，序号只增不复用。
3. **SQL 按库/用途独立存放、不硬凑数量**；不同数据库（MySQL/Oracle）的初始化/升级 SQL 不合并；测试数据隔离。
4. **QA 只留正式交付证据**，过程截图（`qa_verify_*`）删除；测试垃圾（playwright node_modules/诊断脚本）不入库。
5. 文档随开发持续完善，过时即更新；新增顶层文档须登记到本索引。
