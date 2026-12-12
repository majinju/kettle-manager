---
name: sjsj-lowcode-config
description: 数据世界（sjsj）低代码配置流程。用于把数据库表落成数据对象、配置字段/字典/菜单/图标/权限/帮助文档，以及判断何时改用后端拦截器、定制接口或自定义页面。适用于新增业务表、迁移旧系统页面、复刻配置样例等任务。
---

# 数据世界配置

## 使用原则

- 先配置，后定制。顺序：数据对象/字段/字典/SQL 模板 → 菜单权限 → 帮助文档 → 拦截器 → 定制接口 → 自定义页面。
- AI 操作优先调用后端接口或 Service，不走页面点击；页面按钮只是同一后端的入口。
- 数据问题在后端解决；定制逻辑尽量通用化，通过参数控制。
- 字段配置表是 `sys_sjgl_sjzd`，不是 `sys_sjgl_zdsz`。

## 主流程

### 1. 准备载体与字典

1. 确认业务表所在数据载体：查 `sys_sjgl_sjzt` 的 `dm/ljc/dxgs`。
2. 需要下拉/单选/复选时，先建 `sys_sjgl_tyzd`；复杂 SQL 字典用 `lbsql`。
3. 字段导入模板在 `sys_sjgl_dzd`：`DEFAULT.dis.mysql` / `DEFAULT.dis.oracle` 读表结构，`DEFAULT.fzzd` 复制默认字段。

### 2. 导入对象（建数据对象）

优先走统一入口 `POST /sjsj-ht/default`：

```json
{
  "sjdx": {"dxdm": "SYS_SJGL_SJDX"},
  "sys": {"cllx": "insert"},
  "yobj": {
    "dxdm": "BUSI_XXX", "dxmc": "业务对象", "dxzt": "default",
    "dxztlx": "mysql", "jtdx": "busi_xxx", "zjzd": "id",
    "dxgs": "SELECT * FROM busi_xxx", "yxx": "1"
  }
}
```

- 后端入口：`IndexController#data` → `LjqManager.data` → `SjdxLjq#insert`。
- `SjdxLjq#impFields` 自动读表结构并写 `sys_sjgl_sjzd`；`cllx=dis` 可先预览字段导入 SQL。
- Spring 内等价调用：`LjqManager.data(myParams)`；不要绕过它直接写库，以免丢权限、缓存和事务链路。
- 反向能力：`SjdxLjq#scdxst` 可按对象/字段配置生成表。

### 3. 配置对象与字段

- 对象主表 `sys_sjgl_sjdx`：重点 `dxdm/dxmc/dxzt/jtdx/zjzd/qxzd/ljq/zddrsql/sqlmb/kzxx`。
- 字段表 `sys_sjgl_sjzd`：重点 `zddm/zdmc/kjlx/zdzdlb/cxzs/xzzs/bjzs/yxbj/px/kzxx`。
- `kzxx` 是扩展 JSON：
  - `yzgz`：非空、长度、正则、数字/日期、字典校验 `zdpd`。
  - `zhgz`：去空格、大小写、字典替换、时间格式。
  - `cllxkz.insert/update/select`：`show/readonly/disabled/default/putobj/myHelp`。
  - `kjkz`：`className/treeNode/align/span/btns/itemRender`。
  - `sxkz`：从页面 `myData` 复制属性，实现字段联动。
- 样例来源：`src/views/test/test.tsx` 里的 `SYS_SJGL_SJDX` 接口返回，覆盖 `$input/$select/$checkbox/$switch/MySelectGrid`、字典校验、重复校验、虚拟字段等写法。

### 4. 配菜单、按钮、图标、权限

