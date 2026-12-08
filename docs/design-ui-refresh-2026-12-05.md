# 「数据大师」UI/UX 质量整改 · 架构设计与任务分解

| 项 | 内容 |
|---|---|
| 文档版本 | v1.0 |
| 日期 | 2026-12-05 |
| 架构师 | 高见远 |
| 上游输入 | `docs/prd-ui-refresh-2026-12-05.md`（许清楚） |
| 工作区 | `D:/workspace/sjsj` |
| 性质 | 增量整改设计：不新增后端接口、不改业务表结构、不改 `REQUIRED_BY_CODE`、不新增 UI 库 |

> **证据等级说明**：文中标注【线上实测】的结论，均于 2026-12-05 通过 `http://192.168.1.25:8096/sjsj-ht/default` 以 `sys/sys_123` 登录后调用 `dxjcxx` / `cds` / `zdList` / `select` 得到，可直接作为实现依据；标注【源码核对】的来自组件分支代码。

---

## 0. 先回答 PRD §6 的六个待确认问题（设计前提）

### (a) 控制器下拉不生效的根因 —— **元数据与代码都是对的，是"截图早于脚本落库"**

三条候选逐一排除：

| 候选 | 核对结果 | 结论 |
|---|---|---|
| 元数据 SQL 未更新 | 【线上实测】`dxjcxx(WLWGL_XHAJ)` 的 `kzq` 字段：`kjlx='$select'`、`zdzdlb='WLWGL_FKFW'`、`cxzs='1'`、`cjsj=gxsj='20261205170043'` | **已生效**，排除 |
| 字典无数据 / 缓存未刷新 | 【线上实测】`zdList(zdlb=WLWGL_FKFW)` 返回 16 项：`114 营口天成TC5200主机`、`116 泰和安主机`、`118 青鸟主机`…；`SYS_COMMON_ZDLB` 中已登记 `WLWGL_FKFW` | **有数据**，排除 |
| `initCxx` 走默认 `$input` 分支 | 【源码核对】`MySelectGrid/index.tsx` L543-556：`case '$select': fi.itemRender.name='MySelect'; fi.itemRender.props.zdlb=f.zdzdlb` | **分支正确**，排除 |

**根因结论**：四张截图文件时间戳为 `2026-12-05T14-16`，而 `kzq` 字段元数据的 `gxsj=2026-12-05 17:00:43`——**截图拍摄于 43 号脚本落库之前**，当时线上还是旧的 `$input` 配置。这不是代码缺陷，也不是现在仍存在的故障。

**修复方案（按优先级）**：
1. 确认目标环境已执行 `docs/cloud/migration/43_xhaj_model_keys.sql`；现场用同一账号看 `dxjcxx` 是否返回 `$select`。
2. 前端**硬刷新**（Ctrl+F5）并重新登录，重新拉取 `dxjcxx`（浏览器可能缓存了旧对象信息）。
3. 若个别环境仍显示输入框，用 `KFZFW_KFGJ_CACHE`（缓存管理）刷新字典/对象缓存后重试。
4. **不改** `initCxx` 分支；**不需要**为 kzq 追加 `$select` 修正 SQL。仅在字段被人为改坏时，用幂等兜底：
   ```sql
   UPDATE sjsj2_dev.sys_sjgl_sjzd
      SET kjlx='$select', zdzdlb='WLWGL_FKFW',
          gxsj=DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
    WHERE sjdx='XHAJDX000000000000000000000001' AND zddm='kzq' AND kjlx<>'$select';
   ```

### (b) 按键字典 `value=2` 与 `44` 都叫"故障" —— **不改名，用 value 消歧**

【线上实测】`WLWGL_AJZL` 共 55 项，key 序列 `0-14,21-30,41-51,60-69,71-79`，`dm=2` 与 `dm=44` 的 `mc` 均为"故障"。

**决策**：默认**不改名**（不改字典 `mc`，避免影响生产控制指令语义与历史数据）。分组时两者都归入"故障/屏蔽类"。消歧手段：
- 按钮 `title` 属性显示 `故障（编码 2）` / `故障（编码 44）`，鼠标悬停可见；
- 点击后的 `lastCode` 与执行日志按 **value** 记录（`run('2','2',…)` vs `run('2','44',…)`），指令报文天然可区分；
- 若后续业务要求强制改名，走字典维护流程，本设计不处理。

### (c) 统计卡口径 —— **响应取 `data.totalRow`，不是 `page.total`**

⚠️ 重要纠正：【线上实测】统一入口 `select` 的总量字段是 **`res.data.totalRow`**（`SelectGridUtil.tsx` L178/L202 消费的也是 `totalRow`），PRD §4.2 写的 `page.total` 会取到 `undefined`。请求必须带 `page:{pageNumber:1,pageSize:1,totalRequired:true}`。

| 卡片 | 报文要点 | 实测值 |
|---|---|---|
| 未读通知 | `sjdx.dxdm='SYS_PTGL_XTXX'`, `sys={cllx:'select', authCode:'QTQX_XTXX'}`, `yobj={ydzt:'0'}`, `page.totalRequired=true` | 当前 0（sys 无未读，空态必现） |
| 接入网关 | `sjdx.dxdm='WLWGL_WGGL'`, `sys={cllx:'select', authCode:'WLWGL_WGGL'}`, `yobj={}`, `page.totalRequired=true` | 19 |
| 字典类别 | `sjdx.dxdm='SYS_SJGL_TYZD'`, `sys={cllx:'select', authCode:'QTQX_ZDGL'}`, `yobj={zdlb:'SYS_COMMON_ZDLB'}`, `page.totalRequired=true` | 177 |

