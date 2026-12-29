# 测试用例清单

> 本文件按 AGENTS.md §2.12 维护，是 **活清单**——每条用例指向具体 `Class#method`，
> 新增/删除用例必须同步更新。本文档仅覆盖 **部署后真实环境测试层**（第 2.1 (c) 类），
> 单元测试/集成测试另行维护。

## 运行参数

```bash
mvn -o -ntp -pl services/sjsj -Dtest=AuthTest,MetaDataTest,KettleTest,DeploySmokeTest,LoginReverseProxyTest test \
  -Dsjsj.test.base-url=https://trimdata.cn:2001/sjds-ht \
  -Dsjsj.test.front-url=https://trimdata.cn:2001 \
  -Dsjsj.test.user=sys \
  -Dsjsj.test.password=xxx
```

my 环境（2000，反代回归）示例：

```bash
mvn -o -ntp -pl services/sjsj -Dtest=LoginReverseProxyTest test \
  -Dsjsj.test.base-url=https://trimdata.cn:2000/sjsj-ht \
  -Dsjsj.test.front-url=https://trimdata.cn:2000 \
  -Dsjsj.test.user=sys -Dsjsj.test.password=xxx
```

未配置 `base-url/user/password` 时自动跳过（Assumptions），不影响普通单元测试。

## 架构

| 类 | 职责 | 用例数 | 继承 |
|---|---|---|---|
| `BaseSmokeTest` | 公共基础设施：HttpClient / token / post / ok / body / pagedBody / login 等 | - | abstract |
| `AuthTest` | 登录 / 登出 / 错误密码 / 验证码 | 4 | BaseSmokeTest |
| `MetaDataTest` | 菜单树 / 系统列表 / 系统信息 / 系统消息 / 对象查询 / 翻页 / 条件查询 / 按钮探针 / 网关联动 / 上传错误 / 核心对象 / BUG-01 回归 | 13 主用例 + 18 参数化展开 ≈ 31 | BaseSmokeTest |
| `DictZdListTest` | 字典 zdList 拦截器加载（#51：数据对象页 Query 弹"没有配置对应的sql模板：zdList"回归） | 1（2 字典类别遍历） | BaseSmokeTest |
| `KettleTest` | 作业列表 / 转换列表 / 作业图字段配置可用性 | 3 | BaseSmokeTest |
| `KettleRestartTest` | T-57 服务重启后运行态作业必须有真实运行实例 | 1 | BaseSmokeTest |
| `KettleImageTest` | 作业图 PNG 真实产物 + 中文字形自检（@Tag("image")，需 putobj 权限单独跑） | 1 | BaseSmokeTest |
| `DeploySmokeTest` | 外网入口反代 / 前端静态入口 | 2 | BaseSmokeTest |
| `LoginReverseProxyTest` | nginx 双 context 反代严格回归（#45 my 无法登录根因） | 5（2 参数化×2 + 1） | BaseSmokeTest |
| `Issue27RegressionTest` | 工单 #27 角色授权权限树与 `pagekz` 整对象通用合并回归 | 3 | BaseSmokeTest |
| `IotDeploymentRegressionTest` | 工单 #28 物联网管理系统部署完整性（系统入口/菜单树/8 页面查询） | 10 | BaseSmokeTest |
| `Issue29FlowableRegressionTest` | 工单 #29 Flowable 完整样例（请假/销假/或签/并签/加签/退回/场景流程全覆盖） | 12 | BaseSmokeTest |
| `Issue50RegressionTest` | 工单 #50 403 授权对象在 ys 配套库真实 PASS（菜单权限码 authCode 回归） | 2 主用例 + 16 参数化展开 | BaseSmokeTest |
| `Issue53RegressionTest` | 工单 #53 演示环境还原与并发开关（多余系统入口/数据对象清理） | 4（1 参数化×3 + 3） | BaseSmokeTest |
| `Issue54RegressionTest` | 工单 #54 通知公告资源与作业管理操作列（补丁/基线 SQL/全局配置/外网可达） | 5（1 参数化×2 + 4） | 无继承（文件断言 + 外网可达） |
| `Issue58ExportRegressionTest` | 工单 #58 导出数据 HTTP200 + Excel 文件（commons-collections4 依赖冲突回归） | 1 + 3 参数化展开 | BaseSmokeTest |
| `Issue36RegressionTest` | 工单 #36 虚拟对象载体视图 v_xndx 缺失（xndx select 500 + 超集视图固化断言） | 4 参数化展开 + 1 | BaseSmokeTest |
| `SystematicSmokeTest` | **@Deprecated**，保留仅为向后兼容；所有用例已等价迁移到上述新类 | - | - |

