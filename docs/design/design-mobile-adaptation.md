# 数据世界系统 · 移动端适配设计方案（讨论稿）

> 目标：**后端完全复用**；**前端尽量复用 PC 端基于 vxe 的字段配置**；一套业务功能**自动适配 PC 与移动端**；特殊页面两端可各自定制。
> 状态：已完成评审；结合「之前做过小程序」「不想要表单设计器」「倾向后端接口+按需定制」的反馈，方案调整为轻量版 D。H5 技术栈已确认 Vue3 + Vant，小程序二期走原生。
> 日期：2026-12-04

---

## 0. 一句话结论

当前系统本质是「**后端下发元数据 + 前端通用渲染器**」的低代码后台：`/sjsj-ht/default` 单一接口用 `sys.cllx` 分发，`dxjcxx.fields / zddms / kzxxObj` 是纯数据，`kjlx` 是控件语义。**这一层与终端无关，可以 100% 复用**。

真正需要新增的只有一件事：在「元数据 → 渲染组件」之间插入一层**中立字段描述模型（FDM）**——把 PC 端散落在 `MyForm` / `MySelectGrid` 两个 `switch` 里的解析逻辑抽成共享纯函数，产出终端无关的描述对象；PC 端继续用 vxe 渲染它，移动端用移动组件渲染它。这样**功能开发一次、两端自动适配**，特殊页面沿用已有 `Sjdx params/slots` 机制做双端定制。

> **评审后调整**：不强制 PC 改吃 FDM、不做重型双渲染器改造。改为在移动端建一个**薄共享层**（API + 元数据解析 + 字段语义 + 字典/权限），PC 代码保持不动；这层纯 TS 逻辑 H5 与小程序共用，UI 渲染各自定制。见第 6、7 节。

---

## 1. 现状复盘（事实基础）

### 1.1 架构链路

```
后端菜单(dm/authCode)
   → router.ts 动态生成路由（hash 路由，可切系统 baseURL）
   → Sjdx 以 authCode/dxdm 请求 cllx=dxjcxx
   → dxjcxx { fields, zddms, cllxkz, sjdx, sys, yobj }
   → MyForm 生成 vxe-form 表单项；MySelectGrid 生成查询项 + vxe-grid 列
   → axios.post('/default', {sjdx, sys:{cllx}, yobj, page})
```

关键文件：
- `src/router/index.ts`、`src/store/modules/router.ts`：菜单→路由，`getRouterTree` 用 `eval` 解析后端 `kzxx` 扩展。
- `src/components/Sjdx/index.tsx`：元数据请求与缓存，访问过的对象常驻内存。
- `src/components/MyForm/index.tsx:125-521`：编辑/详情表单生成（`initPage`）。
- `src/components/MySelectGrid/index.tsx:472-760,1224-1313`：查询项、表格列、按钮生成。
- `src/plugins/vxe-extend.tsx:50-384`：`kjlx` → vxe renderer 注册表（双 core 注册）。
- `src/axios/index.ts:208-248`：统一 `/default` 入口、SM2 加密、分页钳制、token 头。
- `src/styles/common.scss`：`.page-warp{min-width:1000px}`、`body overflow:hidden` 等 PC 强假设。

### 1.2 元数据里哪些是「终端无关」的资产（可复用）

| 资产 | 说明 |
|---|---|
| 统一接口与协议 | `{sjdx,sys,yobj,page}` + `sys.cllx` 分发；`dxjcxx/select/insert/update/delete/...` |
| `dxjcxx.fields / zddms` | 字段定义与顺序，纯数据 |
| `kzxxObj.cllxkz[cllx]` | 按处理类型的 `show/disabled/readonly/default/zdkd/kjkz` |
| `kzxxObj.yzgz[cllx]` | 校验规则 `notBlank/length/zzbds/number/sfzh/email` |
| `kzxxObj.kjkz` | 控件/列通用扩展（按钮组 `btns`、子表 `itemRender.props.dxjcxx`） |
| `cllxkz[cllx].pagekz` | 页面级覆盖 |
| `cllxkz.select.qxpz/tree/checkboxConfig` | 按钮权限、树表、复选 |
| `kjlx` 语义 | `$input/$select/ElDatePicker/$textarea/json/MyFile/MySelectGrid/...` |
| `zdlb/zdzdlb/zddx/zdfy` | 字典来源与多选/分页判定 |
| `buttonOptions.clfs` | `htqq/tcck/...` 行为配置 |
| 权限模型 | `authCode + "_" + cllx`、`zdList` 字典缓存、按系统切 `baseURL` |
| 工具层 | `assignDeep/getByPath/setByPath/copyByPathMap/clone/dayjsMethod` |