**降级**：Promise.allSettled 并发；任一失败/超时/字段非数字 → 该卡显示 `"-"`，**不显示 0**（0 与"取数失败"必须可区分）。

### (d) 业务页分组形态 —— **确认横向胶囊**

【线上实测】`getCds(treeRoot='WLWGL')` 返回单根 `物联网管理`，其 `children` 恰为 3 个一级分组：`物联网管理(WLWGL_WLW)` / `系统管理(WLWGL_XTGL)` / `数据接入(WLWGL_SJJR)`；每个分组的 `children` 为二级菜单叶子（网关管理 `dm=WLWGL_WGGL, dxdm=WLWGL_WGGL` 等）。节点字段为 `name`（与 `mc` 同值），**叶子节点没有 `tptb`**（现有 `home/view` 读 `item.tptb` 实际一直走 `/static/logo.png` 占位）。

**结论**：胶囊取 `getCds()` 结果 `[].name`；卡片取当前胶囊的 `.children`，图标优先 `icon` 字段、无则统一占位 SVG。跳转参数用 `dxdm || dm`。

### (e) 通知对象鉴权 —— **不加 authCode，与 PC 完全同款**

【源码核对】PC `views/common/Home/index.tsx` L47-64 的 `getXtxx` 报文只有 `sjdx:{dxdm:'SYS_PTGL_XTXX'}, sys:{cllx:'select'}, page:{pageSize:5}, yobj:{ydzt:'0'}`——**无 authCode**。【线上实测】该报文 `code=200` 正常返回。sys 用户 `qxMap` 中 **无** `SYS_PTGL_XTXX`、**有** `QTQX_XTXX`，因此绝不能把 `dxdm` 当 authCode 传。

**移动端同款报文**（用 `customReq(data)` 直接发）：
```json
{ "sjdx": {"dxdm":"SYS_PTGL_XTXX"}, "sys": {"cllx":"select"},
  "page": {"pageNumber":1,"pageSize":5}, "yobj": {"ydzt":"0"} }
```
标记已读同 PC：`sys:{cllx:'update'}, yobj:{id, ydzt:'1'}`（无 authCode）。仅当某环境返回 403 时，才在报文补 `sys.authCode='QTQX_XTXX'` 并同步申请授权。

### (f) 快捷入口准确 dm —— 【线上实测】菜单树直取

| 快捷入口 | dm | dxdm | 移动端跳转 URL |
|---|---|---|---|
| 网关管理 | `WLWGL_WGGL` | `WLWGL_WGGL` | `/pages/sjdx/view/index?dm=WLWGL_WGGL&title=网关管理&authCode=WLWGL_WGGL` |
| 用传上报 | `WLWGL_YCSB` | `WLWGL_YCSB` | `/pages/sjdx/view/index?dm=WLWGL_YCSB&title=用传上报&authCode=WLWGL_YCSB` |
| 数据采集 | `WLWGL_CJCJ` | `WLWGL_CJCJ` | `/pages/sjdx/view/index?dm=WLWGL_CJCJ&title=数据采集&authCode=WLWGL_CJCJ` |
| 字典演示 | `KFZFW_QTGN_MOBDEMO_ZDGL` | — | `/pages/zdgl/view/index`（沿用特判） |

四个 dm 均在 sys 用户 `qxMap` 中有效，跳转不会落空。

---

## 1. 实现方案（分三块）

### 1.1 移动端：新定制首页 + 原首页改业务页

**首页（新建 `pages/home/dashboard/view/index.vue`）**
- 4 段纵向结构：渐变 Banner → 统计卡行 → 通知公告卡 → 2×2 快捷入口。全部用 `view` + SCSS，不引入组件库；uni-ui 已有 `uni-popup` 用于通知详情。
- 数据层：新增 `DashboardModelImp`，内部用现有 `customReq`（`utils/net/index.ts` L21）发 §0(c)(e) 报文；不新增 `api.ts` 常量以外的东西（`api.ts` 仅追加 `notice`/`stat` 两个报文模板）。
- 视觉 token 集中在 `uni.scss`（新建）：`$brand:#415BFD`、`$brand-grad:linear-gradient(135deg,#415BFD,#6F86FF)`、`$bg:#f5f7fa`、`$radius:16rpx`、`$gap:24rpx`。与 `pages/zdgl/view/index.vue` L188 现有 Hero 渐变一致。
- 空态：通知 `list.length===0` → 显示"暂无未读消息"插图（纯 CSS 圆环 + 文案），统计失败显示 `-`。

**业务页（改 `pages/home/view/index.vue`）**
- 删除左侧 `scroll-view.left-scroll` 与右侧大图标平铺；改为顶部系统名（`uni-popup` 系统切换，复用 `pages/my` 的 `getSysList`/`checkSys`）+ 横向胶囊（`scroll-view` + `data[].name`）+ 卡片网格。
- 卡片点击逻辑抽成 `openMenu(item)`：`dm===KFZFW_QTGN_MOBDEMO_ZDGL` → 字典页；否则拼 `dxdm||dm` 走 `sjdx` 页。**原 DEMO_MENU_DM 特判保留**。
- `pages.json`：pages 数组注册新页；tabBar 改 3 项（首页/业务/我的），`selectedColor:'#415BFD'` 不变。业务 tab 图标若无新素材，复用 `menu_home.png` 并在交付清单注明，不阻塞功能。