---

## 用例清单

### AuthTest — 登录认证

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| A-01 | 登录 | 验证码端点可达 | `AuthTest#L01_captchaEndpoint` | HTTP 200 或 401；200 时 body 长度 > 100 | ✅ |
| A-02 | 登录 | 正确账密登录 | `AuthTest#L02_loginSuccess` | 业务 status=true；返回 token 非空 | ✅ |
| A-03 | 登录 | 错误密码被拒绝 | `AuthTest#L03_wrongPasswordRejected` | 业务 status=false；token 为空字符串 | ✅ |
| A-04 | 登出 | 退出登录 | `AuthTest#L04_logout` | 业务 status=true；返回体无后端异常关键字 | ✅ |

### MetaDataTest — 元数据 & 功能区查询

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| M-01 | 菜单 | 菜单树加载 | `MetaDataTest#M01_menuTree` | 业务 status=true；无后端异常关键字 | ✅ |
| M-02 | 菜单 | 系统列表 getTreeCN | `MetaDataTest#M02_systemList` | 业务 status=true；无后端异常关键字 | ✅ |
| M-03 | 首页 | 系统信息 xtjcxx | `MetaDataTest#M03_homeSystemInfo` | 业务 status=true；无后端异常关键字 | ✅ |
| M-04 | 首页 | 系统消息列表 | `MetaDataTest#M04_homeMessages` | 业务 status=true；无后端异常关键字 | ✅ |
| M-05-1 | 查询 | 数据对象管理 select | `MetaDataTest#Q01_objectSelect("SYS_SJGL_SJDX")` | status=true；list 存在；totalRow≥0 | ✅ |
| M-05-2 | 查询 | 字段管理 select | `MetaDataTest#Q01_objectSelect("SYS_SJGL_SJZD")` | 同上 | ✅ |
| M-05-3 | 查询 | 通用字典 select | `MetaDataTest#Q01_objectSelect("SYS_SJGL_TYZD")` | 同上 | ✅ |
| M-05-4 | 查询 | 作业管理 select | `MetaDataTest#Q01_objectSelect("KETTLE_GLPT_ZYGL")` | 同上 | ✅ |
| M-05-5 | 查询 | 转换管理 select | `MetaDataTest#Q01_objectSelect("KETTLE_GLPT_ZHGL")` | 同上 | ✅ |
| M-05-6 | 查询 | 用户管理 select | `MetaDataTest#Q01_objectSelect("SYS_QX_YHXX")` | 同上 | ✅ |
| M-05-7 | 查询 | 权限信息 select | `MetaDataTest#Q01_objectSelect("SYS_QX_QXXX")` | 同上 | ✅ |
| M-05-8 | 查询 | 系统消息 select | `MetaDataTest#Q01_objectSelect("SYS_PTGL_XTXX")` | 同上 | ✅ |
| M-06-1 | 翻页 | 数据对象管理分页一致 | `MetaDataTest#P01_pagination("SYS_SJGL_SJDX")` | totalRow 恒定；两页数据不同（当 total>pageSize） | ✅ |
| M-06-2 | 翻页 | 字段管理分页一致 | `MetaDataTest#P01_pagination("SYS_SJGL_SJZD")` | 同上 | ✅ |
| M-06-3 | 翻页 | 通用字典分页一致 | `MetaDataTest#P01_pagination("SYS_SJGL_TYZD")` | 同上 | ✅ |
| M-06-4 | 翻页 | 作业管理分页一致 | `MetaDataTest#P01_pagination("KETTLE_GLPT_ZYGL")` | 同上 | ✅ |
| M-06-5 | 翻页 | 转换管理分页一致 | `MetaDataTest#P01_pagination("KETTLE_GLPT_ZHGL")` | 同上 | ✅ |
| M-06-6 | 翻页 | 用户管理分页一致 | `MetaDataTest#P01_pagination("SYS_QX_YHXX")` | 同上 | ✅ |
| M-07-1 | 条件查询 | 数据对象按 dxdm 过滤 | `MetaDataTest#F01_filteredQuery("SYS_SJGL_SJDX","dxdm","SYS")` | status=true；无后端异常关键字；list 存在 | ✅ |
| M-07-2 | 条件查询 | 字段按 zddm 过滤 | `MetaDataTest#F01_filteredQuery("SYS_SJGL_SJZD","zddm","id")` | 同上 | ✅ |
| M-07-3 | 条件查询 | 用户按 yhdm 过滤 | `MetaDataTest#F01_filteredQuery("SYS_QX_YHXX","yhdm","sys")` | 同上 | ✅ |
| M-07-4 | 条件查询 | 作业按 jobname 过滤 | `MetaDataTest#F01_filteredQuery("KETTLE_GLPT_ZYGL","jobname","a")` | 同上 | ✅ |
| M-08-1 | 按钮探针 | 数据对象 dcmb 按钮 | `MetaDataTest#B01_buttonProbe("SYS_SJGL_SJDX","dcmb")` | HTTP 200/400；JSON 时无后端异常关键字 | ✅ |
| M-08-2 | 按钮探针 | 数据对象 dcdqysj 按钮 | `MetaDataTest#B01_buttonProbe("SYS_SJGL_SJDX","dcdqysj")` | 同上 | ✅ |
| M-08-3 | 按钮探针 | 字段 pzzd 按钮 | `MetaDataTest#B01_buttonProbe("SYS_SJGL_SJZD","pzzd")` | 同上 | ✅ |
| M-08-4 | 按钮探针 | 权限 download 按钮 | `MetaDataTest#B01_buttonProbe("SYS_QX_QTQX","download")` | 同上；非 JSON 二进制时仅断言非空 | ✅ |
| M-09 | 物联网 | 网关联动页面 | `MetaDataTest#S01_networkControlPage` | 无后端 SQL/Java 异常（业务 status 可能因数据对象不唯一为 false，属环境特性） | ✅ |
| M-10 | 物联网 | 上传错误列表 | `MetaDataTest#S02_uploadErrorPage` | 业务 status=true；无后端异常关键字 | ✅ |
| M-11 | 核心对象 | 核心对象 select 无 SQL 错误 | `MetaDataTest#coreObjectSelectsHaveNoDbError` | 遍历 SYS_QX_YHXX / SYS_SJGL_SJDX / SYS_SJGL_TYZD / KETTLE_GLPT_ZYGL；每个都 status=true + list 存在 + 无后端异常 | ✅ |
| M-12 | 分页 BUG-01 回归 | 用户列表分页 totalRow 恒定 | `MetaDataTest#listPaginationIsConsistent` | totalRow>0；两页 totalRow 相等；数据变化（当 total>5） | ✅ |
| M-13 | 功能区 | 四大功能区查询+翻页+条件查询组合 | `MetaDataTest#functionalAreasAndFilterQueryRegression` | 逐功能区 select + 翻页 totalRow 恒定 + 条件查询无 SQL 错误 | ✅ |

