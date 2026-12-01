# 一比一迁移踩坑与配置规则

## 排序

- `sys_sjgl_sjzd.px` 同时决定查询表单字段顺序与列表列顺序（`MySelectGrid` 遍历同一 `zddms`）；**无法独立配置**。冲突时以列表列为准。
- 操作列 `myLbcz` 是虚拟字段，`px` 由框架内置（5000，排最后），系统参数 `fields.myLbcz.px` 覆盖无效；**无法把操作列移到第一列**。参考系统操作列在第一列时属平台能力差异。
- 行内按钮顺序由 `kjkz.btns.<key>.px` 决定，`zdans` 控制直显数量，超出进"更多操作"。

## 行内按钮 vs 批量按钮

| 位置 | 配置路径 |
|---|---|
| 列表操作列（每行） | 系统参数 `sys_sjgl_dzd`：`zdlb=SYS_SJGL_APPCONFIG`、`dm=<对象DXDM>.kzxx`、`mc`=纯 JSON，`fields.myLbcz.kzxxObj.kjkz.btns` |
| 顶部批量区 | 对象/参数 `cllxkz.select.qxpz.plclLeft` / `plclRight` |

- 系统参数 `mc` 字段是 `Conf.getVal` 的返回值，必须是 JSON；写成中文描述会报 `fastjson offset 1, character X`。
- 按钮 key = `sys.cllx` = 权限后缀；`lx=03` 权限 `dm` 必须为 `<对象authCode>_<key>`。
- `buttonOptions.clfs`：`htqq` 后台请求 / `tcck` 弹窗；`bjqx:true` 需编辑权限；`htqqts` 是否确认。
- 默认按钮 key：`dxjcxx`(查看/详情)、`update`、`delete`、`fzjl`(复制)。用 `isshow:false` 隐藏，`px` 调序。
- 样例：`docs/cloud/migration/11_row_buttons.sql`。

## 字典与控件

- `$select`/`$radio`/`$checkbox` 必须配 `zdzdlb`，否则查询报 `该字典类别不存在{"dm":"..."}`；无字典的字段用 `$input`。
- 关联字段显示名称：SQL 字典 `sys_sjgl_tyzd.lbsql` 返回 `dm`(ID)、`mc`(名称)、`px`，字段绑定 `$select` + `zdzdlb`。样例 `docs/cloud/migration/10_assoc_dict.sql`。
- `$switch` 列表显示依赖后端 `DictManager.zdMcByDm(SYS_COMMON_LJPD, 值)` **写死字典类别**；字典项 `dm` 必须与真实值一致（如 `true/false`），`mc` 设为 `✓`/空即可显示勾选。配其他字典类别无效，否则显示原值。样例 `docs/cloud/migration/15_status_display.sql`。
- 改字典/字段/系统参数后需重启 app 清缓存。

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