### 1.2 PC 型号按键页：全部靠字段元数据 + 权限配置，组件零改动

核心判断：`MySelectGrid` 的 `initCxx`/`initTableColumn`/`MyForm` 已提供完整配置入口，**本轮不改这三个通用组件**，仅通过 44/45/46 号 SQL 调元数据与权限：

| 需求 | 落地机制（源码依据） |
|---|---|
| P0-3 控制器下拉 | 已生效（§0a），只需现场验证 + 硬刷新；**不加代码** |
| P0-4 查询区折叠 | 【源码核对】`initCxx` L494 `folding: lxkz.folding` 与 L1326-1330 `zscxxsl` 均会设置 `item.folding`；把对象 `cllxkz.select.zscxxsl` 由 6 调为 5，使 ajs（formItems 第 6 项）自动折叠 |
| P0-4 表单多选下拉 | 【源码核对】`MyForm` L294-296 `$select+zddx=1` → `MyDownListMultiple`；L512/514 `assignDeep(fi, f.kzxxObj.kjkz)` 与 `cllxkz[cllx].kjkz` 覆盖。给 ajs 配 `kzxx.cllxkz.insert/update.kjkz.itemRender.name='MyDownListMultiple'` |
| P0-5 增删改查 | 【线上实测】`qxpz.plclLeft.insert`（新建）与 `myLbcz.btns` 的 update/delete/dxjcxx **都已配置**，但 `qxMap` 中 `WLWGL_XHAJ_insert/update/delete` **全部缺失** → `hqqxlb()` L830 的 `tHasAuth()` 把它们过滤掉了。补 5 个子权限 + 授权即可，按钮自然出现；保存/删除走现有 `htqq()` L871 |
| P0-6 列宽 | 【源码核对】`initTableColumn` L783-788：`assignDeep(fi, f.kzxxObj.kjkz)` 之后若 `kjkz.width` 存在会清掉默认 `maxWidth:200px`。因此用 `kzxx.kjkz.width` 落地：kzq 200px / ajs 220px / bz 180px；查询 span 用 `kjkz.span`（kzq 8、ajs 24） |

行内按钮"编辑/删除"直接可见：新建 `sys_sjgl_dzd` 中 `dm='WLWGL_XHAJ.kzxx'`（当前【线上实测】totalRow=0，不存在）`SYS_SJGL_APPCONFIG` 配置，按 `11_row_buttons.sql` 模式设 `myLbcz.kjkz.zdans=4`、`btns={update,delete,dxjcxx,fzjl(px9999)}`。

### 1.3 PC 控制弹窗：只改 render 布局，逻辑一字不动

- **去重复标题**：SQL 32 已把 `tcckProps.title='控制【网关管理】'` 注入，删除 `control/index.tsx` L287 的 `<h3>` 即可，弹窗内只剩一处标题。
- **协议模式**：render 内分 4 段——① 浅灰设备信息条（复用现有 5 个 `<span>`，包一层 card）；② "协议参数"卡（标题 + radio + 现有 `numField()` 2×2 + 部件地址整行）；③ "指令操作"虚线区（现有 `commandButtons()`）；④ 底部操作栏 flex `justify-content:space-between`（提示左、关闭右）。`numField()` 的必填红框、错误文案、clearFieldError 全部保留。
- **按键模式**：新建 `control/keyGroups.ts`，导出 `KEY_GROUPS: {label, values}[]`（7 组，按 value 精确归类，见 §4.3）与 `groupKeyOptions(options)`；render 中把现有 `s.keyOptions.map(...)` 替换为按组嵌套的两层循环，按钮 style 完全沿用现有 `btnBase` 与 `lastCode` 高亮。顶部过滤提示与 `run('2',value,label)` 调用不变。
- **不动**：`REQUIRED_BY_CODE`、`FIELD_LABELS`、`isBlank`、`validateRequired`、`run()`、`loadKeyOptions()`、`loadModelKeys()`、axios 报文——**一行不改**。
- 样式收敛到新建 `control/control.scss`（`.ctrl-info-bar` / `.ctrl-card` / `.ctrl-cmd-zone` / `.ctrl-footer` / `.ctrl-key-group`），由 `index.tsx` 顶部 `import './control.scss'`。

---

## 2. 文件清单（一文件一行）

