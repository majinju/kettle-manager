# 一比一迁移踩坑与配置规则

## 排序

- `sys_sjgl_sjzd.px` 同时决定查询表单字段顺序与列表列顺序（`MySelectGrid` 遍历同一 `zddms`）；**无法独立配置**。冲突时以列表列为准。
- 操作列 `myLbcz` 是虚拟字段（默认 `px=5000` 排最后），**可用 `<DXDM>.kzxx.fields.myLbcz.px` 覆盖移动到第一列**（需重启清缓存）。之前认为不能覆盖是错的。
- 行内按钮顺序由 `kjkz.btns.<key>.px` 决定；**`zdans` 控制直显数量**（默认3），超出进"更多操作"下拉组。参考系统要求下拉组时设 `zdans=3`，全展开设 `zdans=6`。
- **行内按钮 `sfxyxzjl` 必须为 false**：行内按钮作用于当前行，不需要勾选记录；`sfxyxzjl=true` 是批量操作区配置，配到行内会导致点击无响应（如控制弹窗打不开）。
- **按钮配置 `kzxx.kjkz.btns` 是数组**，元素含 `name`（=按钮 key）、`content`、`buttonOptions`；对象格式不生效。"执行"按钮：`clfs=htqq`、`sfgbtc=true`、`params.sys.cllx=<方法名>`。
- 弹窗内按钮用**虚拟字段** `kjlx='$buttons'`，其 `kzxx.kjkz.btns` 同样为数组；不要配在 `cllxkz.update.qxpz`（那是处理类型默认配置，不是表单按钮）。`zdans` 缺失会导致全部按钮不显示（`hqqxlb` 中 `count < undefined` 为 false）。

## 行内按钮 vs 批量按钮

| 位置 | 配置路径 |
|---|---|
| 列表操作列（每行） | 系统参数 `sys_sjgl_dzd`：`zdlb=SYS_SJGL_APPCONFIG`、`dm=<对象DXDM>.kzxx`、`mc`=纯 JSON，`fields.myLbcz.kzxxObj.kjkz.btns` |
| 顶部批量区 | 对象/参数 `cllxkz.select.qxpz.plclLeft` / `plclRight` |

- 系统参数 `mc` 字段是 `Conf.getVal` 的返回值，必须是 JSON；写成中文描述会报 `fastjson offset 1, character X`。
- 按钮 key = `sys.cllx` = 权限后缀；`lx=03` 权限 `dm` 必须为 `<对象authCode>_<key>`，且授权给角色，否则 `tHasAuth`（`index.tsx:771-773` 读 `qxMap[authCode+'_'+cllx]`）过滤掉按钮。**每个要显示的按钮 key 都要单独建权限并授权**，包括 `fzjl`、`pzdx`、`pzzd`。
- **`btns` 格式按位置区分**：列表操作列 `myLbcz.kzxxObj.kjkz.btns` 是**对象**（key=cllx，样例 `docs/knowledge/db/oracle/SJSJ2_DEV.sql` 的 `sjdx.jcxx1`）；表单虚拟字段 `$buttons` 的 `kzxx.kjkz.btns` 是**数组**（元素含 `name`）。两种不能混用，配错格式按钮不显示。
- `buttonOptions.clfs`：`htqq` 后台请求 / `tcck` 弹窗 / `download` / `upload`；`bjqx:true` 需编辑权限；`htqqts` 是否确认；`isshow:false` 隐藏；`tcqp:true` 弹窗穿透。
- 默认按钮 key：`dxjcxx`(查看/详情)、`update`、`delete`、`fzjl`(复制)；顶部批量 `pzdx`(对象配置)、`pzzd`(字段配置)。
- **下拉按钮机制**：`zdans=N` 时直显前 N-1 个，其余进"更多操作"下拉（`vxe-button` + `dropdowns` 插槽）；`cllxkz.select.qxpz.plclLeftZdans/plclRightZdans` 控制顶部批量下拉阈值。
- **权限上下文**：`qxMap` 按当前应用过滤；手动调 `/default` 时若不在对应应用下，`qxMap` 里没有该应用权限，不能直接据此判断按钮配置错误，要看页面 DOM 实际渲染。
- 样例：`docs/cloud/migration/11_row_buttons.sql`；标准下拉机制见 `docs/knowledge/kfsc/系统参数.md` 的 `kjkz.btns`/`zdans`、`qxpz`。

