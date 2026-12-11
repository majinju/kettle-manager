# nocobase V2 物联网管理系统迁移

## 迁移范围与原则

- 仅迁移 V2 页面，来源：`https://trimdata.cn:2002/apps/wlwglpt/admin/dc6h2qz5oj9`。
- 表名统一下划线，全部在 `sjsj2_dev` 自建，不指向原 `wlwglpt` 库。
- 小表全量迁数据；大表迁移 1000 条测试数据（用传/采集/设备原始/总队建筑）。
- 优先配置；同步网关/控制/采集等定制动作走后端 Ljq 定制。
- 建表语句（下划线表名，master 功能）已入库 `docs/deploy/mysql/db/02_iot_tables.sql`（源库 wlwglpt 结构 + 配置增量，mysql 容器首次启动自动执行）；系统配置在 `03_sys_config.sql`（原 48 个配置 SQL 最终态，git 历史可回溯）；配置规则见 `.codebuddy/skills/sjsj-lowcode-config/references/migration-pitfalls.md`。

## 自建表与数据

| 页面 | 自建表 | 迁移数据 |
|---|---|---|
| 网关管理 | zhxf_wlw_wggl | 19（全量） |
| 用传上报 | zhxf_wlw_ycsb | 1000 |
| 小区管理 | zhxf_xtgl_xqgl | 12（全量） |
| 支持型号 | zhxf_xtgl_zczjxh | 37（全量） |
| 数据采集（串口采集） | zhxf_wlw_ckcj | 1000 |
| 设备原始信息 | zhxf_sjjr_sbysxx | 1000 |
| 总队建筑 | buildings | 1000 |

## 逐字段还原基准

| 页面 | 查询字段 | 列表列 | 行内按钮 |
|---|---|---|---|
| 网关管理 | 网关编号/状态/具体位置/小区/所属单位/设备型号 | 网关编号/状态(✓)/具体位置/小区/控制方式/解析方式/所属单位/备注/设备源地址/设备型号/485-1波特率/can1波特率/创建日期/最后修改日期/创建人/安装楼栋/安装楼层 | 查看/编辑/删除/复制/控制/同步网关 |
| 用传上报 | 网关源地址/创建时间/消息描述/部件地址/发送时间 | 命令/消息描述/部件地址/发送时间 | 查看/编辑/删除 |
| 小区管理 | 小区名称/品牌/区划/联系人/联系电话 | 小区名称/型号/品牌/区划/联系人/联系电话 | 查看/编辑/删除 |
| 支持型号 | 类型/操作代码/操作名称 | 备注/类型/操作代码/操作名称 | 查看/编辑/删除 |
| 数据采集 | 小区/主机型号/串口数据/采集端口 | 小区/主机型号/串口数据/采集端口 | 查看/编辑/删除/采集 |
| 设备原始信息 | 设备编号/产品型号/安装区域/源地址 | 设备编号/产品型号/安装区域/具体位置/源地址/楼栋号/楼层/日期 | 查看/编辑/删除 |
| 总队建筑 | 建筑名称/地址/建筑类型名称/社会单位名称/区县名称 | 建筑名称/地址/建筑类型名称/社会单位名称/创建时间/区县名称/建筑编号/状态 | 查看/编辑/删除 |

- 关联字段显示名称：小区→`xqmc`、控制/解析方式→`czmc`、创建人→`yhxm`，用 SQL 字典（`10_assoc_dict.sql`）。
- 状态列 ✓：字段 `kjlx='$switch'`，字典 `SYS_COMMON_LJPD` 加 `true→✓`/`false→空`（`15_status_display.sql`）。
- 行内按钮配在系统参数 `sys_sjgl_dzd`（`11_row_buttons.sql`），不是对象表 kzxx；权限 `lx=03` 命名 `<authCode>_<按钮key>`。

## 菜单层级

```
物联网管理 > 物联网管理(网关管理/用传上报/数据采集)
          > 系统管理(小区管理/支持型号)
          > 数据接入(设备原始信息/总队建筑)
```

## 定制动作（MQTT）

- `WgglLjq.java`：`synGateway`/`control`/`collect`，payload 与 nocobase customRequest 一致（`f:/workspace/nb-cli/custom-requests.json`）。
- 走 EMQX HTTP API `http://192.168.1.25:18834/api/v5/publish`，Authorization 与参考系统一致。
- 浏览器实测：配置真实行后发送成功，返回 payload 与参考一致。

## 浏览器验证（Playwright，192.168.1.25:8096）

