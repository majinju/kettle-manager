# 全局测试计划（PC + 移动端）

- 日期：2026-12-08
- 编写：software-qa-engineer-2（Edward）
- 测试环境：PC `http://192.168.1.25:8096`；H5 `http://192.168.1.25:8096/mobile/`；账号 `sys / sys_123`
- 架构要点：统一入口 `POST /sjsj-ht/default`，报文 `{sjdx:{dxdm}, sys:{cllx}, yobj, page:{pageNumber,pageSize,totalRequired}}`；通用列表组件 `web/sjsj-vue3-ts/src/components/MySelectGrid/index.tsx`；分页总量 `res.data.totalRow`；网关 Sentinel 流控/熔断规则持久化于 Nacos（`sjsj-gateway-gw-flow` / `sjsj-gateway-degrade`）

---

## 0. 当前已知缺陷（写入 checklist 的前提）

### BUG-01【P0】列表页"下一页没数据"（用户报障根因已定位）

- **现象**：任意列表页（如【平台管理→数据对象】`#/KFZFW/PTGL/SJDX`）翻页后表格"暂无数据"，且偶发"网络请求异常，请联系管理员"弹窗；各页面随机性"功能不正常"同源。
- **分页本体不是缺陷**（API 直测证据，均正确）：
  - `SYS_QX_YHXX`：第1页 rows=8 / totalRow=8；第2页 rows=0（仅8条，合法）。
  - `WLWGL_WGGL`：第1页 rows=10 / totalRow=19 / totalPage=2；第2页 rows=9（id 12~21），页码回显正确。
  - `SYS_SJGL_SJDX`（数据对象页，yxx=1）：第1页 rows=20 / totalRow=123 / totalPage=7；第2页 rows=20 / totalRow=123，`pageNumber=2` 回显正确。
  - 后端 `libs/myutils/.../iframe/PageInfo.java`：页码 1-based 且 getter/setter 双向钳制 ≥1（offset=(pageNumber-1)*pageSize）；前端 `SelectGridUtil.setPageNumber` 同样钳制，语义一致。
- **根因**：网关 Sentinel 熔断规则（Nacos `sjsj-gateway-degrade`）：慢调用 RT 阈值 300ms、统计窗口 10s、minRequestAmount=10、慢比例 >0.5 → 熔断 OPEN 10s，OPEN 期间**所有**请求返回 `429 {"code":429,"message":"请求过于频繁"}`。服务器 load 10~20、SQL 普遍 >300ms，慢比例长期超阈 → 熔断反复 OPEN/CLOSED。前端翻页一次触发 list+total 两条请求（数据对象页 fytjxs=2），命中熔断即表格空。
- **前端放大因素**：`web/sjsj-vue3-ts/src/axios/index.ts` 把 429 当普通错误弹"网络请求异常"；`SelectGridUtil.tsx getListMr().catch` 仅 console.log，表格残留空数据，用户无感知是限流。
- **修复方案**：
  1.【运维，立即】调高 Nacos `sjsj-gateway-degrade` 阈值：RT 300→2000ms、slowRatioThreshold 0.5→0.8、minRequestAmount 10→20；或临时删除该规则。同时排查服务器 load 10~20 的根因（DB 慢 SQL/资源争抢）。
  2.【前端，P0】`axios/index.ts` 识别 429：提示"系统繁忙，请稍后重试"，并对 select 类请求自动重试 1~2 次（退避 1s/2s）；`SelectGridUtil.tsx getListMr` catch 时保留旧数据并给出明确提示，不清空表格。
  3.【回归】修复后在数据对象页（124条）连续翻页 3 页、快速翻页 5 次，断言每页 rows=20、totalRow=123 恒定。
- checklist 中所有列表页分页用例均标注【当前已知缺陷 BUG-01】。

---

## 1. 页面清单（盘点结果）

### 1.1 PC 端

页面 = 菜单驱动（SYS_QX_CDXX，动态路由 `#/KFZFW/...`，由 `components/Sjdx` → `MyForm` → `MySelectGrid` 渲染通用列表）+ 定制页面（src/views）。

**A. 通用列表页（菜单实测可见分组）**