### 1.3 哪些是「PC 强绑定」，需要适配层

- `vxe-grid`：列宽 px、横向滚动、单元格编辑、树表、右键菜单、工具栏、自定义列、缩放。
- `vxe-form` / `vxe-modal`：24 栅格 `span`、`titleWidth:100`、80%×80% 弹窗、`show-zoom/resize`。
- `vxe renderer / editRender`：控件复用依赖 `row/column/data/property` 的渲染上下文。
- vxe 实例耦合：`xGrid.value.reloadData`、`sgUtil` 持有 `xGrid/echartsRef/audio`，插槽里 `data.$form/$table/xGrid`。
- CSS：`min-width:1000px`、`overflow:hidden`、固定 500/550px 的下拉与图表、`el-aside` 210/64px。
- 交互细节：`el-image` 预览、`vxe-pager` 多布局、70px 模式选择器、TinyMCE、`vue3Cron` 450px 抽屉。
- 目前**没有任何 `@media` 响应式、没有 rem/vw 适配、没有移动端框架依赖**。

---

## 2. 方案对比与选型

| 方案 | 做法 | 优点 | 缺点 | 适配"一次开发两端自动" |
|---|---|---|---|---|
| A. 响应式改造现有 vxe 页面 | 加媒体查询、动态 span、`vxe-grid` 缩小 | 改动最小、工期短 | vxe-grid 在窄屏只能横向滚动，体验差；绑定 vxe 交互无法根治；本质仍是 PC 页面 | ✗ 体验妥协 |
| B. 独立移动应用（Vant/uni-app）+ 复制配置逻辑 | 移动端另起项目，直接读后端元数据自己解析 | 移动体验最好 | `kjlx` 解析逻辑要在两端各写一份，配置一改两端都要跟，违背"复用配置"初衷 | ✗ 双份逻辑易漂移 |
| **C. 单代码库 + 中立 FDM 适配层 + 双渲染器** | 抽共享纯函数把 `dxjcxx` 解析成 FDM；PC 用 vxe 渲染 FDM，移动端用移动组件渲染 FDM | 元数据/业务/权限/工具 100% 共享；配置只维护一份；两端各自最佳体验；特殊页面双端定制 | 需一次性投入搭中间层；PC 端要做一次"改吃 FDM"的无行为变化重构 | ✓ |
| **D. 后端接口复用 + 薄共享层 + 移动双栈分阶段（评审后推荐）** | PC 不动；移动端新建应用，复用 `/sjsj-ht/default` 与 `dxjcxx`；只抽 API/字典/权限/字段语义等纯逻辑共用，UI 按 H5、小程序各自定制 | 不动稳定 PC 代码；AI 可快速定制页面；两端体验都好；旧小程序思路可继承；配置仍来自同一份元数据 | UI 代码不共享，特殊页面要写两遍；需靠组件库和模板约束发散 | ✓（逻辑层复用，UI 层定制） |

**最终选型：方案 D（轻量版）。** 方案 C 的"一次开发两端自动适配"理想完整，但要求 PC 做无行为变化重构，且 vxe 表单设计器维护复杂（用户已明确不想要）。方案 D 保留 C 最有价值的部分——**后端接口与元数据复用、字段语义单点维护**——放弃强制统一 UI，换取定制自由度与更低的改造风险。方案 A 体验妥协，方案 B 解析逻辑会双份漂移，均不采用。

---

## 3. 推荐方案详细设计

### 3.1 分层架构