- 7 页全部打开正常、无报错；列顺序、关联名称、状态勾选、行内按钮逐项核对通过。
- 大表页面均显示 1000 条测试数据。
- 同步网关接口调用返回"同步网关成功"，payload 正确。

## 逐字段复核修正记录（第二轮）

- **字段宽度**：按参考系统浏览器实测列宽 + 开发规范（`docs/dev/kfsc/开发规范.md`）重设（脚本 `18_field_widths.sql`），网关管理 17 列宽度已对齐（状态70/具体位置150/小区150/控制方式100/解析方式100/所属单位120/备注150/设备源地址120/设备型号100/485-1 150/can1 150/创建日期150/最后修改150/创建人150/安装楼栋100/安装楼层150）。
- **状态查询下拉**：参考系统只有"是/否"；修正为 `$select` + 字典 `WLWGL_ZT`（true→是/false→否），清掉臆测的"停用/离线/故障"项和全局字典污染（`17/19/21/20_status*.sql`）。
- **按钮消失根因**：①缺 `WLWGL_WGGL_fzjl` 权限（复制按钮被 `tHasAuth` 过滤）；②浏览器字典/对象缓存。补权限（`16_add_fzjl_auth.sql`）后用全新浏览器会话验证，6 个按钮全部显示。
- **操作列位置**：已通过 `<DXDM>.kzxx.fields.myLbcz.px=1` 成功移到第一列（之前"无法覆盖"的结论是错的）。
- **前端缓存**：改字典后旧选项会残留在浏览器，必须 close+open 新浏览器会话验证，不能只看数据库。

## 逐字段复核修正记录（第三轮）

- **创建人显示**：原显示 `1`，参考显示 `Super Admin`。从 nocobase `collections:list?fields=name,fields` 拿到 `created_by_id` belongsTo users；补 `id='1'` 映射用户 + SQL 字典（`22_field_mapping.sql`）。浏览器验证显示 Super Admin ✓。
- **设备型号显示**：原显示编号 `3`，参考显示 `有人-EG228`。`sbxh` 是 string+enum（非关联表），从 `uiSchema.enum` 提取 1-5 映射建字典。浏览器验证显示型号名称 ✓。
- **指令/控制方式**：从 `uiSchema.enum` 提取 `zl`(复位/消音/自动/手动/启动/停止)、`kzfs`(协议/按键) 字典并绑定。
- **下拉按钮组**：操作列 `zdans=3`，直显「查看/编辑」，「更多操作」下拉含「删除/复制/控制/同步网关」（浏览器验证 ✓）。
- **控制弹窗**：原点击直接发 MQTT（错误）；参考是打开详情抽屉填指令字段后点「执行」。新建专用对象 `WLWGL_KZ`（复用网关表）+ 控制表单字段 + `$buttons` 虚拟字段「执行/关闭」；网关「控制」按钮改 `clfs=tcck` 指向该对象。浏览器验证：弹窗「控制【网关管理】」→「执行」→确认→后端日志 `control 200 控制成功` ✓。
- **行内按钮 `sfxyxzjl=false`**：配 true 导致下拉里点控制无响应，修正后正常。

## 逐字段复核修正记录（第四轮）

- **创建人**：删除伪造 id=1「Super Admin」用户；把 7 张表 `created_by_id/updated_by_id` 从 int 改为 varchar(64)，填真实 sys 用户 ID（`BC5D...`），浏览器显示"系统管理员" ✓。
- **详情/编辑弹窗为空**：根因是按钮配了 `buttonOptions.dxjcxx` 导致重新加载空 obj；删除该配置后弹窗正确显示行数据 ✓（`29_fix_detail_buttons.sql`）。
- **默认按钮**：操作列直显「控制/同步网关」，其余进「更多操作」下拉 ✓（`30_control_page.sql`）。
- **控制界面一比一**：参考系统实测——协议模式6个指令（复位/消音/自动/手动/启动/停止）单选 + 5个数字/文本字段；按键模式11个按键（运行状态/火警/故障/屏蔽/监管/启停/反馈/延时/主电故障/备电故障/总线故障）。配置无法还原联动与 flex 按钮组，定制 `views/wlwgl/control/index.tsx`，通过 `buttonOptions.dz` + `clfs=tcck` 在 MySelectGrid 弹窗渲染。浏览器验证：切换按键→点"火警"→执行→"执行成功"，后端日志 `control 200 控制成功` ✓。

## 已知差异（源于 nocobase 关联字段机制）