| # | 菜单路径 | 对象代码(推测) | 核心功能 |
|---|---|---|---|
| A01 | 平台管理→数据对象 | SYS_SJGL_SJDX | 查询/新增/编辑/删除/详情/分页/合计/异步统计 |
| A02 | 平台管理→数据字段 | SYS_SJGL_ZDXX | 同上 |
| A03 | 平台管理→字典管理 | SYS_SJGL_TYZD | 同上+字典项维护 |
| A04 | 平台管理→大字典管理 | SYS_SJGL_DZD | 分页搜索下拉、大字典 |
| A05 | 平台管理→数据载体 | SYS_SJGL_SJZT | 同上 |
| A06 | 平台管理→应用管理 | SYS_JCGL_YYXX | 同上 |
| A07 | 平台管理→服务器 | SYS_JCGL_FWQ | 同上 |
| A08 | 平台管理→文件管理 | SYS_SJGL_FILE | 上传/下载/预览/删除 |
| A09 | 平台管理→访问日志 | SYS_LOG_FWRRZ | 查询/分页/详情（只读） |
| A10 | 平台管理→后台日志 | SYS_LOG_XTRZ | 查询/分页/详情（只读） |
| A11 | 平台管理→编码管理 | SYS_JCGL_BMGL | 编码规则 CRUD |
| A12 | 平台管理→文档资料 | QTQX_WDGL | 帮助文档查询/详情 |
| A13 | 平台管理→系统参数 | SYS_JCGL_XTCS | 参数 CRUD |
| A14 | 权限管理（用户/机构/角色/菜单/权限） | SYS_QX_* | 授权树复选、级联 |
| A15 | 运行监控 | SYS_YXJK_* | 监控查询 |
| A16 | 其他功能→开发者服务 | KFZFW_* | 通知公告等 |
| A17 | 智能交换 / 数据统计 / 辅助工具 | 业务对象 | 按菜单实际配置 |

**B. 定制页面（src/views）**

| # | 页面 | 路径/文件 | 核心功能 |
|---|---|---|---|
| B01 | 登录 | views/common/Login | 登录/验证码/忘记密码/公告弹窗 |
| B02 | 主框架/首页 | views/common/Home | 菜单渲染、tab 页签、系统切换、关闭标签、通知公告、退出 |
| B03 | 物联网控制 | views/wlwgl/control | 控制弹窗（协议四段、按键7组、启动、缺少必填项红框）、型号按键列表 CRUD、权限 |
| B04 | 开发者服务-平台管理 | views/kfzfw/ptgl/wjgl | 文件管理页 |
| B05 | 开发者服务-权限管理 | views/kfzfw/qxgl/qxxx | 权限信息页 |
| B06 | 开发者服务-开发工具 | views/kfzfw/kfgj | 在线编辑器、演示页(kfgj/ynldemo、custom/demo) |
| B07 | 数据展示-账户/资源管理 | views/sjds/zhgl、zygl | 定制管理页 |
| B08 | 通用弹窗/详情 | components/MyForm | 表单校验、必填星号、JSON 编辑器、图片预览 |

### 1.2 移动端（web/sjsj-mobile，pages.json）

| # | 页面 | path | 核心功能 |
|---|---|---|---|
| M01 | 登录 | pages/login/view/index | 账密登录、绑定账号、注册 |
| M02 | 首页(tab) | pages/home/dashboard/view/index | Banner+统计卡(19/177/0)+通知卡+4宫格、通知已读 |
| M03 | 业务(tab) | pages/home/view/index | 业务列表、胶囊切换、对象入口 |
| M04 | 我的(tab) | pages/my/view/index | 个人信息/编辑/退出 |
| M05 | 字典管理 | pages/zdgl/view/index | 字典查询/维护 |
| M06 | 数据对象列表/详情/编辑 | pages/sjdx/view/index|detail|update | 列表分页、详情、编辑保存 |

---

## 2. 分级测试 Checklist

优先级定义：**P0**=核心链路（登录、列表分页、CRUD、控制弹窗、移动三页）；**P1**=常用功能（导出、日志、字典、授权）；**P2**=边缘场景（自定义列、图表模式、大字典、编码管理等）。

### P0-1 登录/会话（PC B01 + M01）

| 用例 | 步骤 | 预期 | 状态 |
|---|---|---|---|
| P0-1-1 | PC 正确账密登录 | 进入首页，菜单加载完整 | 待测 |
| P0-1-2 | 错误密码 | 提示错误，失败后再登录出验证码 | 待测 |
| P0-1-3 | token 失效后操作 | 弹"重新登陆"确认框→跳登录页 | 待测 |
| P0-1-4 | H5 登录→三 tab 可见 | 首页/业务/我的 | 待测 |
| P0-1-5 | 登录期间网关 429 | 见 BUG-01 前端容错方案（当前：弹"网络请求异常"且可能白屏，需修复） | 【关联 BUG-01】 |

### P0-2 通用列表页分页（A01~A17 公共用例，逐页执行）

| 用例 | 步骤 | 预期 | 状态 |
|---|---|---|---|
| P0-2-1 | 首屏自动查询（cscx=1 对象） | 有数据，行数=pageSize 与 totalRow 取小 | 待测 |
| P0-2-2 | 点下一页 | 第二页有数据且与第一页不同；【当前已知缺陷 BUG-01：429 时表格空】 | 【BUG-01】 |
| P0-2-3 | 翻到末页 | 行数=totalRow-(totalPage-1)*pageSize | 待测 |
| P0-2-4 | 末页点下一页 | 页码不动，无报错 | 待测 |
| P0-2-5 | 切换 pageSize 20/50/100 | 重查第1页，totalRow 不变 | 待测 |
| P0-2-6 | 跳页输入超大页码 | 钳制到 totalPage（后端 PageInfo.setTotalRow 已处理） | 待测 |
| P0-2-7 | 输入查询条件后查询 | 回第1页，条件生效 | 待测 |
| P0-2-8 | 查询后翻页 | 条件保持（yobj 持久） | 待测 |
| P0-2-9 | 清空条件查询 | 全量数据 | 待测 |
| P0-2-10 | totalRow 回显 | 分页器总数=res.data.totalRow | 【BUG-01】 |
| P0-2-11 | fytjxs=2 页（如数据对象） | "统计中"→点统计/自动出总数；翻页仍正确 | 【BUG-01】 |
| P0-2-12 | 树形列表（有配置对象）展开子级 | 懒加载子节点正确 | 待测 |