```
┌───────────────────────────────────────────────────────────┐
│ 共享层 src/core（终端无关，两端 100% 复用）                    │
│  · api/        axios 封装：/default、SM2、分页、token、上传下载 │
│  · meta/       parseFields()：dxjcxx → FDM（纯函数）           │
│  · action/     plcl/htqq 业务处理、按钮 clfs 分发、校验规则     │
│  · auth/       权限 hasAuth、字典 zdList（缓存）                │
│  · util/       assignDeep/getByPath/copyByPathMap/dayjs 等     │
│  · model/      FDM 类型定义                                    │
└───────────────┬──────────────────────────┬──────────────────┘
                │                          │
      ┌─────────▼─────────┐      ┌─────────▼─────────┐
      │ PC 渲染器 src/pc   │      │ 移动渲染器 src/mobile│
      │ · vxe-grid / form │      │ · Vant 表单/列表/卡片│
      │ · MySelectGrid    │      │ · 下拉刷新/无限滚动  │
      │ · vxe renderer    │      │ · kjlx→移动控件映射  │
      │ · PC slots        │      │ · 移动 slots        │
      └─────────┬─────────┘      └─────────┬─────────┘
                │                          │
      ┌─────────▼──────────────────────────▼─────────┐
      │ 特殊页面定制 src/views/**/index.{tsx,vue}       │
      │ · 通过 Sjdx params/slots 注入，双端各实现 slot    │
      │ · 业务逻辑调用共享层，不重复写                    │
      └──────────────────────────────────────────────┘
```

> 评审后修正：不再要求 PC 端改吃 FDM，也不把移动端塞进现有 Vite 多入口。PC 代码保持原样；移动端在本仓库 `web/` 下建独立应用，与 PC 只共享纯 TS 模块。上面的分层图作为「逻辑层应共享什么」的参考，实际落地按第 6、7 节的轻量方案执行。

### 3.2 中立字段描述模型 FDM（核心）

把现有 `MyForm` / `MySelectGrid` 两个 `switch` 的解析结果，收敛为一个终端无关结构：

```ts
interface FieldDescriptor {
  key: string                 // zddm
  label: string               // zdmc
  semantic:                   // 语义类型（终端无关）
    'text' | 'number' | 'date' | 'datetime' | 'enum' | 'multiEnum'
    | 'json' | 'textarea' | 'richText' | 'image' | 'file'
    | 'subGrid' | 'group' | 'custom'
  control: string             // 原始 kjlx，供定制渲染器兜底
  span: 'full' | 'half' | 'third'   // 语义化占行，替代裸数字/px
  visible: boolean            // cllxkz[cllx].show
  disabled: boolean
  readonly: boolean
  required: boolean
  rules: Rule[]               // 由 yzgz 归一化
  defaultValue?: any
  options?: { zdlb: string; multiple: boolean; searchable: boolean } // zdlb/zddx/zdfy
  actions?: ActionDescriptor[]  // kjkz.btns，按 px 排序
  subGrid?: { authCode?: string; dxdm?: string } // MySelectGrid 的子对象
  raw: any                    // 原始字段对象，定制页面按需读取
}
```

配套三个**共享纯函数**（从现有代码抽取，PC 先接入以保证行为一致）：

- `parseFields(dxjcxx, cllx): FieldDescriptor[]` —— 取代 `MyForm:159-521` 的表单项生成与 `MySelectGrid:472-760` 的属性解析。
- `classifyField(f): FieldDescriptor` / `resolveSpan(f, zdkd)` —— **已落地于 `src/utils/fieldSemantic.ts`**（2026-12-04 全系统复盘后）。取代两处 `switch(kjlx)` 里分散的占行判断：语义分类（json/textarea/richText/file/image/subGrid/…）+ 占行 + 默认控件都收敛到这一份事实源；`zdlx` 大小写不敏感，`kjlx` 缺失时用 `zdlx` 兜底。PC 三处入口（MyForm 表单、MySelectGrid 查询区、表格列）已统一接入，移动端直接复用该分类结果。"上报数据占整行"等规则从此只改一处。
- `normalizeRules(f, cllx): Rule[]` —— 取代 `MyForm:197-246`、`MySelectGrid:388-401`。

> 这是整个方案的支点：**配置规则只有一份**。PC 端改一次解析，移动端自动跟随。

### 3.3 `kjlx → 双端控件` 映射

