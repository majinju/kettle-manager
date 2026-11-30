# 配置样例

## 1. 导入对象并导入字段（推荐 AI 用法）

`POST /sjsj-ht/default`：

```json
{
  "sjdx": {"dxdm": "SYS_SJGL_SJDX"},
  "sys": {"cllx": "insert"},
  "yobj": {
    "dxdm": "BUSI_XXX",
    "dxmc": "业务对象",
    "dxzt": "default",
    "dxztlx": "mysql",
    "jtdx": "busi_xxx",
    "zjzd": "id",
    "dxgs": "SELECT * FROM busi_xxx",
    "yxx": "1"
  }
}
```

预览默认字段导入 SQL：`sys.cllx = "dis"`，`yobj.dxdm = "BUSI_XXX"`。
Spring 内等价：`LjqManager.data(myParams)`；页面“导入对象”按钮只是同一接口的封装。

## 2. 字段配置样例（来自数据对象自身）

接口返回样例：`sjsj-vue3-ts/src/views/test/test.tsx`。

- `dxdm`：`yzgz.insert/update` 设 `notNull/length`；`zdpd` 用 `SYS_SJGL_SJDX_DXDMCQ` 做唯一性校验；`bjbt=1`、`lbzs=1`、`cxms=4`。
- `dxmc`：`$input`，`notNull`、`length<=128`；查询/新增/详情/列表/编辑/批量修改均 `show`。
- `dxztlx`：`$select` + `zdzdlb=SYS_SJGL_DXZTLX`，默认 `oracle`。
- `dxzy`：`$checkbox` + `zdzdlb=SYS_SJGL_DXZY`。
- `dxlx/dxzt/fytjxs`：字典 `SYS_SJGL_DXLB`、`SYS_SJGL_DXLX`、`SYS_COMMON_SJZT`、`SYS_SJGL_FYTJXS`。
- `cxbj/cxtj/bjxh`：`$switch` + `SYS_COMMON_LJPD`。
- `myLbxz`：虚拟字段，`kjlx=checkbox`、`yxbj=1`，通过 `cllxkz` 与 `sxkz` 控制展示和联动。

## 3. 控件类型

`$input`、`$select`、`$checkbox`、`$switch`、`$textarea`、`MySelectGrid`、`seq`。
复杂控件用字段 `kjlx` 直接写组件名。

## 4. 菜单图标与图表

- 菜单图标：`sys_qx_qxxx.tb = 'fa fa-bar-chart-o'`（`KFZFW_SJTJ`）。
- 图表对象：`SYS_LOG_FWZR_MKTJ` 的 `kzxx.lbymkz.my-lbms`，支持 `list/pie/txt/ba/lie/zdy`。

## 5. 定制分层样例

1. 后端拦截器：`sjsj/src/main/java/cn/trimdata/sjsj/demo/XxxxLjq.java`。`DefaultLjq` 子类，配到对象 `ljq` 字段；可重写 `select/insert/update`，用 `LjqManager.jcxxByDxdm` + `LjqManager.data` 调其他对象。
2. 定制接口：`sjsj/src/main/java/cn/trimdata/sjsj/demo/controller/TyzdController.java`，`@RestController` + `@AMyParams`，路径含固定前缀 `/custom`。样例注释建议优先用拦截器以保留“穿透”等机制。
3. 自定义页面：`sjsj-vue3-ts/src/views/kfzfw/custom/demo/index.vue`，由 `sys_qx_qxxx.dz='/kfzfw/custom/demo'` 指向（样例见 `sjsj2_dev.sql:3663`）。
4. 字段级控件：`kjlx:"MySelectGrid"` 等，不写整页也能定制。