### DictZdListTest — 字典 zdList 拦截器（#51）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| ZD-01 | 字典 | zdList 经拦截器加载（两字典类别） | `DictZdListTest#zdListLoadsViaInterceptor` | 遍历 SYS_BDHC_HCFS / SYS_COMMON_JG；带 clearCache 绕过对象缓存；每个 HTTP 200 + code=200 + status=true；无"sql模板"/后端异常关键字 | ✅ |

### KettleTest — Kettle 链

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| K-01 | Kettle | 作业列表加载 | `KettleTest#jobListLoads` | 业务 status=true；totalRow≥0；无后端异常关键字 | ✅ |
| K-02 | Kettle | 转换列表加载 | `KettleTest#transformationListLoads` | 同上 | ✅ |
| K-03 | Kettle 作业图 | 作业图字段配置可用性（jcxx 返回 data.fields.zyt） | `KettleTest#jobImageConfigIsPresent` | 作业列表非空；idJob>0；jcxx status=true；`data.fields.zyt` 为对象且 `kzxxObj.cllxkz.zyt.show=true`（每个作业都有作业图，配置必须存在） | ✅ |

### KettleRestartTest — 重启后运行态作业恢复（#57）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| KR-01 | Kettle | 重启后 Running 作业有真实实例 | `KettleRestartTest#runningJobHasLiveInstanceAfterStartup` | 作业列表含 yxzt=Running；getLog HTTP 200 + status=true；msg 非空且不含"该作业当前未运行" | ✅（修复后） |