### P0-3 数据对象页 CRUD（A01，用户报障页面）

| 用例 | 步骤 | 预期 | 状态 |
|---|---|---|---|
| P0-3-1 | 新增对象（必填校验+保存） | 保存成功列表刷新 | 待测 |
| P0-3-2 | 编辑对象字段 | 保存生效 | 待测 |
| P0-3-3 | 删除对象 | 二次确认后删除、列表刷新、totalRow 减1 | 待测 |
| P0-3-4 | 新增按钮 sfxyxzjl | 未选行时新增不弹"请选择要操作的数据"（已修复项回归） | 待测 |
| P0-3-5 | 行内"更多操作" | 超出按钮收进下拉且可用 | 待测 |
| P0-3-6 | 操作全部数据勾选 | 批量操作覆盖全部（谨慎：测试环境执行） | 待测 |

### P0-4 物联网控制（B03，业务核心）

| 用例 | 步骤 | 预期 | 状态 |
|---|---|---|---|
| P0-4-1 | 控制弹窗标题唯一 | 仅一处标题 | 待测 |
| P0-4-2 | 协议四段层级/按键7组网格 | 布局与设计一致 | 待测 |
| P0-4-3 | 空参点启动 | 弹"缺少必填项：…"+红框 | 待测 |
| P0-4-4 | 协议必填校验（radio） | 不选协议不能启动 | 待测 |
| P0-4-5 | 按键点击执行 | 指令下发反馈正常 | 待测 |
| P0-4-6 | 型号按键列表 CRUD | 控制器下拉过滤、展开分组、新建/编辑/删除可用 | 待测 |
| P0-4-7 | 菜单授权可见性 | 无权限用户不显示 | 待测 |

### P0-5 移动端三页（M02~M04）

| 用例 | 步骤 | 预期 | 状态 |
|---|---|---|---|
| P0-5-1 | 首页统计卡 19/177/0 | 与 API totalRow 一致 | 待测 |
| P0-5-2 | 通知卡点击已读 | 标记已读、角标更新 | 待测 |
| P0-5-3 | 4宫格跳转 | 进入对应列表页 | 待测 |
| P0-5-4 | 业务页列表分页 | 【BUG-01 同源：H5 列表分页请求同样会 429】 | 【BUG-01】 |
| P0-5-5 | 业务页胶囊切换 | 切换对象列表刷新 | 待测 |
| P0-5-6 | 我的-编辑资料-保存 | 保存并回显 | 待测 |
| P0-5-7 | H5 字典/数据对象页（M05/M06） | 查询、详情、编辑保存 | 待测 |

### P1（摘要）

- P1-1 文件管理上传/下载/删除（A08/B04）
- P1-2 访问/后台日志查询详情（A09/A10）
- P1-3 权限管理授权树勾选保存（A14）
- P1-4 字典管理 CRUD + 大字典分页搜索（A03/A04）
- P1-5 通知公告弹窗（登录后公告）
- P1-6 导出（dcsj/dcdqysj/dcmb 三种）与上传回执（错误列表弹窗）
- P1-7 表格编辑模式批量保存（plbc 校验不通过提示）

### P2（摘要）

- P2-1 自定义列（custom storage 持久化）、列宽拖拽
- P2-2 列表模式切换（lbmskz 图表 echarts 渲染）
- P2-3 排序（yxpx 字段 sortChange → orderBy）
- P2-4 大字典 MyDownList/MyDownListMultiple 分页搜索
- P2-5 帮助文档弹窗（myHelp）、水印、音频提醒（bjsy）
- P2-6 编码管理、系统参数（A11/A13）
- P2-7 开发工具/演示页（B06/B07）

---

## 3. 执行注意事项

1. **限流环境**：网关熔断反复 OPEN（BUG-01），自动化/人工执行任何用例都必须：请求间隔 ≥3s；失败先判 429 再定性，重试 2 次后再记录缺陷；登录接口同样会被 429。
2. **数据只读原则**：CRUD 用例在测试环境执行，删除用例使用自建数据，不动存量数据（W 规则：不修改产品代码/数据库）。
3. **记录格式**：每条用例记录 请求报文(page/pageNumber/totalRequired) + res.data.totalRow + list.length + 截图。
4. **已知误报源**：合计行"0.00"、树形对象无树配置时不显示展开、fytjxs=2 页首次进入显示"统计中"——均为设计行为，不算缺陷。