| semantic / kjlx | PC（vxe） | 移动端（Vant） |
|---|---|---|
| text / `$input` | `$input` | `van-field` |
| number / `ElInputNumber` | `ElInputNumber` | `van-field type=number` |
| date/datetime / `ElDatePicker` | `ElDatePicker` | `van-datetime-picker` |
| enum / `$select` | `MySelect` | `van-picker` + 字典 |
| enum 大字典 / `MyDownList` | `MyDownList` | 搜索弹层 + `cllx=zdSearch` |
| multiEnum / `$checkbox` | `MyCheckbox` | `van-checkbox-group` |
| json / `$textarea` / `jsoneditor` | `MyMarkDown` | 整行只读/textarea（上报数据整行） |
| richText / `MyEditor`/`MyMixEditor` | TinyMCE | 移动富文本或只读渲染 |
| image / `MyImage` | `el-upload` | `van-uploader` + 原生预览 |
| file / `MyFile` | `el-upload` | `van-uploader` |
| subGrid / `MySelectGrid` | 嵌套表格 | 独立列表页 / 卡片选择器 |
| group / `MyGroup` | 分组标题 | `van-cell-group` 标题 |
| actions / `$buttons` | 按钮列 | 卡片操作区 / 底部动作栏 |

未映射的 `kjlx` 走 `custom` 分支：由特殊页面的 slot 提供，否则降级为只读文本，保证不崩。

### 3.4 三类页面的移动形态

1. **查询列表页**（原 `MySelectGrid`）
   - 查询区：`formItems` → 顶部可折叠筛选（`van-search` + 筛选弹层），`folding/zscxxsl` 语义保留。
   - 数据区：`vxe-grid` → **卡片列表**（`van-list`），每张卡按 `lbzs` 选主字段 + 2~3 个关键字段；下拉刷新、上拉加载对接 `page`。
   - 行操作：卡片内操作按钮 + 长按菜单，权限沿用 `qxpz`/`hasAuth`。
   - 树表/复选：树表退化为逐级下钻；复选进入"批量选择"模式。
2. **编辑/详情页**（原 `MyForm`）
   - `vxe-modal` → **全屏页或抽屉**；`formItems` → 单列表单，`span=full` 成员独占整行。
   - 校验、默认值、按钮 `clfs`、子表全部走共享层，行为与 PC 一致。
3. **特殊页面**
   - 沿用 `views/**/index.tsx` 里 `<Sjdx params={...} slots={...}>` 的定制模式；slot 内容两端各写一份，业务逻辑只写一份（调用共享 `action/plcl`）。

### 3.5 渐进迁移路线（保证每阶段可回归）

- **阶段 0（无行为变化重构）**：抽 `parseFields/classifyControl/normalizeRules`，PC 端改吃 FDM，逐对象对比渲染结果，确保零差异。本轮"上报数据整行、操作列固定、横向滚动条修复"的规则在此时统一进共享层。
- **阶段 1（共享层固化）**：把 `api/auth/util/action` 归位到 `src/core`，切断渲染层对 vxe 实例的业务耦合（`sgUtil` 抽象出 `reload/validate/dataSource` 接口）。
- **阶段 2（移动渲染器）**：先做"详情页 + 编辑页"（复用度最高、价值最大），再做"查询列表卡片化"，最后补控件映射长尾。
- **阶段 3（特殊页面双端定制 + 灰度）**：按对象逐个开放移动端，菜单 `kzxx` 加 `mobileEnable` 开关控制入口。

### 3.6 目录建议

```
src/
  core/        # 共享：api, meta(FDM), action, auth, util, model
  pc/          # 现有 vxe 组件迁入（MySelectGrid/MyForm/vxe-extend/plugins）
  mobile/      # 新增：components(按 semantic), pages(list/form/detail), slots
  views/       # 特殊页面，双端共用 params/slots 模式
  router/      # 路由元数据链路共享，按端注入不同渲染壳
  main-pc.ts / main-mobile.ts
```

---

## 4. 关键适配点清单（实施时逐项打勾）

- [ ] 移除 `.page-warp{min-width:1000px}`，改 `min-width:0` + 容器可滚动
- [ ] `body overflow:hidden` 移动端改为内容区局部滚动
- [ ] `vxe-modal 80%` → 全屏页/抽屉；`show-zoom/resize` 移除
- [ ] 表格列 px 宽 → 卡片主次字段策略；`zdkd` 不再直接当移动宽度
- [ ] `span` 数字 → FDM 的 full/half/third 语义
- [ ] 固定尺寸下拉（500×252/300）、图表 550px、TinyMCE、vue3Cron → 移动替代
- [ ] `el-image` 预览 → 原生预览；`vxe-pager` → 无限滚动/下拉刷新
- [ ] 路由 `kzxx` 用 `eval` 解析 → 改安全 JSON 解析（顺带治理）
- [ ] 两套 vxe core 注册隔离到 PC 入口，移动端不加载
- [ ] token/SM2/字典缓存/权限 复用共享层，双端一致

