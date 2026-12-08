# 数据大师（sjsj）全系统代码复盘与架构改进建议

> 复盘角色：架构师 / 前端架构师 / 产品经理 / QA-DevOps。
> 复盘范围：`pom.xml`、`libs/*`、`services/*`、`web/sjsj-vue3-ts`、`web/sjsj-mobile`、`docs/migration/legacy`、`docs/deploy`。
> 结论先行：系统已具备「元数据 + 统一入口 + 通用渲染 + 定制拦截器」的良好底座；短板是**单体化、硬编码、配置无版本化、跨端零复用、自动化验证缺失**。建议按 P0 → P3 以绞杀者模式演进，目标是不改业务代码、只靠配置/插件即可在“小项目极简”与“大型高并发”之间伸缩。

---

## 1. 现状评估

| 维度 | 现状 | 判断 |
|---|---|---|
| 依赖与版本 | Boot 4.0.10 / JDK 27 / Spring Cloud 2025.1.4，根 POM 统一管理 80+ 依赖 | 坐标现代，但依赖聚合过重，小项目无法剥离 |
| 后端分层 | `services/sjsj` 只依赖 starter；`DefaultLjq`(约 3000 行) 承载 CRUD/Excel/ES/文件/WebSocket/权限/缓存/字典 | 入口清晰，God Class 严重 |
| 可插拔雏形 | `LjqManager` 三级拦截链（定制 > 定制默认 > 框架默认）+ DB 配类名反射 | 思想正确，实现有并发与 SPI 缺陷 |
| 统一入口 | `/sjsj-ht/default`，`sys.cllx` 分发，`MyParams/MyJSONObject` 传参 | 终端无关，是最大资产 |
| 前端 PC | Vue3 + TSX + Vite + vxe + Element Plus + Pinia，元数据驱动 | 能力强，但字段语义层未真正复用 |
| 前端移动 | `web/sjsj-mobile`：uni-app Vue3 + uni-ui，复用同一新后端 | 可用，已部署 `/mobile/`；与 PC 零代码复用 |
| 配置管理 | 40+ 迁移 SQL 持续补丁 | 无版本、无回滚、无幂等校验 |
| 测试部署 | 无测试脚本；cloudctl 统一 `-DskipTests`；迁移 SQL 手工执行 | 配置化架构的核心风险 |

---

## 2. P0：立刻做（正确性 / 并发安全 / 单一事实源）

1. **LjqManager 并发安全**（后端，`libs/myutils-spring-boot-starter`）
   - `ljqMap` 改 `ConcurrentHashMap.computeIfAbsent`，缓存 Method，静态 ApplicationContext 改 Spring 注入。
   - 保持 `MyParams → Result` 的 public 方法签名不变，现有 `WgglLjq` 继承式定制无需改。
2. **拆 `DefaultLjq` God Class**（后端，`services/sjsj/src/main/java/cn/trimdata/sjsj/web`）
   - 按 Crud / Excel / Es / File / Cache 拆 Service；`DefaultLjq` 保留同名方法做委托，反射调用零感知。
   - 收益：小项目只装 core，大型项目再装组件；风险：需全量回归。
3. **字段语义真收敛**（前端，`web/sjsj-vue3-ts/src/utils/fieldSemantic.ts`）
   - 当前 `formRender/columnRender` 无消费方；`MyForm`、`initCxx`、`initTableColumn` 三处 switch 已漂移（`MyJsonEditor` 缺失、`$switch` 映射不一致、`zdkd` 两套口径）。
   - 三处统一改为消费语义层输出；补 `dxdm × kjlx` 快照单测。
4. **配置 SQL 幂等与校验**（`docs/migration/legacy`）
   - 修复重复编号 39/40；每条 UPDATE 加影响行数断言；干净库按序可重复执行。
   - 重点回归“varchar 列上 `JSON_SET $` 不生效”的历史坑。
5. **移动端部署纳管**（`docs/deploy/cloudctl.ps1`）
   - 本轮已修：`Stage-Web` 同时构建并归集 `web/sjsj-mobile` 到 `web/dist/mobile`，避免 deploy 清空 `/mobile/`。