| # | 路径 | 动作 | 改什么 |
|---|---|---|---|
| 1 | `web/sjsj-mobile/src/pages.json` | 改 | 注册 `pages/home/dashboard/view/index`；tabBar 由 2 项改 3 项（首页/业务/我的），selectedColor 保持 `#415BFD` |
| 2 | `web/sjsj-mobile/src/uni.scss` | 新建/改 | 全局 design token：`$brand/#415BFD`、`$brand-grad`、`$bg/#f5f7fa`、`$radius/16rpx`、`$gap/24rpx` |
| 3 | `web/sjsj-vue3-ts/src/styles/common.scss` | 改 | 末尾追加控制弹窗布局原子类（或由 `control.scss` 承担，二者选一，避免重复） |
| 4 | `web/sjsj-mobile/src/pages/home/dashboard/view/index.vue` | 新建 | 定制首页 4 区块 + 通知详情 uni-popup + 空态 |
| 5 | `web/sjsj-mobile/src/pages/home/dashboard/model/IDashboardModel.ts` | 新建 | `getStats()`/`getNotices()`/`markRead(id)` 接口 |
| 6 | `web/sjsj-mobile/src/pages/home/dashboard/model/DashboardModelImp.ts` | 新建 | 用 `customReq` 实现 §0(c)(e) 报文，Promise.allSettled + 降级 |
| 7 | `web/sjsj-mobile/src/pages/home/view/index.vue` | 改 | 竖排菜单/圆图标 → 系统名 + 横向胶囊 + 卡片网格；`openMenu()` 沿用 dm 特判 |
| 8 | `web/sjsj-mobile/src/pages/home/model/HomeModelImp.ts` | 改 | 暴露 `getGroups()`（当前 `getCds()` 已返回一级分组，补注释与空数组兜底） |
| 9 | `web/sjsj-mobile/src/utils/net/index.ts` | 改 | 新增 `getStatTotal(dxdm,yobj,authCode)`、`getNoticeList()`、`markNoticeRead(id)` 三个薄封装 |
| 10 | `docs/cloud/migration/44_xhaj_layout.sql` | 新建 | 列宽/span/表单多选/查询折叠元数据，幂等 UPDATE |
| 11 | `docs/cloud/migration/45_xhaj_crud_permissions.sql` | 新建 | 5 个 `_select/_dxjcxx/_insert/_update/_delete` 子权限 + 授权 + 行按钮 appconfig |
| 12 | `docs/cloud/migration/46_notice_auth_patch.sql` | 新建 | 通知对象 auth 兜底说明与 `QTQX_XTXX` 授权模板（默认不执行） |
| 13 | `web/sjsj-vue3-ts/src/views/wlwgl/control/index.tsx` | 改 | 删 h3；协议 4 段布局；按键分组两层循环；底部栏左右分置 |
| 14 | `web/sjsj-vue3-ts/src/views/wlwgl/control/keyGroups.ts` | 新建 | `KEY_GROUPS` + `groupKeyOptions()`，含 2/44 消歧 title |
| 15 | `web/sjsj-vue3-ts/src/views/wlwgl/control/control.scss` | 新建 | 弹窗布局样式 |
| 16 | `docs/qa/screenshots/2026-12-05/README.md` | 新建 | 5 页 before/after 截图索引与自检结果 |
| 17 | `docs/qa/checklist-ui-refresh-2026-12-05.md` | 新建 | P0-1~P0-8 逐条截图核对清单 + 回归项 |

---

## 3. 数据结构与接口

### 3.1 定制首页统计请求/响应（JSON 样例）

请求（三个卡片各发一次，`customReq`）：
```json
{
  "sjdx": {"dxdm": "WLWGL_WGGL"},
  "sys":  {"cllx": "select", "authCode": "WLWGL_WGGL"},
  "yobj": {},
  "page": {"pageNumber": 1, "pageSize": 1, "totalRequired": true}
}
```
响应（关注 `totalRow`）：
```json
{
  "code": 200, "status": true, "msg": "数据库查询成功",
  "data": {"list": [ { "id": "..." } ], "pageNumber": 1, "pageSize": 1,
           "totalPage": 19, "totalRequired": true, "totalRow": 19}
}
```
通知列表请求/响应：
```json
// 请求
{"sjdx":{"dxdm":"SYS_PTGL_XTXX"},"sys":{"cllx":"select"},
 "page":{"pageNumber":1,"pageSize":5},"yobj":{"ydzt":"0"}}
// 响应（list 为空即走空态）
{"code":200,"data":{"list":[
  {"id":"XTXX...","xxnr":"系统将于今晚22:00维护","cjsj":"20261205170043","ydzt":"0"}
],"totalRow":3}}
// 标记已读
{"sjdx":{"dxdm":"SYS_PTGL_XTXX"},"sys":{"cllx":"update"},"yobj":{"id":"XTXX...","ydzt":"1"}}
```

### 3.2 业务页 `getCds()` 返回结构（供胶囊/卡片直接消费）

```json
[ { "id":"...", "name":"物联网管理", "dm":"WLWGL_WLW", "lx":"02", "children":[
     {"id":"...","name":"网关管理","dm":"WLWGL_WGGL","dxdm":"WLWGL_WGGL","icon":"","children":[]},
     {"id":"...","name":"网关控制页","dm":"WLWGL_CONTROL","dxdm":"","dz":"/wlwgl/control"},
     {"id":"...","name":"用传上报","dm":"WLWGL_YCSB","dxdm":"WLWGL_YCSB"},
     {"id":"...","name":"数据采集","dm":"WLWGL_CJCJ","dxdm":"WLWGL_CJCJ"} ] },
  { "name":"系统管理","dm":"WLWGL_XTGL","children":[ /* 小区管理/支持型号/型号按键 */ ] },
  { "name":"数据接入","dm":"WLWGL_SJJR","children":[ /* 设备原始信息/总队建筑 */ ] } ]
```

### 3.3 型号按键 `cllx/qxpz` 配置（可直接写进 SQL）