- 查询字段顺序与列表列共用 `px`，无法独立排序。

## 逐字段复核修正记录（第六轮：双 core / 换行 / 列顺序 / 编辑模式）

- **vxe 包关系查证**：`@majinju/vxe-pc-ui@4.0.38`（源码 `f:/workspace/vxe-pc-ui`，`gf` 远端官方 `x-extends/vxe-pc-ui`）与 `@majinju/vxe-table@4.7.38`（源码 `f:/workspace/vxe-table`，`gf` 远端官方 `xuliangzhan_admin/vxe-table`）是**互补**的独立包，不是替代。pc-ui 声明 `@vxe-ui/core:^1.0.9`（内嵌 1.0.13），vxe-table 构建时把 core 外置到根 4.5.11，故运行时两个 VxeUI 单例，`formats`/`renderer`/`setConfig` 互不共享。要统一只能基于源码重构建 pc-ui，不能只改 `package.json`。
- **换行根因**：`showOverflow:"tooltip"` 只写到 pc-ui core1，表格从 core4 取到 null → `pre-line` 换行。修复 `plugins/vxe-table.ts` 同时 `TableCoreUI.setConfig(options)`、`MySelectGrid/index.tsx` gridOptions 显式 `showOverflow:"tooltip"`。浏览器验证：列头全 36px、单元格 `white-space: nowrap` ✓。
- **列顺序**：按参考系统 `f:/workspace/nb-cli/v2-wggl-full.json` 的 `TableColumnModel.sortIndex` 重排（`36_wggl_reference_order.sql`）：网关编号→设备型号→状态→具体位置→安装楼栋→小区→所属单位→备注→设备源地址→can1→485-1→创建日期→最后修改日期→控制方式→解析方式→创建人→安装楼层。创建/修改时间从最前移到中间靠后，与参考一致 ✓。
- **编辑模式无取消按钮**：缺 `WLWGL_WGGL_qxbj`/`plbc` 权限（`37_edit_mode_permissions.sql` 建权限+授权）。浏览器验证：点"编辑模式"后出现"保存/取消编辑"且"编辑模式"消失；点"取消编辑"后回切 ✓。

## 逐字段复核修正记录（第五轮：空字段 / 关联列）

- **列表多列显示全角空格"　"（创建日期/创建人/设备型号/状态/小区等）**：根因不是后端数据或字典，而是 `@majinju/vxe-pc-ui` 内置 `@vxe-ui/core@1.x`，`@majinju/vxe-table` 用独立 `@vxe-ui/core@4.x`，两个 `VxeUI.formats` store 不互通；formatter 只注册在 pc-ui core，表格列从 vxe-table core 查不到就渲染空。修复 `plugins/vxe-extend.tsx`：两个 core 都注册 `formats.add`/`renderer.mixin`，`formatterZd` 无 `xxxMc` 时回退 `cellValue`。浏览器验证网关页：创建日期、创建人"系统管理员"、设备型号"有人-EG228"、状态"否"、小区"测试小区1"、解析方式"利达CAN"、控制方式"利达主机"、所属单位"安畅"全部显示 ✓。
- **按键字典 11 → 55 项**：从参考系统 `dictionary` 的 `ajzl` 导出 55 项（`docs/migration/ref_ajzl_keys.txt`），前端 `KEY_OPTIONS` 已同步；浏览器验证控制弹窗切到按键模式含"运行状态/火警/…/F9"全部按键 ✓。
- **所属单位显示 ID**：建 `zhxf_xtgl_dw` 单位表（测试部门/客户单位/安畅）+ `WLWGL_SSDW` 字典（`33_full_align.sql`），浏览器显示"安畅"而非 `373532645457920` ✓。
- **用传上报关联列不显示**：`34_ycsb_assoc.sql` 已回填 `jtwz/azld/azlc/xqId/wgbh` 数据，但字段配置 `lbzs` 仍为 0；`35_ycsb_columns.sql` 把 5 列设为 `lbzs=1` 并重排 px，重启 app 后浏览器验证：网关编号 `10000010000c`、具体位置"金州苑三期消控室"、安装楼栋 1、安装楼层 3、小区"金州苑三期"全部显示 ✓。
- **数据采集页**：浏览器验证 6 列（序号/小区/主机型号/串口数据/采集端口/操作）正常，小区显示"高科观澜一期" ✓。
- 备注 / can1波特率 / 485-1波特率 全表 19 条源数据本身就为空（`bz=0, canBtl=0, btl_485_1=0`），与参考系统一致，非配置问题。