### KettleImageTest — 作业图 PNG 产物（@Tag("image")，单独运行）

> jcxx 生成 PNG 需账号具备 `putobj` 权限让 DB 记录装入 `data.obj`；权限不足时只返回基础信息无 PNG。
> 这不是"作业无图"，故从主套件拆出，在主套件外用 `-Dgroups=image` 单独跑。

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| KI-01 | Kettle 作业图 | PNG 真实产物 + 中文字形自检 | `KettleImageTest#jobImagePngAndChineseGlyph` | PNG 长度>100；签名 0x89+P；尺寸 ≥100×50；distinctColors≥3；zytFont.fontName 非空；chineseOk=true | 独立运行 |

### DeploySmokeTest — 部署冒烟

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| D-01 | 外网入口 | 反代 POST 可达 | `DeploySmokeTest#externalEntrypointAcceptsPost` | HTTP ≠ 405（ngingx 缺反代会返回 405）；HTTP 200 时解析 JSON 并断言 status=true | ✅ |
| D-02 | 前端入口 | 静态入口 HTTP 200 | `DeploySmokeTest#staticEntrypointIsServed` | HTTP 200；body 含 "登录"/"login"/"src=" 片段 | ✅ |

### LoginReverseProxyTest — 登录反代严格回归（#45）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| RP-01 | 登录反代 | 两 context 验证码端点 | `LoginReverseProxyTest#RP01_captchaEndpointStrict` | `/sjsj-ht` 与 `/sjds-ht` 均 HTTP **200**（严格，旧用例放过 401 漏检 404）；图片长度 >100 | ✅ |
| RP-02 | 登录反代 | 两 context 登录初始化 POST | `LoginReverseProxyTest#RP02_loginInitStrict` | 两个 context 的 `/default` 均 HTTP **200**；业务 status=true；无后端异常关键字 | ✅ |
| RP-03 | 登录反代 | 外网入口真实登录 | `LoginReverseProxyTest#RP03_loginSuccessViaFrontEntrypoint` | 业务 status=true；token 非空 | ✅ |

### IotDeploymentRegressionTest — 物联网管理系统部署完整性（#28）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I28-01 | 物联网 | 其他系统列表含物联网管理入口 | `IotDeploymentRegressionTest#I28_01_iotSystemListed` | getTreeCN 返回 WLWGL（名称物联网管理） | ✅ |
| I28-02 | 物联网 | 物联网管理菜单树完整 | `IotDeploymentRegressionTest#I28_02_iotMenuTreeLoaded` | treeRoot=WLWGL 返回 3 个二级菜单 + 8 个业务菜单节点 | ✅ |
| I28-03 | 物联网 | 8 个业务页面查询可用且表已初始化 | `IotDeploymentRegressionTest#I28_03_iotPagesQueryable` | 8 个对象 select：status=true、无后端异常、list 存在、totalRow>0 | ✅ |

### Issue27RegressionTest — 角色授权权限树与 pagekz 通用合并（#27）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I27-01 | 权限树 | pagekz 整对象合并顺序 | `Issue27RegressionTest#I27_01_pagekzDeepMergeRestored` | 无 `configuredPageSize` 定制；`assignDeep` 在 `selectReqData` 重建之后；历史 `pagerConfig` 整对象迁移 | ✅ |
| I27-02 | SQL 补丁 | 补丁27/28 幂等限定 | `Issue27RegressionTest#I27_02_patchHasIdempotentFixes` | `04_patch.sql` 含补丁27 `c.fqx IS NULL` 与补丁28 `c.mc LIKE 'ç%'` | ✅ |
| I27-03 | 角色授权 | 全量树与验证码节点 | `Issue27RegressionTest#I27_03_roleAuthTreeFullAndCaptchaCorrect` | HTTP 200、status=true、totalRow/list ≥1442；`QTQX_MRDL_scyzm` 名称「生成验证码」、fqx 指向 `QTQX_MRDL` | ✅ |