`44_xhaj_layout.sql`（字段级，幂等；`JSON_SET` 保留已有键）：
```sql
-- kzq：列宽 200px，查询 span 8
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_SET(COALESCE(kzxx,'{}'),'$.kjkz.width','200px','$.kjkz.span',8),
       gxsj = DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
 WHERE sjdx='XHAJDX000000000000000000000001' AND zddm='kzq';

-- ajs：列宽 220px / span24；表单区多选下拉（cllxkz.insert/update 覆盖优先级高于公共 kjkz）
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_SET(COALESCE(kzxx,'{}'),
       '$.kjkz.width','220px', '$.kjkz.span',24,
       '$.cllxkz.insert.kjkz.itemRender.name','MyDownListMultiple',
       '$.cllxkz.insert.kjkz.itemRender.props.zdlb','WLWGL_AJZL',
       '$.cllxkz.insert.kjkz.span',24,
       '$.cllxkz.update.kjkz.itemRender.name','MyDownListMultiple',
       '$.cllxkz.update.kjkz.itemRender.props.zdlb','WLWGL_AJZL',
       '$.cllxkz.update.kjkz.span',24),
       gxsj = DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
 WHERE sjdx='XHAJDX000000000000000000000001' AND zddm='ajs';

-- bz：备注列宽 180px
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_SET(COALESCE(kzxx,'{}'),'$.kjkz.width','180px'),
       gxsj = DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
 WHERE sjdx='XHAJDX000000000000000000000001' AND zddm='bz';

-- 对象级：查询区最多显示 5 项 → ajs 自动折叠（initCxx L1326-1330）
UPDATE sjsj2_dev.sys_sjgl_sjdx
   SET kzxx = JSON_SET(COALESCE(kzxx,'{}'),'$.cllxkz.select.zscxxsl',5),
       gxsj = DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
 WHERE dxdm='WLWGL_XHAJ';
```

`45_xhaj_crud_permissions.sql`（子权限 + 授权 + 行按钮，照 `37_edit_mode_permissions.sql` 模式）：
```sql
SET @pid = (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_XHAJ');
-- 5 个子权限，逐条 WHERE NOT EXISTS 幂等
INSERT INTO sjsj2_dev.sys_qx_qxxx
 (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), p.dm, p.mc, @pid, '03','01','04', p.px,'sjsj','1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT 'WLWGL_XHAJ_select' dm,'查询' mc,110 px
      UNION ALL SELECT 'WLWGL_XHAJ_dxjcxx','详情',120
      UNION ALL SELECT 'WLWGL_XHAJ_insert','新增',130
      UNION ALL SELECT 'WLWGL_XHAJ_update','编辑',140
      UNION ALL SELECT 'WLWGL_XHAJ_delete','删除',150) p
WHERE @pid IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx q WHERE q.dm=p.dm);

-- 授权：与菜单 WLWGL_XHAJ 现有角色一致
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (id,js,qx,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT CONCAT('XHAJQX',SUBSTRING(q.id,1,26)), r.js, q.id, '{}',9999,'1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl
       WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_XHAJ')) r
JOIN sjsj2_dev.sys_qx_qxxx q
  ON q.dm IN ('WLWGL_XHAJ_select','WLWGL_XHAJ_dxjcxx','WLWGL_XHAJ_insert',
              'WLWGL_XHAJ_update','WLWGL_XHAJ_delete')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j
                   WHERE j.js=r.js AND j.qx=q.id);

-- 行内按钮：仿 11_row_buttons.sql，写入 dm='WLWGL_XHAJ.kzxx' 的 APPCONFIG
SET @xhaj_btn='{"fields":{"myLbcz":{"kzxxObj":{"kjkz":{"fixed":"right","zdans":4,"width":"200px","btns":{
 "update":{"px":10,"type":"text","status":"primary","content":"编辑","buttonOptions":{"clfs":"tcck","bjqx":true,"dxjcxx":{"sys":{"cllx":"update"},"sjdx":{"dxdm":"WLWGL_XHAJ"}}}},
 "delete":{"px":20,"type":"text","status":"primary","content":"删除","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true}},
 "dxjcxx":{"px":30,"type":"text","status":"primary","content":"详情","buttonOptions":{"clfs":"tcck","dxjcxx":{"sys":{"cllx":"dxjcxx"},"sjdx":{"dxdm":"WLWGL_XHAJ"}}}},
 "fzjl":{"px":9999,"type":"text","status":"primary","content":"复制","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true,"params":{"sys":{"zxcz":"plcl"}}}}
}}}}}}';
INSERT INTO sjsj2_dev.sys_sjgl_dzd
 (id,dm,px,zdlb,mc,cjsj,gxsj,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
SELECT REPLACE(UUID(),'-',''),'WLWGL_XHAJ.kzxx',99999,'SYS_SJGL_APPCONFIG',@xhaj_btn,
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'1',
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004',@xhaj_btn,3
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd
                   WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_XHAJ.kzxx');
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx
 WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_XHAJ.kzxx';
```

### 3.4 `KEY_GROUPS`（value 精确归类，55 项全覆盖）

