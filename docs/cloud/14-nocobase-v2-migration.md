# nocobase V2 物联网管理系统迁移

## 迁移范围与原则

- 仅迁移 V2 页面，来源：`https://trimdata.cn:2002/apps/wlwglpt/admin/dc6h2qz5oj9`。
- 表名统一下划线，全部在 `sjsj2_dev` 自建，不指向原 `wlwglpt` 库。
- 超过 1 万行的表只建结构、不复制数据；小表（网关 19 / 小区 12 / 支持型号 37）迁移数据。
- 优先配置；同步网关/控制/采集等 nocobase 定制动作走后端 Ljq 定制。
- 迁移 SQL 归档在 `docs/cloud/migration/`。

## 自建表与数据对象

| 页面 | 菜单 dm | 自建表 jtdx | 迁移数据 |
|---|---|---|---|
| 网关管理 | WLWGL_WGGL | zhxf_wlw_wggl | 19 |
| 用传上报 | WLWGL_YCSB | zhxf_wlw_ycsb | 否（88 万行） |
| 小区管理 | WLWGL_XQGL | zhxf_xtgl_xqgl | 12 |
| 支持型号 | WLWGL_ZCZXH | zhxf_xtgl_zczjxh | 37 |
| 数据采集（串口采集） | WLWGL_CJCJ | zhxf_wlw_ckcj | 否（442 万行） |
| 设备原始信息 | WLWGL_SBYSXX | zhxf_sjjr_sbysxx | 否（1 万行） |
| 总队建筑 | WLWGL_BUILDINGS | buildings | 否（11 万行） |

7 个对象统一 `dxzt=default`、`dxgs=sjsj2_dev`、`jtdx` 为下划线表名（无反引号）。原库带连字符表名 `zhxf-wlw-wggl` / `zhxf-xtgl-xqgl` 在自建时改为下划线。

## 菜单层级（按集合 title 前缀还原）

```
物联网管理（应用根 WLWGL）
├─ 物联网管理  WLWGL_WLW
│  ├─ 网关管理  WLWGL_WGGL
│  ├─ 用传上报  WLWGL_YCSB
│  └─ 数据采集  WLWGL_CJCJ
├─ 系统管理    WLWGL_XTGL
│  ├─ 小区管理  WLWGL_XQGL
│  └─ 支持型号  WLWGL_ZCZXH
└─ 数据接入    WLWGL_SJJR
   ├─ 设备原始信息  WLWGL_SBYSXX
   └─ 总队建筑      WLWGL_BUILDINGS
```

分组节点 `lx=02`，页面 `lx=01`，按钮 `lx=03`；均按 `fqx` 指向父节点。

## 字段配置

按 nocobase 导出的 `uiSchema.title` 与页面 schema 配置 `sys_sjgl_sjzd`：

| 页面 | 查询字段 | 列表字段 |
|---|---|---|
| 网关管理 | 网关编号/设备型号/状态/具体位置/小区/所属单位 | 创建时间/最后更新时间/创建人/网关编号/备注/设备型号/状态/具体位置/安装楼栋/安装楼层/小区/can1波特率/485-1波特率/设备源地址/解析方式/控制方式/所属单位 |
| 用传上报 | 网关源地址/创建时间/消息描述/部件地址/发送时间/网关设备 | 命令/消息描述/部件地址/发送时间 |
| 小区管理 | 小区名称/品牌/区划/联系人/联系电话 | 小区名称/联系人/联系电话/品牌/型号/区划 |
| 支持型号 | 类型/操作代码/操作名称 | 备注/类型/操作代码/操作名称 |
| 数据采集 | 小区/主机型号/串口数据/采集端口/创建时间 | 小区/主机型号/串口数据/采集端口 |
| 设备原始信息 | 设备编号/产品型号/安装区域/源地址 | 设备编号/产品型号/安装区域/具体位置/源地址/楼栋号/楼层/日期 |
| 总队建筑 | 建筑名称/地址/建筑类型名称/社会单位名称/区县名称/街道名称/建筑编号 | 建筑名称/地址/建筑类型名称/社会单位名称/创建时间/区县名称/建筑编号/状态 |

所有字段 `zdmc` 为中文。下拉字段必须配 `zdzdlb`（字典类别），否则查询时报"该字典类别不存在"；无对应字典的字段统一用 `$input`。已建字典 `WLWGL_ZT`（网关状态）、`WLWGL_YWLX`（业务类型）。

## 定制动作

后端 `services/sjsj/src/main/java/cn/trimdata/sjsj/wlwgl/WgglLjq.java`（`@Service("WgglLjq")` + `@Scope("prototype")`）：

- `synGateway` 同步网关、`control` 控制、`collect` 采集，均通过 `HttpUtil` POST MQTT HTTP API，topic `common/wggl`。
- MQTT 地址从系统参数读取：`wlwgl.mqtt.api`、`wlwgl.mqtt.publish`、`wlwgl.mqtt.auth`。
- 对象 `ljq` 配全类名；按钮配在对象 `kzxx.cllxkz.select.qxpz.plclLeft`；权限 `lx=03` 并授权。
- 前端点击 → `POST /sjsj-ht/default` `sys.cllx=<方法名>` → 反射调用，无需改通用组件。

## 浏览器验证（Playwright，192.168.1.25:8096）

7 个页面全部打开正常，无报错：

| 页面 | 菜单层级 | 查询字段 | 列表字段 | 数据 |
|---|---|---|---|---|
| 网关管理 | ✓ | 6 | 17 | 19 条 |
| 用传上报 | ✓ | 6 | 4 | 0（未迁数据） |
| 小区管理 | ✓ | 5 | 6 | 12 条 |
| 支持型号 | ✓ | 3 | 4 | 37 条 |
| 数据采集 | ✓ | 5 | 4 | 0（未迁数据） |
| 设备原始信息 | ✓ | 4 | 8 | 0（未迁数据） |
| 总队建筑 | ✓ | 8 | 8 | 0（未迁数据） |

网关管理定制按钮（同步网关/控制/采集）已渲染；接口调用返回"未配置 MQTT 参数"，证明后端逻辑已接通。

## 待确认

- 4 张大表按约束未迁数据，页面显示 0 条；如需与参考系统数据一致需放宽约束。
- MQTT HTTP API 地址/认证未提供，定制动作需填入系统参数后才可实际下发。
- 参考系统浏览器会话无法复用，字段/按钮基准来自 `f:/workspace/nb-cli` 导出 schema；如需逐字段视觉比对需提供登录凭据。
