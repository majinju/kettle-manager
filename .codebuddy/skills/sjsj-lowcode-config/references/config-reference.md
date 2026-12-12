# 配置参考

## 表与流程

| 顺序 | 表 | 用途 |
|---|---|---|
| 0 | `sys_qx_app` | 应用/系统，`kzxx.myHelp` 指向右上角帮助文档 |
| 0 | `sys_sjgl_sjzt` | 数据载体，`dm/ljc/dxgs` |
| 1 | `sys_sjgl_dzd` | 大字典与 SQL 模板：`DEFAULT.dis.mysql` / `DEFAULT.dis.oracle` / `DEFAULT.fzzd` |
| 1 | `sys_sjgl_tyzd` | 统一字典，`lbsql` 支持 SQL 字典 |
| 2 | `sys_sjgl_sjdx` | 数据对象主表 |
| 3 | `sys_sjgl_sjzd` | 字段配置表（注意不是 `sys_sjgl_zdsz`） |
| 4 | `sys_sjgl_xtcs` | 系统参数默认值 |
| 5 | `sys_qx_qxxx` | 菜单/按钮/权限，`dz/dzlx/tb/sjdx/kzxx` |
| 6 | `sys_qx_jsxx`、`sys_qx_jsqxgl`、`sys_qx_yhxx`、`sys_qx_yhjsgl` | 角色、用户授权 |
| 7 | `sys_sjgl_grbj`、`sys_wdgl_pl` | 帮助文档正文、评论 |

## 关键代码位置

- 统一入口：`myutils-spring-boot-starter/.../web/IndexController.java` → `LjqManager.data(MyParams)`。
- 对象分派：`LjqManager.java` 中 `125-184`；按对象配置的 `ljq` 类 > 对象代码 Bean > 默认拦截器。
- 导入对象与字段：`sjsj/ljq/sjgl/SjdxLjq.java`：`insert` → `impFields` → `impFieldsDB` → `crzd`。
- 反向生成表：`SjdxLjq#scdxst`。
- 字段模板：`sys_sjgl_dzd` 中 `DEFAULT.dis.mysql`（读 information_schema）、`DEFAULT.fzzd`（复制默认字段）。
- 配置优先级：`sjsj/doc/kfsc/系统参数.md`：**代码实现 > 对象配置 > 默认配置2 > 前端传入 > 默认配置1**。
- 字段扩展配置：同文件 `264-491`；`yzgz/zhgz/cllxkz/kjkz/sxkz`。
- 前端页面自动发现：`router.ts` 用 `import.meta.glob('@/views/**/**.vue|tsx')`；`dzlx=01` 且是叶子时按 `dz` 找 `views${dz}/index.vue|tsx`。

## 数据对象字段要点

- `sys_sjgl_sjdx`：`dxdm/dxmc/dxzt/jtdx/zjzd/qxzd/ljq/zddrsql/sqlmb/kzxx`。
- `sys_sjgl_sjzd`：`zddm/zdmc/px/kjlx/zdkd/cxzs/xzzs/bjzs/yxbj/zdzdlb/kzxx/yszddm`。
- `kzxx.yzgz`：`notNull/length/zzbds/number/date/sfzh/email/zd/zdpd/tmpl`。
- `kzxx.zhgz`：去空格、大小写、字典替换、时间格式。
- `kzxx.cllxkz.{insert,update,select}`：`show/readonly/disabled/default/putobj/myHelp`。
- `kzxx.kjkz`：`className/treeNode/align/span/btns/itemRender`。
- `kzxx.sxkz`：从页面 `myData` 复制属性，做字段联动。

## 图标与图表

- 菜单图标：`sys_qx_qxxx.tb`，如 `KFZFW_SJTJ` 的 `fa fa-bar-chart-o`；前端 `router.ts` → `meta.icon` → `MenuItem`。
- 列表/图表展示：对象 `kzxx.lbymkz.my-lbms`（如 `SYS_LOG_FWZR_MKTJ`），前端 `MySelectGrid` 读 `cllxkz.select.lbmskz`。

## 帮助文档要点（来自系统内 `sys_sjgl_grbj`）

- 右上角问号：`Home/index.tsx` 读当前系统 `kzxx.myHelp`，`POST /default`：`sys.authCode=QTQX_WDGL`、`cllx=dxjcxx`，`initPage(...,{ckwd:id})`。
- 正文：`sys_sjgl_grbj`（`nr` Markdown，`bt` 标题，`sjbj` 父节点）；评论 `sys_wdgl_pl`；权限过滤 `WdglLjq`。
- **数据对象 SQL 模板参数**：`sql.selectField/from/whereStr/authWhere/orderBy/defaultSql`、`sjdx`、`fields`、`yobj`、`obj`、`user`、`user.jgxx/qxMap`、`czrz`；模板方法 `FNP.su/du/mu/mydb/json/ju/um/conf/dict/sfzh/typeu/jdw`。
- **扩展信息 kzxx 超 4000 字**时，改在大字典配置 `dm='<对象DXDM>.kzxx'`，`mc` 存 JSON（`Conf.getVal` 读 mc）；行内按钮就用了这种方式。
- **字段宽度**：`<10000` 列表按配置宽度、其他场景 1/3；`1****` 列表宽度自动，2-3 位为新增/编辑 span，4-5 位为查询 span。
- **虚拟字段**：列表选择、列表序号、列表操作（`myLbcz`）均为虚拟字段，不在物理表中。
- **查询技巧**：输入 `my-null` 查空值；字典最后一项为"为空的值"。
- **刷新对象**：已存在字段不覆盖（保护人工配置），只导入新增字段；删除字段需人工处理。
- **字段通用配置**：`kzxx.folding=false` 让查询字段默认展开（否则需点"更多"）；`cllxkz.<处理类型>.show` 控制该类型是否显示。
- 页面级帮助：字段 `cllxkz.select.myHelp`，同样打开 `QTQX_WDGL`。