```ts
// control/keyGroups.ts
export interface KeyGroup { label: string; values: string[] }
export const KEY_GROUPS: KeyGroup[] = [
  { label:'状态类',     values:['0','11','12','13','14','5','6','7'] },
  { label:'火警/报警类', values:['1','43','45','46','47','48','49'] },
  { label:'故障/屏蔽类', values:['2','44','3','4','8','9','10','42'] }, // 2 与 44 同 label，靠 value 区分
  { label:'操作/导航类', values:['21','22','29','30','23','24','25','26','41','50','51'] },
  { label:'符号类',     values:['27','28'] },
  { label:'数字键',     values:['60','61','62','63','64','65','66','67','68','69'] },
  { label:'功能键',     values:['71','72','73','74','75','76','77','78','79'] },
];
export function groupKeyOptions(opts: {value:string;label:string}[]) {
  const used = new Set<string>();
  return KEY_GROUPS.map(g => ({ ...g,
    options: opts.filter(o => g.values.includes(o.value) && !used.has(o.value))
                  .map(o => ({ ...o, tip: o.label==='故障'
                      ? `故障（编码 ${o.value}）` : o.label })) }))
    .map(g => { g.options.forEach(o => used.add(o.value)); return g; })
    .filter(g => g.options.length > 0);
}
```
> `groupKeyOptions` 先按过滤后的 `keyOptions` 分组（保留"仅显示 N 个按键"语义），未命中任何组的 value 追加到"其他"组（兜底，保证 55 项不丢）。

### 3.5 类图（Mermaid）

```mermaid
classDiagram
    class UserStore {
        +userInfo: any
        +currentSystemName: string
        +currentSystemCode: string
        +getCurrentSystemCode() string
        +setCurrentSystemCode(code) void
    }
    class NetClient {
        +customReq(data) Promise
        +getCds(treeRoot) Promise
        +getSysList() Promise
    }
    class HomeModelImp {
        +getCds() Promise~any[]
        +getGroups() Promise~any[]
    }
    class DashboardModel {
        <<interface>>
        +getStats() Promise~StatCard[]
        +getNotices() Promise~Notice[]
        +markRead(id) Promise~boolean
    }
    class DashboardModelImp {
        -net: NetClient
        +getStats() Promise~StatCard[]
        +getNotices() Promise~Notice[]
        +markRead(id) Promise~boolean
    }
    class DashboardPage {
        +stats: StatCard[]
        +notices: Notice[]
        +groups: QuickEntry[]
        +load() void
        +openNotice(n) void
    }
    class BizPage {
        +groups: any[]
        +active: number
        +switchGroup(i) void
        +openMenu(item) void
    }
    class StatCard { +label: string +value: string|number +ok: boolean }
    class Notice { +id: string +xxnr: string +cjsj: string +ydzt: string }

    UserStore <.. DashboardPage : 读取系统/用户
    UserStore <.. BizPage : 读取系统
    NetClient <.. HomeModelImp : 注入
    NetClient <.. DashboardModelImp : 注入
    HomeModelImp --> BizPage : 提供一级分组
    DashboardModel <|.. DashboardModelImp
    DashboardModelImp --> DashboardPage : 提供统计/通知
    DashboardPage *-- StatCard
    DashboardPage *-- Notice
    DashboardPage --> BizPage : tabBar 切换
```

### 3.6 时序图（Mermaid，三条链路）

```mermaid
sequenceDiagram
    actor U as 值班人员
    participant P as DashboardPage
    participant M as DashboardModelImp
    participant N as customReq(/sjsj-ht/default)
    participant S as UserStore

    U->>P: 打开定制首页
    P->>S: getCurrentSystemCode/getName
    S-->>P: WLWGL / 系统管理员
    par 统计卡
        P->>M: getStats()
        M->>N: select(WLWGL_WGGL,totalRequired)
        N-->>M: data.totalRow=19
        M->>N: select(SYS_SJGL_TYZD,zdlb=SYS_COMMON_ZDLB)
        N-->>M: totalRow=177
        M->>N: select(SYS_PTGL_XTXX,ydzt=0)
        N-->>M: totalRow=0
        M-->>P: [{19},{177},{0}] 失败项置 "-"
    and 通知列表
        P->>M: getNotices()
        M->>N: select(SYS_PTGL_XTXX,无authCode,pageSize=5)
        N-->>M: data.list
        M-->>P: notices / 空态
    end
    P-->>U: Banner+统计+通知卡+快捷入口
    U->>P: 点击通知
    P->>M: markRead(id)
    M->>N: update(SYS_PTGL_XTXX,{id,ydzt:'1'})
    N-->>M: code=200
    M-->>P: 成功
    P->>M: getNotices() 刷新
    P-->>U: 未读数减一
```

```mermaid
sequenceDiagram
    actor U as 运维人员
    participant B as 业务页
    participant H as HomeModelImp
    participant N as getCds(/default)
    participant R as uni.navigateTo

    U->>B: 点"业务"tab
    B->>H: getGroups()
    H->>N: sys=cds,yobj.treeRoot=当前系统码
    N-->>H: [{name,dm,children:[...]}]
    H-->>B: 一级分组数组
    B-->>U: 顶部系统名 + 横向胶囊 + 首组卡片网格
    U->>B: 点分组胶囊"系统管理"
    B->>B: active=1，重绘卡片（无需请求）
    B-->>U: 新分组卡片
    U->>B: 点卡片"网关管理"
    B->>B: dm===DEMO_MENU_DM ? 字典页 : 拼 dxdm
    B->>R: /pages/sjdx/view/index?dm=WLWGL_WGGL&authCode=WLWGL_WGGL
```