## 字典与控件

- **vxe 双 core 单例（包关系）**：`@majinju/vxe-pc-ui@4.0.38`（按钮/弹窗/表单，源码 `f:/workspace/vxe-pc-ui`）与 `@majinju/vxe-table@4.7.38`（表格，源码 `f:/workspace/vxe-table`）是**互补**关系，都是官方源码的私有 fork（`gf` 远端是官方）。pc-ui 的 `package.json` 依赖 `@vxe-ui/core:^1.0.9`（npm 内嵌 1.0.13），vxe-table 只依赖 pc-ui 但构建时把 core 外置，解析到根 `@vxe-ui/core@4.5.11`。所以运行时是**两个 VxeUI 单例**：`formats`/`renderer`/`setConfig` 全部不互通。不要只升 pc-ui 的 package.json 版本号——必须基于 `f:/workspace/vxe-pc-ui` 源码重构建发布才能统一 core。
- **列表 formatter 列全空（日期/字典列）**：只注册到 pc-ui 的 `VxeUI.formats.add()` 时，表格列从 vxe-table 的 core 查不到 formatter，单元格渲染成全角空格"　"（`$input` 无 formatter 的列正常）。**必须两个 core 实例都注册**：`vxe-extend.tsx` import `VxeUI as CoreVxeUI from '@vxe-ui/core'`，`formats.add(name,{cellFormatMethod})` 与 `renderer.mixin()` 都双注册；`formatterZd` 在无 `xxxMc` 时回退显示 `cellValue`（显示原始 ID 也不要空白）。
- **单元格换行**：`showOverflow: "tooltip"` 写在 `plugins/vxe-table.ts` 但通过 pc-ui core1 的 `VxeUI.setConfig` 写入，表格取 `getConfig().table.showOverflow` 走 core4，值为 null → `.vxe-cell { white-space: pre-line; word-break: break-all }` 换行。**必须同时 `TableCoreUI.setConfig(options)`（从 `@vxe-ui/core` 引入），并在 `MySelectGrid` 的 `gridOptions` 显式写 `showOverflow:"tooltip"`**。浏览器验证 `getComputedStyle(cell).whiteSpace === 'nowrap'`。
- **编辑模式无"取消编辑"按钮**：默认配置 `sjdx.jcxx1` 的 `plclLeft` 含 `bjms`/`qxbj`，但 `hqqxlb()` 用 `tHasAuth(cllx)` 过滤，缺 `<authCode>_qxbj` 权限（`lx=03`）时按钮不显示。建权限后还要按 `02_action_grant.sql` 的模式把 `qxbj`/`plbc` 授权给角色，且 `buttonOptions.params` 必须带 `dxjcxx.cllxkz.select.qxpz.plclLeft.qxbj.buttonOptions.isshow=true`/`bjms.isshow=false` 才能来回切换。样例 `37_edit_mode_permissions.sql`。
- `$select`/`$radio`/`$checkbox` 必须配 `zdzdlb`，否则查询报 `该字典类别不存在{"dm":"..."}`；无字典的字段用 `$input`。
- 关联字段显示名称：SQL 字典 `sys_sjgl_tyzd.lbsql` 返回 `dm`(ID)、`mc`(名称)、`px`，字段绑定 `$select` + `zdzdlb`。样例 `docs/cloud/migration/10_assoc_dict.sql`。
- **枚举字段显示名称**（如 sbxh 存 `3` 显示"有人-EG228"）：从 nocobase `collections:list?fields=name,fields` 的 `uiSchema.enum` 提取 `{value,label}` 映射建成静态字典。**不要猜**——API 返回原始值、页面显示 enum label，两者不同。样例 `docs/cloud/migration/22_field_mapping.sql`。
- **创建人显示**：nocobase `created_by_id=1` 是 Super Admin，但**自建系统没有这个用户**，绝不能伪造 id=1 用户；应把 `created_by_id/updated_by_id` 改成 `varchar(64)` 填真实 sys 用户 ID（`BC5D...`），配字典 `WLWGL_USER` 翻译。样例 `28_fix_creator.sql`。
- **自定义弹窗对象需 authCode 权限**：`findSjdx` SQL 按 `qx.dm=authCode` 且 `qx.sjdx=t.id` 查对象（`libs/myutils-spring-boot-starter/src/main/resources/sql/sjsj.md:7-9`）；弹窗对象（如 WLWGL_KZ）没配 `lx=03` 权限菜单会报"数据对象不唯一"，即使对象表存在。权限记录必须设 `sjdx=<对象id>`。样例 `25_control_auth.sql`。
- **查询区下拉控件必须 `$select`**：`$checkbox` 在查询区渲染成"全选复选框"，`$switch` 渲染成开关，都不是下拉。参考系统布尔字段查询是下拉"是/否"，就用 `$select` + 字典 `dm=true/false, mc=是/否`。
- `$switch` 列表显示依赖后端 `DictManager.zdMcByDm(SYS_COMMON_LJPD, 值)` **写死字典类别**（`DefaultLjq.java:1827-1829`），与字段自己的 `zdzdlb` 无关；改 `SYS_COMMON_LJPD` 会污染全局，**不要为了列表勾选改全局字典**。列表勾选与查询下拉在自研框架无法同时满足时，优先保证查询下拉正确。
- 改字典/字段/系统参数后需重启 app 清**后端**缓存；前端还有**字典缓存**，必须用全新浏览器上下文（playwright-cli close+open）验证，否则会看到已删除的旧字典项（如残留"停用/离线/故障"）。数据库查不到旧项但页面仍显示旧项，就是前端缓存，不是配置错误。