---

## 3. P1：配置化 / 可插拔能力沉淀

1. **`packages/core`（纯 TS，零 UI 依赖）**：元数据规范化、`classifyField/resolveSpan`、descriptor schema；只输出语义，不输出控件名。
2. **`packages/api-sdk`**：端点 / authCode / cllx / DTO 单一来源，transport 用 adapter 注入（axios / luch-request）；消除 PC 与 mobile 重复常量。
3. **可选 starter 分组**（后端）：`core + cloud / redis / excel / es / seata`，用 `@ConditionalOnClass` + `@ConditionalOnProperty` 分组装配；新增 `lite` profile 关闭 Excel/ES/WS/缓存。
4. **动作按钮模型化**（对应本轮“点击即执行”）：`buttonOptions.clfs=execute`，指令/按键来源改为字典与配置，统一支持点击即执行、二次确认、幂等、回执、审计。控制页只是该模型的渲染壳。
5. **联动规则配置化**（对应本轮“型号按键”）：型号 → 按键集 → 报文映射做成规则表/字典，前端通用联动渲染器按规则加载；新增型号只改配置不改代码。
6. **字典管理通用化**：把本轮移动端定制页抽象为「字典 CRUD + 端适配渲染 + 特殊页 slot」，不写死页面。
7. **外置硬编码**（`WgglLjq.java`）：MQTT IP / Base64 AUTH 移到 `benma666.wlwgl.*` 或 Nacos；收口高危端点（env/configprops/heapdump）。

---

## 4. P2 / P3：面向大型项目与生态

- **SPI 化拦截器**：DB 存逻辑 bean 名，Spring Bean + `ServiceLoader` 发现替代 `Class.forName`。
- **主题 / 布局配置化**：design token（CSS 变量）+ 布局配置（span / pager / toolbar），PC 布局可配置，移动由 `pages.json` 驱动。
- **组件插件注册**：semantic → renderer 映射表，业务组件（如 `WlwglControl`）注入而非 import；清理 `MySelectGrid` 中硬编码路径与全局 `:has()` 样式。
- **配置中心化**：40+ SQL 补丁收敛为版本化配置仓库，支持发布 / 灰度 / 回滚。
- **小程序二期**：复用 `packages/core + api-sdk`，UI 用原生组件重写。
- **自动化测试**：元数据渲染快照、kzxx 解析单测、迁移 SQL CI、权限闭环（临时用户 → 登录 → 切系统 → 往返）、首载并发冒烟（无 429）、双端 FDM 一致性。

---

## 5. 本轮三项需求如何沉淀为通用能力（避免一次性补丁）

| 需求 | 本轮实现 | 应沉淀的通用能力 |
|---|---|---|
| 移动端字典管理演示 | `pages/zdgl/view/index.vue`，复用 `zdTree/zdList` | 字典 CRUD 模板 + 端适配渲染 slot，后端零新增 |
| 控制页点击即执行 | `WlwglControl.run(mode, code)` 点击直发；按键选项改字典 `WLWGL_AJZL` | 通用 action 按钮模型（execute / confirm / idempotent / receipt） |
| 型号按键联动 | 新对象 `WLWGL_XHAJ`（控制器 + 多选按键），控制页按 `kongzhi_id` 关联过滤，无配置回退全量 | 配置驱动的级联规则表 + 通用联动渲染器 |

---

## 6. 风险与已知问题（非本轮引入）

- 后端配置缓存需重启 `sjsj-cloud`；字典新增类别后需 `cllx=qchc` 清缓存。
- 首载并发偶发 429；网关 Sentinel 每 10s 日志噪音。
- `cloudctl.sh` 仅 `set -uo pipefail`，失败不中断；建议补 `-e` 与关键步骤检错。
- 移动端小程序构建与真机尚未验证；本轮因桌面锁屏无法做 GUI 截图复核，功能验证以构建 + 接口 + 静态产物为准。