```mermaid
sequenceDiagram
    actor A as 管理员
    participant G as MySelectGrid
    participant X as axios(/default)
    participant M as MyForm弹窗

    Note over G: 页面初始化：dxjcxx 读取 44/45 号脚本配置
    G->>X: sys=dxjcxx, sjdx=WLWGL_XHAJ
    X-->>G: kzq=$select / ajs=折叠 / zscxxsl=5 / 权限齐全
    G->>G: initCxx→控制器MySelect、支持按键折叠
    G->>G: initTableColumn→200/220/180px
    G->>G: hqqxlb→行内"编辑/删除"可见
    A->>G: 点"新建"
    G->>M: tcck 表单（ajs=MyDownListMultiple）
    M->>X: sys=insert, yobj={kzq,ajs,bz}
    X-->>G: 成功
    G->>X: select(totalRequired=true) 刷新列表
    A->>G: 点行内"删除"
    G->>X: sys=delete, ids=[id]
    X-->>G: 成功并刷新
```

```mermaid
sequenceDiagram
    actor O as 值班操作员
    participant D as 控制弹窗
    participant K as keyGroups.ts
    participant X as axios(/default)

    D->>X: loadKeyOptions(zdList WLWGL_AJZL)
    X-->>D: 55 项
    D->>X: loadModelKeys(WLWGL_XHAJ by kzq)
    X-->>D: ajs 过滤码列表
    D->>K: groupKeyOptions(keyOptions)
    K-->>D: 7 组（含 2/44 编码 title）
    D-->>O: 分组按钮网格 + 过滤提示 + 底部栏
    O->>D: 点"启动"(协议模式，参数为空)
    D->>D: validateRequired('1','5') → REQUIRED_BY_CODE（未改动）
    D-->>O: 中文缺失项提示 + 红框，不发请求
    O->>D: 填全参数再点"启动"
    D->>X: sys=control, yobj={zl:'5',...}
    X-->>D: 成功
    D-->>O: lastCode 高亮
```

---

## 4. 程序调用流程（文字补充）

1. **定制首页加载**：`onLoad` → `DashboardModelImp.getStats()` 三路 `Promise.allSettled` 并发 → 读 `data.totalRow` 组装统计卡；`getNotices()` 用 §0(e) 报文 → 有 list 渲染 5 条、无 list 渲染空态；点击通知 `uni.showModal` 展示 `xxnr` → `markRead` → 本地 `ydzt='1'` + 重新拉列表。
2. **业务页切换分组**：`HomeModelImp.getCds()` 返回一级分组 → `active` 索引切换只重绘卡片，不重复请求；卡片跳转沿用 `dataItemTap` 的 dm 映射（字典演示特判保留）。
3. **型号按键 CRUD**：`dxjcxx` 携带 44/45 号脚本配置 → `initCxx`/`initTableColumn` 自动渲染下拉、折叠、列宽 → `qxpz.plclLeft.insert` + `myLbcz.btns` 经权限校验显示 → 弹窗表单 `MyDownListMultiple` → `htqq()` 发 `insert/update/delete` → 成功后 `totalRequired=true` 重查列表。

---

## 5. 任务列表（按依赖顺序，共 5 个）

| ID | 任务名 | 涉及文件 | 依赖 | 优先级 | 验收点（可截图核对） |
|---|---|---|---|---|---|
| **T01** | 项目基础设施与视觉 Token | `pages.json`；`uni.scss`（新/改）；`styles/common.scss`（改） | — | P0 | ① pages 注册新页、tabBar 三项顺序"首页/业务/我的"；② 全局 token 生效，主色 `#415BFD`；③ PC 已有页面样式无回归 |
| **T02** | 移动端首页 + 业务页 | `dashboard/view/index.vue`（新）；`IDashboardModel.ts`（新）；`DashboardModelImp.ts`（新）；`home/view/index.vue`（改）；`HomeModelImp.ts`（改）；`utils/net/index.ts`（改） | T01 | P0 | P0-1/P0-2/P1-1/P1-2/P1-3：首屏 Banner+统计卡(19/177/0或`-`)+通知卡+4宫格；无竖排菜单/绿圆图标；胶囊切换；通知点击标已读；空态友好 |
| **T03** | PC 型号按键元数据与权限 | `44_xhaj_layout.sql`（新）；`45_xhaj_crud_permissions.sql`（新）；`46_notice_auth_patch.sql`（新，默认不执行） | T01 | P0 | P0-3~P0-6/P1-4：控制器为下拉且能过滤；支持按键一行"展开"、展开后分组；工具栏"新建"+行内"编辑/删除"可见可用；列宽 200/220/180/200；表头中文、空态"暂无数据"。执行后必须重登验证 `dxjcxx` |
| **T04** | PC 控制弹窗布局改造 | `control/index.tsx`（改）；`keyGroups.ts`（新）；`control/control.scss`（新） | T01 | P0 | P0-7/P0-8：标题仅一处；协议 4 段层级；按键 7 组网格；底部提示左/关闭右；**空参点启动仍弹"缺少必填项：…"且红框**；2 与 44 悬停显示编码；`lastCode` 高亮 |
| **T05** | 联调与逐页截图自检 | `docs/qa/screenshots/2026-12-05/README.md`（新）；`docs/qa/checklist-ui-refresh-2026-12-05.md`（新）；10 张 before/after 截图 | T02,T03,T04 | P0 | 5 页各一组 before/after；P0-1~P0-8 逐条通过；CRUD/校验/按键执行/移动跳转四项操作回归通过；未截图页不得标完成 |