### Issue29FlowableRegressionTest — Flowable 完整样例（#29）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I29-01 | 工作流 | 内置业务模型齐全 | `Issue29FlowableRegressionTest#I29_01_builtinModelsRegistered` | 请假/销假/场景模型均已注册 | ✅ |
| I29-02 | 工作流 | 业务类型注册表驱动前端动态表单 | `Issue29FlowableRegressionTest#I29_02_bizTypesExposeFormSchema` | bizTypes 暴露 form schema | ✅ |
| I29-03 | 工作流 | 模型保存 + BPMN XML 在线部署 | `Issue29FlowableRegressionTest#I29_03_modelSaveAndDeploy` | 部署后可随时调整流程 | ✅ |
| I29-04 | 工作流 | 请假流程或签 | `Issue29FlowableRegressionTest#I29_04_leaveOrSign` | 任一候选人可办理 | ✅ |
| I29-05 | 工作流 | 请假流程并行分支并签 | `Issue29FlowableRegressionTest#I29_05_leaveParallelAllSign` | 全部办理人才继续 | ✅ |
| I29-06 | 工作流 | 加签：动态追加办理人 | `Issue29FlowableRegressionTest#I29_06_addSign` | 审批任务动态追加办理人 | ✅ |
| I29-07 | 工作流 | 退回：退回申请人重新提交 | `Issue29FlowableRegressionTest#I29_07_returnToApplicant` | 审批节点退回申请人 | ✅ |
| I29-08 | 工作流 | 销假流程关联请假实例 | `Issue29FlowableRegressionTest#I29_08_cancelLeaveEndToEnd` | 完整跑通端到端 | ✅ |
| I29-09 | 工作流 | 场景流程或签/并签/加签/退回 | `Issue29FlowableRegressionTest#I29_09_scenarioShowcase` | 全覆盖可操作 | ✅ |
| I29-10 | 工作流 | 流程图 SVG 实时渲染 | `Issue29FlowableRegressionTest#I29_10_diagramSvg` | 可渲染当前节点 | ✅ |
| I29-11 | 工作流 | 历史实例与已办任务追溯 | `Issue29FlowableRegressionTest#I29_11_historyQuery` | 历史可查询 | ✅ |
| I29-12 | 工作流 | 自定义 BPMN 部署后直接发起 | `Issue29FlowableRegressionTest#I29_12_customBusinessExtension` | 任意自定义流程可发起 | ✅ |

### Issue50RegressionTest — 403 授权对象 ys 配套库真实 PASS（#50）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I50-01 | 权限 | 带权限码查询无 403（8 对象参数化） | `Issue50RegressionTest#I50_01_queryWithAuthCode` | HTTP 200 + status=true + 无「没有操作权限」+ 无后端异常 + 有 list | ✅ |
| I50-02 | 权限 | 仅 dxdm 查询无 403（8 对象参数化） | `Issue50RegressionTest#I50_02_queryByDxdm` | 同上 | ✅ |

### Issue53RegressionTest — 演示环境还原与并发开关（#53）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I53-01 | 系统列表 | 只含数据世界/数据大师 | `Issue53RegressionTest#I53_01_onlyBaselineSystems` | 无多余系统入口 | ✅ |
| I53-02 | 系统列表 | 多余入口逐一清除（SJDS-SJSJ/SHRMYY/ZYZY 参数化） | `Issue53RegressionTest#I53_02_forbiddenSystemGone` | 每条逐一确认清除 | ✅ |
| I53-03 | 并发开关 | 默认关闭且代码保留、演示清理不进增量补丁 | `Issue53RegressionTest#I53_03_concurrencySwitchAndPatch` | 补丁幂等限定 | ✅ |
| I53-04 | 数据对象 | 多余系统的数据对象已从接口消失 | `Issue53RegressionTest#I53_04_forbiddenDataObjectsGone` | 接口不含多余对象 | ✅ |