---

## 5. 风险与规避

| 风险 | 规避 |
|---|---|
| 阶段 0 重构引入 PC 回归 | 逐对象渲染快照对比，灰度切换 FDM 开关 |
| `kjlx` 长尾控件漏映射 | `custom` 降级只读文本 + 映射表测试清单 |
| 移动端包体混入 vxe/TinyMCE | 多入口构建 + 依赖隔离到 `pc/` |
| 配置一改两端漂移 | 规则收敛到 FDM 纯函数，单一数据源 |
| 子表 `MySelectGrid` 在移动端体验差 | 改为独立列表页/选择器，不嵌套渲染 |
| `eval` 解析后端配置的安全问题 | 阶段 1 顺带换 JSON.parse + 校验 |

---

## 6. 评审答复（2026-12-04）

### 6.1 之前做过的移动端：有价值，但不能直接续用代码

在 Git 历史中找到旧版微信小程序：路径 `src/main/wx-sjsj/`，最后活跃提交 `7027ecbf`（2021-10-19），共 84 个文件，含 `pages/index|switch-system|list|edit`、`common/CustomPage.js`、`components/field`、字典缓存与云函数。

**结论：架构思路可继承，代码不要直接续用。**

可继承的价值：
- 后端元数据驱动列表/编辑（`jcxx.fields` → 通用页面），与现在 PC 的 `dxjcxx` 一脉相承；
- 字典列表/Map 缓存（`zdListCache`/`zdMapCache`）+ `jcxx` 缓存，移动端弱网场景很关键；
- 对象级页面覆盖：`kzxx.lbymkz` / `kzxx.bjymkz` 正好对应"特殊页面按需定制"；
- 多项目配置（`app_bmsj` / `app_bmsk`）与系统切换页。

不能直接续用的原因：
- 调用的是旧接口 `sjdx/jcxx.do?e_cllx=jcxx`、`sjdx/save.do`，现在是统一入口 `/sjsj-ht/default` + `sys.cllx`；
- 字段语义全变了：旧 `kjlx=dict/time/textarea`、用 `zdkd<10||>200` 猜大文本；新 `kjlx=$select/$textarea/jsoneditor`、`kzxxObj`/`cllxkz`/`zdlx`/`zddms`；
- 控件覆盖太窄（只有 dict/checkbox/time/markdown/textarea/input），没有 JSON、文件、图片、子表、富文本等新控件；
- 5 年未维护，依赖与小程序基础库版本都过时。

建议：把它当**参考实现**留在 Git 历史里，二期做原生小程序时借鉴页面结构和缓存策略，渲染层重写。

### 6.2 五个开放问题的答复

1. **移动端形态**：**H5 先行、小程序跟进，最终双端都支持**。
   - 一期做 H5（企业微信/浏览器内），反馈快、发布不受审核约束；
   - 二期做微信小程序，复用同一后端和同一份纯 TS 逻辑层，UI 按小程序重写；
   - 不追求 H5 与小程序共用 UI 代码——那要靠 uni-app 类框架换取，会引入组件库与兼容约束；本方案优先保定制自由度。

2. **构建形态**：**本仓库 `web/` 下建独立应用**（如 `web/sjsj-mobile`、`web/sjsj-mini`），不做 Vite 多入口。
   - 移动端依赖（Vant / 小程序组件）与 PC 的 vxe/TinyMCE 完全无关，独立构建产物更干净；
   - 纯逻辑放 `web/shared`（TS 模块：请求封装、字段语义、字典/权限、类型），两端以源码方式复用；
   - 满足"单独项目也要在本仓库 web 目录下"。

3. **范围优先级**：**按推荐先详情/编辑**。
   - 详情/编辑字段少、闭环短，最能验证 `dxjcxx → 移动控件` 映射；
   - 列表查询涉及分页、批量、查询折叠、行内编辑，复杂度高，放第二阶段。

4. **特殊页面清单**：目标仍是"全部页面"，但交付按优先级滚动：
   - **P0**：通用详情/编辑/列表（覆盖大多数数据对象，自动适配）；
   - **P1**：`/wlwgl/control` 控制页、用传上报 `sbsj`（JSON）、数据采集——设备控制安全敏感，必须定制；
   - **P2**：`ptgl/sjdx`、字段/对象配置类管理页；
   - **P3**：统计/图表/大屏类页面（可用 WebView 或 H5 图表库定制）。