- 菜单/按钮在 `sys_qx_qxxx`：`dm/mc/dz/dzlx/sjdx/tb/kzxx/px`。
- 菜单图标字段是 `tb`，例：`KFZFW_SJTJ` 用 `fa fa-bar-chart-o`；前端由 `router.ts` → `meta.icon` → `MenuItem` 渲染。
- 图表展示在对象 `kzxx.lbymkz.my-lbms`（如 `SYS_LOG_FWZR_MKTJ`），前端 `MySelectGrid` 读 `cllxkz.select.lbmskz`。
- 授权：`sys_qx_jsxx` / `sys_qx_jsqxgl` / `sys_qx_yhxx` / `sys_qx_yhjsgl`。
- 叶子菜单 `dzlx=01` 且存在 `views${dz}/index.tsx|vue` 时走自定义页面，否则走通用 `Sjdx` 页面。

### 5. 帮助文档

- 右上角问号来自系统 `kzxx.myHelp`，点击后用 `QTQX_WDGL` 打开文档查看页。
- 文档正文在 `sys_sjgl_grbj`（`nr` 为 Markdown，`sjbj` 为父节点），评论在 `sys_wdgl_pl`。
- 配新系统帮助时，在 `sys_qx_app` 的系统 `kzxx` 写入文档 ID。

### 6. 定制分层

按顺序降级，不反向升级：

1. **配置层**：对象、字段、字典、SQL 模板、菜单、帮助文档。
2. **拦截器层**：`DefaultLjq` 子类，如 `Demo/XxxxLjq`；在对象 `ljq` 字段填完整类路径。可重写 `select/insert/update`，调用 `LjqManager.jcxxByDxdm` 与 `LjqManager.data`。
3. **定制接口层**：`@RestController` + `@AMyParams`，路径 `/custom/**`；样例 `Demo/controller/TyzdController`。仍建议优先用拦截器保留穿透等机制。
4. **自定义页面层**：在 `src/views/` 下建页面，并通过 `sys_qx_qxxx.dz` 指向它；样例 `src/views/kfzfw/custom/demo/index.vue`。

### 7. 一比一还原旧系统（逐字段核对）

- 基准来自页面 schema/UI 导出，不靠截图猜；逐页列"查询字段顺序、列表列顺序、控件类型、字典/关联显示、行内按钮顺序"。
- **查询字段与列表列共用 `sys_sjgl_sjzd.px` 排序**，无法独立配置；两者顺序不一致时以列表列为主，并在交付说明中标注。
- 关联字段显示名称（如 ID→小区名）：建 SQL 字典（`sys_sjgl_tyzd.lbsql` 返回 `dm/mc/px`），字段 `kjlx='$select'` + `zdzdlb=<字典dm>`。
- 状态勾选显示：`kjlx='$switch'`，字典项的 `dm` 必须与真实值一致（如 `true/false`，不是 `1/0`）。
- 行内按钮（操作列）配在**系统参数** `sys_sjgl_dzd`：`zdlb='SYS_SJGL_APPCONFIG'`、`dm='<对象DXDM>.kzxx'`、`mc` 必须是纯 JSON（key `fields.myLbcz.kzxxObj.kjkz.btns`）。配在对象表 `kzxx` 无效；`mc` 写中文会报 fastjson 解析错。
- 批量区按钮在 `cllxkz.select.qxpz.plclLeft`；两者位置不同，不要混用。
- 详细规则：`references/migration-pitfalls.md`。

## 验证清单

- 用 `/default` 查询新对象，确认 `sys_sjgl_sjdx` 与 `sys_sjgl_sjzd` 均有记录。
- 用 `sys.cllx=dxjcxx` 取对象信息，检查字段 `kzxx` 是否按预期渲染。
- **浏览器逐字段核对**：查询字段顺序、列表列顺序、控件表现、字典/关联显示、行内按钮顺序，逐项与基准比对。
- 改对象/字典/系统参数后重启 app 清缓存再验证；仅构建部署不算验证。
- 定制后确认通用能力未丢：穿透、权限、分页、导入导出。

## 参考

- `references/config-reference.md`：系统表、字段含义、配置优先级。
- `references/examples.md`：HTTP 样例、字段配置样例、图标与定制样例。
- `references/migration-pitfalls.md`：一比一迁移踩坑（按钮/字典/排序/缓存/MQTT）。