### Issue54RegressionTest — 通知公告资源与作业管理操作列（#54）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I54-01 | 补丁 | 增量补丁含通知公告 URL 规范化修复 | `Issue54RegressionTest#I54_01_patchHasDocUrlFix` | 幂等 WHERE，避开 #53 保留的补丁20 编号 | ✅ |
| I54-02 | 补丁 | 作业管理操作列宽改由前端全局配置 | `Issue54RegressionTest#I54_02_patchHasOpColumnFix` | 撤销单对象 SQL 补丁 | ✅ |
| I54-03 | 基线 | 基线 SQL 公告正文不再使用脏相对路径 | `Issue54RegressionTest#I54_03_baselineHasNoBadRelPath` | 无脏相对路径 | ✅ |
| I54-04 | 外网 | 两环境图片下载 URL 真实可达（2001/2000 参数化） | `Issue54RegressionTest#I54_04_downloadReachable` | HTTP 200 image；公开无需登录 | ✅ |
| I54-05 | 全局配置 | 操作列宽由全局配置参数控制（250px） | `Issue54RegressionTest#I54_05_opColumnWidthViaGlobalConfig` | 不硬编码 200 也不给单对象配死宽度 | ✅ |

### Issue58ExportRegressionTest — 导出数据 HTTP200 + Excel（#58）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I58-01 | 导出 | 导出当前页 HTTP200 + Excel（3 对象参数化） | `Issue58ExportRegressionTest#I58_01_exportCurrentPage` | HTTP 200 + Excel 二进制流 + 文件体非空（PK/OOXML 魔数）+ 无后端异常关键字 | ✅ |

### Issue36RegressionTest — 虚拟对象载体视图 v_xndx 缺失（#36）

| 编号 | 模块 | 功能点 | 测试类/方法 | 断言 | 状态 |
|---|---|---|---|---|---|
| I36-01-1 | 虚拟对象 | xndx 对象 SYS_COMMON_XNDX select 无后端错误 | `Issue36RegressionTest#I36_01_xndxSelectNoBackendError("SYS_COMMON_XNDX")` | 业务 status=true；无 v_xndx doesn't exist / Unknown column 关键字（修复前 500） | ✅ |
| I36-01-2 | 虚拟对象 | xndx 对象 SYS_COMMON_XTQTZD select 无后端错误 | `Issue36RegressionTest#I36_01_xndxSelectNoBackendError("SYS_COMMON_XTQTZD")` | 同上（该对象字段多，覆盖字段级 select 列不足场景） | ✅ |
| I36-01-3 | 虚拟对象 | xndx 对象 SYS_FZGJ_JJM select 无后端错误 | `Issue36RegressionTest#I36_01_xndxSelectNoBackendError("SYS_FZGJ_JJM")` | 同上（mrpx='px,gxsj desc'，覆盖排序列缺失场景） | ✅ |
| I36-01-4 | 虚拟对象 | xndx 对象 SYS_TYGJ_SQLZX select 无后端错误 | `Issue36RegressionTest#I36_01_xndxSelectNoBackendError("SYS_TYGJ_SQLZX")` | 同上（SqlzxLjq 仅覆写 insert，select 走 DefaultLjq 基类） | ✅ |
| I36-02 | 补丁固化 | v_xndx 补建语句已进 04_patch.sql | `Issue36RegressionTest#I36_02_patchFixedInView` | 04_patch.sql 含 `CREATE OR REPLACE VIEW` 且含 v_xndx（幂等可重放） | ✅ |

> I36-01 为 @ParameterizedTest（@ValueSource 4 对象），上表按展开后逐对象登记，
> 保证每行可定位 Class#method（AGENTS.md §2.12 活清单要求）。

---

## 已知噪音（非缺陷，用户拍板不清理）

- 前端偶发 429，刷新恢复（P5.1.1）
- 网关每 10s Sentinel 规则刷新日志（P5.1.2）
- 合计显示 0.00、树无配置不展开、fytjxs=2 首次"统计中"（P5.1.3）
- kettle job 29 报 `user` 表缺失（P5.1.4）

## 历史类（已 @Deprecated，保留向后兼容）

| 类 | 迁移去向 | 备注 |
|---|---|---|
| `DeploySmokeTest`（旧） | 新版 `DeploySmokeTest`（仅部署级 2 条）+ `AuthTest` + `MetaDataTest` + `KettleTest` | 重写为部署冒烟专项 |
| `SystematicSmokeTest` | `AuthTest` + `MetaDataTest` | 标记 `@Deprecated`，保留源码仅用于 `-Dtest=SystematicSmokeTest` 向后兼容 |