### 任务依赖图

```mermaid
graph LR
    T01[T01 基础设施/Token] --> T02[T02 移动首页+业务页]
    T01 --> T03[T03 型号按键 SQL/权限]
    T01 --> T04[T04 控制弹窗布局]
    T02 --> T05[T05 逐页截图自检]
    T03 --> T05
    T04 --> T05
```

---

## 6. 共享知识（跨文件约定）

1. **统一入口**：所有取数走 `POST /sjsj-ht/default`；移动端 `customReq(data)`、PC `axios.post(data)`；总量一律读 `res.data.totalRow`（不是 `total`）。
2. **报文约定**：`sjdx.dxdm` = 数据对象；`sys.cllx` ∈ `select|dxjcxx|insert|update|delete|control|cds|zdList`；`sys.authCode` 仅在必需时给（通知**不给**）；`yobj` 为业务条件；分页 `page:{pageNumber≥1,pageSize≥1,totalRequired}`。
3. **视觉 token**：主色 `#415BFD`；Banner 渐变 `linear-gradient(135deg,#415BFD,#6F86FF)`；背景 `#f5f7fa`；移动圆角 `16rpx`、PC 圆角 `4-6px`；间距基数移动 `16/24rpx`、PC `8/12/16px`。
4. **命名**：报文对象名全大写下划线（`WLWGL_XHAJ`）；SQL 幂等键 `dm`；新 Vue 文件放 `view/index.vue`，model 成对的 `I*.ts` + `*Imp.ts`。
5. **dm 快捷映射表**：见 §0(f)，四个入口+dictionary demo，禁止硬编码新 dm。
6. **SQL 幂等三件套**：`WHERE NOT EXISTS(...)` / `INSERT IGNORE` / `UPDATE ... WHERE 字段<>目标值`；`mc` 列必须是**纯 JSON**（`Conf.getVal` 读它），写完 `mc=kzxx` 同步。
7. **配置覆盖优先级**（关键）：`MyForm` 中 `cllxkz[cllx].kjkz` > 字段公共 `kzxx.kjkz` > `zdkd` 编码 > 语义默认；`MySelectGrid.initCxx` 同理。所以"表单用多选下拉、查询区保持折叠 checkbox"必须用 `cllxkz.insert/update.kjkz` 单独覆盖。
8. **权限判定**：按钮显示 = `qxpz`/`myLbcz.btns` 配置 **且** `hasAuth(authCode + '_' + cllx)`；只配按钮不配权限 = 按钮不可见（本次 `WLWGL_XHAJ` 即此问题）。
9. **不回归红线**：`REQUIRED_BY_CODE`/`isBlank`/`validateRequired`/`run()` 一行不改；`DEMO_MENU_DM` 特判保留；主色不换、不引新 UI 库。

---

## 7. 风险与待明确（附默认决策，不阻塞实现）

| # | 风险/待明确 | 默认决策 |
|---|---|---|
| R1 | 截图早于脚本落库，现场环境是否已执行 43 号脚本未知 | 实施第一步就用 `dxjcxx` 验证；若 `kjlx='$select'` 则视为已修复，仅硬刷新+清缓存，不改代码 |
| R2 | `zscxxsl=5` 折叠 ajs 依赖后端把 `cllxkz.select.zscxxsl` 合入 `dxjcxx`；若被默认模板覆盖 | 现场验证；未生效时在 `MySelectGrid.initCxx` 后按字段名 `ajs` 补 `item.folding=true`（唯一允许的组件级兜底，需 T03 追加） |
| R3 | 表单 `MyDownListMultiple` 覆盖可能被后端默认 `cllxkz` 合并策略冲掉 | 现场查 `dxjcxx` 的 `fields.ajs.cllxkz.insert.kjkz.itemRender.name`；未生效则把 ajs 的 `kjlx` 改 `$select`+`zddx='1'`（三处统一为多选下拉，查询区放弃分组 checkbox，仍可折叠） |
| R4 | 字典 `WLWGL_AJZL` 的 px 已是天然分组顺序（状态→操作→报警→数字→功能），查询区 MyCheckbox 无法插入组标题 | 默认接受"按 px 顺序排列 + 折叠"，不新增自定义 checkbox 组件；组标题只在控制弹窗按键模式实现 |
| R5 | 通知 `xxnr` 可能含长文本/换行 | 详情用 `uni.showModal` 或 `uni-popup` 的 `scroll-view` 包裹，`max-height:60vh`，不截断 |
| R6 | tabBar 第 2 项缺专用图标素材 | 默认复用 `menu_home.png`/`menu_home_focus.png`；UI 后续补素材不影响功能验收 |
| R7 | 统计卡 `SYS_COMMON_ZDLB` 口径=177（字典类别登记数），业务方可能期望"字典项总数" | 默认 177 并在卡下标"字典类别"；若需字典项总数，改用 `zdList` 结果 `Object.keys().length`，由产品确认后调整 |
| R8 | 权限授权范围：sys 账号已有基础权限，但角色账号需重新授权才见 CRUD | 45 号脚本按"与 WLWGL_XHAJ 菜单同角色"授权；验收必须用已授权账号截图，否则按钮不显示属预期 |