## 字段宽度（开发规范 `docs/knowledge/kfsc/开发规范.md`）

- 字段名称不换行，默认 100；常见固定宽度：多选列 35、序号 50、姓名 75、证件号 150、联系电话 105、有效性 70。
- 帮助文档《数据字段》规则：`zdkd<10000` 列表按配置宽度、其他场景 1/3；`1****` 列表宽度自动，2-3 位为新增/编辑 span，4-5 位为查询 span。
- 导入对象默认 `zdkd=80`，**必须按基准重设**，否则列头换行。基准从参考系统浏览器 `th.getBoundingClientRect().width` 实测。样例 `docs/cloud/migration/18_field_widths.sql`。
- 关联字段（如 nocobase 的 belongsTo）在列表显示为名称，是关联表字段，不是本表列；自建表时要冗余对应字段或配 SQL 字典，否则列缺失。

## 数据对象

- `dxdm` 只是模板 key，不是表名；表名来自 `jtdx`，schema 来自 `dxgs`（空则用载体 `dxgs`）。
- 表名含连字符时把 `jtdx` 写成带反引号值（框架不自动加），并配 `zddrsql` 保证字段刷新。
- 数据对象字段导入：`cllx=insert` 自动读表结构写 `sys_sjgl_sjzd`；`zdmc` 默认等于 `zddm`，需按基准回填中文名。

## 定制动作（MQTT 示例）

- 按钮走行内 `clfs=htqq`，前端 POST `/default`，`sys.cllx=<方法名>` → `DefaultLjq` 子类反射调用。
- payload 按参考系统 customRequest 还原；接口样例 `f:/workspace/nb-cli/custom-requests.json`。
- EMQX HTTP API 发送：`POST {mqtt_api}{mqtt_publish}`，body `{qos,topic,retain,payload,payload_encoding}`，header `Authorization`。
- 框架也有 MQTT 数据载体（`Mqtt.use("mqtt").pub()`），但直连 TCP 端口不通时改用 HTTP API。
- 样例：`services/sjsj/src/main/java/cn/trimdata/sjsj/wlwgl/WgglLjq.java`。
- **复杂定制表单（联动/按钮组/单选）**：配置无法一比一还原时写自定义页面组件（`views/wlwgl/control/index.tsx`），通过 `buttonOptions.dz` + `clfs=tcck` 在 `MySelectGrid` 弹窗中渲染（在 `MySelectGrid` render 的 vxe-modal 里按 `customDz` 条件渲染），不要在 `MyForm` 内部改。
- 前端 axios 封装的 `axios.post(data)` 已自动设 url=`/default`，**不要写成 `axios.post('/default', data)`**，否则后端报"该请求没有设置数据对象信息"。
- 自建表外键字段（如 `created_by_id`）若按原库 int 迁移，存不下本系统 GUID 用户 ID；改 `varchar(64)` 并填真实用户 ID，不要伪造 id=1 用户。