5. **vxe 表单设计器**（`views/test` 的 `show-mobile`）：**不保留、不用于配置录入**。
   - 它产出的是 vxe 配置，不能直接变成移动配置；
   - 维护 `kzxx` 继续走现有字段配置界面/数据库脚本 + AI 辅助改配置；
   - 代码可暂时留在 `views/test` 作为测试页，但不纳入移动端方案。

### 6.3 对"只用后端接口 + 前端按需定制"的评估

这个想法成立，而且在当前阶段比重型配置驱动更务实：

- **可行性**：后端已经是统一入口 `/sjsj-ht/default`，`dxjcxx.fields/zddms/kzxxObj` 就是现成契约；AI 写页面快，特殊页自由度最高。
- **不能裸调接口每页从零写**：登录/token/SM2/错误提示/字典缓存/权限/上传下载会被复制 N 遍，最终比配置层还难维护。
- **折中做法**：保留一个**薄平台层**（约 5 类纯模块），页面只写布局与特殊交互：
  - `request.ts`：统一请求、token 恢复、错误码、分页钳制；
  - `meta.ts`：拉 `dxjcxx`，复用已落地的 `src/utils/fieldSemantic.ts` 思路做字段语义分类（json/textarea/file/image/subGrid…）；
  - `dict.ts`：字典列表/Map 缓存（继承旧小程序做法）；
  - `auth.ts`：按钮权限 `authCode_cllx`；
  - `components/Field/*`：通用字段渲染器（输入/下拉/日期/开关/多行/JSON/文件/子表），特殊字段可替换。

这样"配置灵活不足"由**定制页面**解决，"AI 开发快"由**薄平台层**保证不重复造轮子。它本质上是方案 C 的轻量版：只共享解析逻辑，不共享 UI、不改造 PC。

---

## 7. 最终推荐路线（待确认后实施）

### 7.1 目录形态

```
web/
  sjsj-vue3-ts/        # 现有 PC，保持不动
  shared/              # 纯 TS/JS，可被 H5 与小程序复用
    api/               # /sjsj-ht/default 请求封装、token、分页
    meta/              # dxjcxx 解析、字段语义分类（对齐 fieldSemantic.ts）
    dict/              # 字典缓存
    auth/              # 权限判定
    types/             # 共享类型定义
  sjsj-mobile/         # 一期：Vue3 + Vant，独立 Vite 应用
  sjsj-mini/           # 二期：原生小程序，参考 wx-sjsj 页面结构重写
```

`web/shared` 只放无框架依赖的纯模块；H5 直接 import，小程序用构建脚本拷贝到 miniprogram 目录（小程序不识别 node_modules 的任意 TS）。

### 7.2 分阶段实施

| 阶段 | 目标 | 产出 |
|---|---|---|
| 0 | 骨架与登录态 | `web/sjsj-mobile` 可运行；统一请求、token 恢复、字典缓存、系统切换 |
| 1 | 通用详情/编辑 | 消费 `dxjcxx` 生成移动表单；覆盖输入/下拉/日期/开关/多行/JSON/文件；先做 P0 对象 |
| 2 | 通用查询列表 | 卡片式列表 + 查询条件 + 分页；继承旧小程序的"简洁/详细"双模式和缓存策略 |
| 3 | 特殊页面定制 | 按 P1→P2→P3 逐页定制；`/wlwgl/control` 控制页优先 |
| 4 | 微信小程序 | 复用 `web/shared` 纯逻辑 + 后端接口；UI 用原生组件重写，参考 2021 版结构 |

### 7.3 已确认的技术栈

- **一期 H5：Vue3 + Vant**（已拍板）。H5 体验最好、生态成熟、AI 开发效率高。
- **二期小程序：原生小程序**。另起 `web/sjsj-mini`，复用 `web/shared` 纯逻辑与后端接口，UI 按小程序重写；参考 2021 版 `wx-sjsj` 的页面结构与缓存策略。
- 两端不共用 UI 代码，只共用 API / 元数据解析 / 字段语义 / 字典 / 权限。

其余问题均已明确：H5 先行、独立应用放 `web/`、先详情/编辑、特殊页按 P0→P3、不要表单设计器。

