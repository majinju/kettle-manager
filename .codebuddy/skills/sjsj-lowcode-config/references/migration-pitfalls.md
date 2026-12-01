# 一比一迁移踩坑与配置规则

## 排序

- `sys_sjgl_sjzd.px` 同时决定查询表单字段顺序与列表列顺序（`MySelectGrid` 遍历同一 `zddms`）；**无法独立配置**。冲突时以列表列为准。
- 操作列 `myLbcz` 是虚拟字段（默认 `px=5000` 排最后），**可用 `<DXDM>.kzxx.fields.myLbcz.px` 覆盖移动到第一列**（需重启清缓存）。之前认为不能覆盖是错的。
- 行内按钮顺序由 `kjkz.btns.<key>.px` 决定，`zdans` 控制直显数量，超出进"更多操作"。`zdans` 缺失会导致全部按钮不显示（`hqqxlb` 中 `count < undefined` 为 false）。

## 行内按钮 vs 批量按钮

| 位置 | 配置路径 |
|---|---|
| 列表操作列（每行） | 系统参数 `sys_sjgl_dzd`：`zdlb=SYS_SJGL_APPCONFIG`、`dm=<对象DXDM>.kzxx`、`mc`=纯 JSON，`fields.myLbcz.kzxxObj.kjkz.btns` |
| 顶部批量区 | 对象/参数 `cllxkz.select.qxpz.plclLeft` / `plclRight` |

- 系统参数 `mc` 字段是 `Conf.getVal` 的返回值，必须是 JSON；写成中文描述会报 `fastjson offset 1, character X`。
- 按钮 key = `sys.cllx` = 权限后缀；`lx=03` 权限 `dm` 必须为 `<对象authCode>_<key>`，且授权给角色，否则 `tHasAuth`（`index.tsx:771-773` 读 `qxMap[authCode+'_'+cllx]`）过滤掉按钮。**每个要显示的按钮 key 都要单独建权限并授权**，包括 `fzjl`、`pzdx`、`pzzd`。
- `kjkz.btns` 是**对象**（key=cllx），不是数组。标准样例：全局 `sjdx.jcxx1.fields.myLbcz.kzxxObj.kjkz.btns`（`docs/db/mysql/sjsj2_dev.sql` 中 `dm='sjdx.jcxx1'`），含 `update/delete/dxjcxx/fzjl`，`zdans=3`。
- `buttonOptions.clfs`：`htqq` 后台请求 / `tcck` 弹窗 / `download` / `upload`；`bjqx:true` 需编辑权限；`htqqts` 是否确认；`isshow:false` 隐藏；`tcqp:true` 弹窗穿透。
- 默认按钮 key：`dxjcxx`(查看/详情)、`update`、`delete`、`fzjl`(复制)；顶部批量 `pzdx`(对象配置)、`pzzd`(字段配置)。
- **下拉按钮机制**：`zdans=N` 时直显前 N-1 个，其余进"更多操作"下拉（`vxe-button` + `dropdowns` 插槽）；`cllxkz.select.qxpz.plclLeftZdans/plclRightZdans` 控制顶部批量下拉阈值。
- **权限上下文**：`qxMap` 按当前应用过滤；手动调 `/default` 时若不在对应应用下，`qxMap` 里没有该应用权限，不能直接据此判断按钮配置错误，要看页面 DOM 实际渲染。
- 样例：`docs/cloud/migration/11_row_buttons.sql`；标准下拉机制见 `docs/kfsc/系统参数.md` 的 `kjkz.btns`/`zdans`、`qxpz`。

## 字典与控件

- `$select`/`$radio`/`$checkbox` 必须配 `zdzdlb`，否则查询报 `该字典类别不存在{"dm":"..."}`；无字典的字段用 `$input`。
- 关联字段显示名称：SQL 字典 `sys_sjgl_tyzd.lbsql` 返回 `dm`(ID)、`mc`(名称)、`px`，字段绑定 `$select` + `zdzdlb`。样例 `docs/cloud/migration/10_assoc_dict.sql`。
- **查询区下拉控件必须 `$select`**：`$checkbox` 在查询区渲染成"全选复选框"，`$switch` 渲染成开关，都不是下拉。参考系统布尔字段查询是下拉"是/否"，就用 `$select` + 字典 `dm=true/false, mc=是/否`。
- `$switch` 列表显示依赖后端 `DictManager.zdMcByDm(SYS_COMMON_LJPD, 值)` **写死字典类别**（`DefaultLjq.java:1827-1829`），与字段自己的 `zdzdlb` 无关；改 `SYS_COMMON_LJPD` 会污染全局，**不要为了列表勾选改全局字典**。列表勾选与查询下拉在自研框架无法同时满足时，优先保证查询下拉正确。
- 改字典/字段/系统参数后需重启 app 清**后端**缓存；前端还有**字典缓存**，必须用全新浏览器上下文（playwright-cli close+open）验证，否则会看到已删除的旧字典项（如残留"停用/离线/故障"）。数据库查不到旧项但页面仍显示旧项，就是前端缓存，不是配置错误。

## 字段宽度（开发规范 `docs/kfsc/开发规范.md`）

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
