# nocobase V2 物联网管理系统迁移

## 迁移范围

- 仅迁移 V2 的 7 个页面，来源：`https://trimdata.cn:2002/apps/wlwglpt/admin/dc6h2qz5oj9`。
- 数据量超过 1 万行的表不复制数据，数据对象直接指向原 `wlwglpt` 库查询。
- 优先配置实现，不能配置的定制动作（同步网关/控制/采集）后续单独开发。

## 已完成配置（数据库 `sjsj2_dev`，环境 `192.168.1.25`）

| 页面 | 菜单 dm | 数据对象 dxdm | 物理表 jtdx | 验证记录数 |
|---|---|---|---|---|
| 网关管理 | WLWGL_WGGL | WLWGL_WGGL | `` `zhxf-wlw-wggl` `` | 19 |
| 用传上报 | WLWGL_YCSB | WLWGL_YCSB | zhxf_wlw_ycsb | 903352 |
| 小区管理 | WLWGL_XQGL | WLWGL_XQGL | `` `zhxf-xtgl-xqgl` `` | 12 |
| 支持型号 | WLWGL_ZCZXH | WLWGL_ZCZXH | zhxf_xtgl_zczjxh | 37 |
| 数据采集 | WLWGL_CJCJ | WLWGL_CJCJ | zhxf_wlw_ckcj | 4608232 |
| 设备原始信息 | WLWGL_SBYSXX | WLWGL_SBYSXX | zhxf_sjjr_sbysxx | 10605 |
| 总队建筑 | WLWGL_BUILDINGS | WLWGL_BUILDINGS | buildings | 120536 |

- 数据载体 `sys_sjgl_sjzt`：dm=`wlwglpt`，JDBC 指向 `192.168.1.25:3306/wlwglpt`。
- 应用 `sys_qx_app`：dm=`wlwgl`，`sjy=default,wlwglpt`，菜单挂在根 `WLWGL`（图标 `fa fa-cogs`）。
- 7 个页面菜单 + 56 条按钮权限（select/insert/update/delete/import/export/dxjcxx/bjms）+ 管理员角色授权。
- 字段由导入对象功能生成到 `sys_sjgl_sjzd`；网关/小区/用传/支持型号的字段中文名按 nocobase `uiSchema.title` 回填。

## 关键问题与修复

1. **页面空白**：通用 `Sjdx` 组件仅在 `dzlx!=='01'` 时用 `authCode` 加载数据对象。7 个页面菜单原配 `dzlx=01`，已改为 `dzlx=03`（`web/sjsj-vue3-ts/src/components/Sjdx/index.tsx:135-143`）。
   - 通用数据对象菜单标准配置：`lx=01, dzlx=03, dz=NULL, sjdx=<对象GUID>`；只有自定义页面才用 `dzlx=01` + `dz`。
2. **SQL 语法错误**：`jtdx=zhxf-wlw-wggl` 含连字符，框架 `DefaultLjq.getSql()` 原样拼接表名不加反引号。已将 2 个连字符表的 `jtdx` 改为带反引号值，并配置 `zddrsql` 保证字段刷新仍可按原表名查元数据。
3. **对象缓存**：后端按 `authCode` 缓存 `SysSjglSjdx`，配置变更后需重启 app。

## 浏览器验证（Playwright，192.168.1.25:8096）

- 7 个页面全部打开成功，列表数据正常，无错误弹窗。
- 网关管理：新建表单、详情表单可打开，中文字段标签生效，数据回显正确。
- 菜单往返切换（网关管理 ↔ 用传上报）：标签激活正确，数据正常刷新，无遮挡。

## 待办

- 定制动作：同步网关、控制、采集等 nocobase 按钮对应后端逻辑，需定制开发。
- 数据采集/设备原始信息/总队建筑字段中文名未回填（无对应 nocobase 字段导出文件）。