### 7.4 实施更新（2026-12-04 晚）：以 `sjsj-yd` 仓库为基座

用户指出 `https://gitee.com/majinju/sjsj-yd.git` 与 v3 同期开发、不可能走旧接口。实测确认：

- 它是 **uni-app + Vue3 + Vite + uni-ui** 应用，`api.HOST` 为 `/sjsj-ht/default`；
- `cllx` 全部对新入口：`yhdl/yhtc/cds/dxjcxx/select/insert/update/wxdl`；
- 元数据消费方式与 PC 同源：`fields/zddms/lbzs/kjlx/zdmc/zdzdlb/kzxxObj.cllxkz`；
- 页面已覆盖登录、系统菜单、对象列表/详情/编辑、个人信息、微信登录与绑定。

结论：**可直接复用，作为 `web/sjsj-mobile` 的实现基座**，比从零搭 Vant 骨架更快，且 uni-app 一套代码可同时产出 H5 与微信小程序（这是对 7.3「二期原生小程序」的修订；若后续需要原生 UI，仍可只复用纯逻辑层）。

已完成的适配：

1. `src/utils/net/api.ts`：H5 走同源 `/sjsj-ht/default`，小程序/App 走 `VITE_APP_API_BASE_HOST`，不再写死 `trimdata.cn:2000`。
2. `vite.config.ts` / `.env.development`：代理目标改为 `http://192.168.1.25:8096`，可由环境变量覆盖。
3. `HomeModelImp.getCds()`：兼容新后端 `{list:[扁平菜单]}` 按 `fqx` 还原菜单树，同时保留老版本 `[{children:[]}]`。
4. 详情/编辑页补齐 `$textarea` / `json` / `jsoneditor` / `MyJsonEditor` 控件分支，与 PC 端大字段整行规则一致。
5. H5 构建通过（`npm install` 后 `npm run build:h5`；原 lockfile 过旧导致 `npm ci` 失败），已部署到 `http://192.168.1.25:8096/mobile/`。

待验证/待办：控制页等 P1 特殊页尚未移植；小程序端构建与真机尚未验证；登录态与菜单需实机走通。

### 7.5 前端定制演示：字典管理（2026-12-05）

移动端是否可用：**可用**。`web/sjsj-mobile` 已能构建、部署（`/mobile/` HTTP 200），登录/菜单/对象列表/详情/编辑链路已打通，且后端接口与 PC 完全同源。为验证“完整定制前端、后端复用”，新增独立页面：

- 页面：`src/pages/zdgl/view/index.vue`，入口在首页右侧“字典管理 · 前端定制演示”和“我的”页。
- 后端：**零新增接口**，直接复用 `sys.cllx=zdTree`（`zdlb=SYS_COMMON_ZDLB` 取类别）与 `sys.cllx=zdList`（按类别取字典项）。
- 前端定制：类别横向切换、统计卡、本地检索、字典项卡片、排序、扩展信息 `kzxx` 展开、编码/名称复制、下拉刷新。未使用通用对象列表渲染器，是纯定制 UI。
- 构建部署：`npm run build:h5` 通过，已更新 `/mobile/`，产物含 `pages-zdgl-view-index.*.js`。

部署链路修复：`docs/deploy/cloudctl.ps1` 的 `Stage-Web` 现同时构建并归集 `web/sjsj-mobile/dist/build/h5` 到 `web/dist/mobile`，避免标准 deploy 清空远端 `dist` 后 `/mobile/` 丢失。

---

## 附：本轮已落地的前端修复（与移动端方案相关的规则已计入阶段 0）

- `MyForm`：长内容字段（json/clob/text 或 textarea/editor/file/subGrid 等）自动占整行，其余占三分之一——"上报数据占整行"规则已在 PC 生效，将并入 `classifyControl`。
- `common.scss`：`vxe-form--item` 及内层 `min-width:0` + `word-break`，修复编辑/详情页进入即出现横向滚动条。
- `WgglLjq.java`：删除不存在的"采集下发指令" `collect`，删除自写 `str()` 辅助，全部统一用定制版 `MyJSONObject`（`yobj()` 本就返回它）。
- 迁移脚本 `41_wggl_op_fixed_right.sql`：操作列在 `kzxx.kjkz.fixed='right'` 配置化右固定、宽度 320，符合"参数放扩展信息、vxe 原生固定列"的约定。
