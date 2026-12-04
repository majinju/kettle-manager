# 数据世界系统 · 移动端适配设计方案（讨论稿）

> 目标：**后端完全复用**；**前端尽量复用 PC 端基于 vxe 的字段配置**；一套业务功能**自动适配 PC 与移动端**；特殊页面两端可各自定制。
> 状态：先出设计方案，供评审后再进入实现。
> 日期：2026-12-04

---

## 0. 一句话结论

当前系统本质是「**后端下发元数据 + 前端通用渲染器**」的低代码后台：`/sjsj-ht/default` 单一接口用 `sys.cllx` 分发，`dxjcxx.fields / zddms / kzxxObj` 是纯数据，`kjlx` 是控件语义。**这一层与终端无关，可以 100% 复用**。

真正需要新增的只有一件事：在「元数据 → 渲染组件」之间插入一层**中立字段描述模型（FDM）**——把 PC 端散落在 `MyForm` / `MySelectGrid` 两个 `switch` 里的解析逻辑抽成共享纯函数，产出终端无关的描述对象；PC 端继续用 vxe 渲染它，移动端用移动组件渲染它。这样**功能开发一次、两端自动适配**，特殊页面沿用已有 `Sjdx params/slots` 机制做双端定制。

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
| **C. 单代码库 + 中立 FDM 适配层 + 双渲染器（推荐）** | 抽共享纯函数把 `dxjcxx` 解析成 FDM；PC 用 vxe 渲染 FDM，移动端用移动组件渲染 FDM | 元数据/业务/权限/工具 100% 共享；配置只维护一份；两端各自最佳体验；特殊页面双端定制 | 需一次性投入搭中间层；PC 端要做一次"改吃 FDM"的无行为变化重构 | ✓ |

**选型：方案 C。** 它唯一能满足"后端全复用 + 复用 PC 配置 + 两端自动适配 + 特殊页面可定制"四条全部诉求。方案 B 的双份解析逻辑是长期维护陷阱，方案 A 无法给出合格的移动端体验。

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

两端共用同一套路由元数据链路（`router.ts` / `Sjdx`），只把最终渲染组件按端切换。构建上推荐 **Vite 多入口**（`main-pc.ts` / `main-mobile.ts` 共享 `src/core`），阶段 0-2 也可先用运行时设备判定快速验证；最终形态以多入口为准，避免移动端加载 vxe/TinyMCE 等重型依赖。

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

## 6. 待评审确认的开放问题

1. **移动端形态**：独立 H5（企业微信/浏览器内）还是微信小程序？二者渲染层不同（Vant vs 小程序组件），但共享 FDM 方案都成立，确认后决定渲染器技术栈。
2. **构建形态**：接受 Vite 多入口（推荐），还是必须两个独立仓库/应用？
3. **范围优先级**：先移动"详情/编辑"还是先"查询列表"？方案默认先详情/编辑。
4. **特殊页面清单**：哪些对象需要双端定制（如 `/wlwgl/control` 控制页、`ptgl/sjdx` 等）？请给出优先级。
5. **是否保留 vxe 表单设计器**（`views/test` 的 `show-mobile`）作为配置录入入口，用于可视化维护 `kzxx`？

---

## 附：本轮已落地的前端修复（与移动端方案相关的规则已计入阶段 0）

- `MyForm`：长内容字段（json/clob/text 或 textarea/editor/file/subGrid 等）自动占整行，其余占三分之一——"上报数据占整行"规则已在 PC 生效，将并入 `classifyControl`。
- `common.scss`：`vxe-form--item` 及内层 `min-width:0` + `word-break`，修复编辑/详情页进入即出现横向滚动条。
- `WgglLjq.java`：删除不存在的"采集下发指令" `collect`，删除自写 `str()` 辅助，全部统一用定制版 `MyJSONObject`（`yobj()` 本就返回它）。
- 迁移脚本 `41_wggl_op_fixed_right.sql`：操作列在 `kzxx.kjkz.fixed='right'` 配置化右固定、宽度 320，符合"参数放扩展信息、vxe 原生固定列"的约定。
