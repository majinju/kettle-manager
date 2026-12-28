# 15 Flowable：嵌入式工作流引擎

## 1. 在 Cloud 体系里它解决什么问题

- **流程编排**：审批、工单、物联网设备控制等"按固定步骤流转"的业务，不用在每个状态写 if-else。
- **状态持久化**：流程实例、任务、历史全部落库（ACT\_\* 表），服务重启后流程不丢。
- **标准 BPMN 2.0**：流程模型是 XML，可用 Flowable Modeler 画图，也能代码部署。

和 Kafka 的分工：**Kafka 是异步消息（事件驱动，不管流程状态），Flowable 是有状态流程（谁来做、做到哪一步、下一步去哪）**。

本环境不是独立部署 Flowable Server，而是 **Flowable 8.0 随 sjsj 主应用同栈运行**（`flowable-spring-boot-starter`）；引擎在 ys/my 均启用，旧版 `/demo/flowable/*` 五步接口仅 cloud profile 生效，工单 #29 新增的 `/demo/flowable/workspace/*` 完整工作台不限制 profile。

## 2. 核心概念

| 概念                | 说明                                        |
| ----------------- | ----------------------------------------- |
| ProcessDefinition | 流程定义，一个 BPMN XML 部署后生成一个定义（可多版本）          |
| Deployment        | 部署批次，一次部署可含多个流程定义                         |
| ProcessInstance   | 流程实例，定义的一次运行（如"张三的请假单"）                   |
| Task              | 用户任务，需要人工处理的节点（`flowable:assignee` 指定办理人） |
| Execution         | 执行流，实例中当前活跃的路径（并行网关时多条）                   |
| RepositoryService | 部署/查询流程定义                                 |
| RuntimeService    | 启动实例、操作执行流                                |
| TaskService       | 查询/完成任务                                   |

必须建立的直觉：

- **定义 ≠ 实例**：定义是"图纸"，实例是"按图纸造的一台机器"。同一个定义可启动 N 个实例。
- **任务完成驱动流转**：用户任务不 complete，流程就停在那一步。
- **版本递增**：同名流程 key 重新部署，版本号 +1；已启动的实例仍按旧版本走完。

## 3. 本环境部署与配置（随 app，无独立容器）

- 依赖：根 `pom.xml` 中 `flowable.version=8.0.0`，`flowable-spring-boot-starter` + UI（idm/modeler）+ `flowable-app-engine-rest`。
- 配置（`services/sjsj/src/main/resources/application.yaml`）：
  ```yaml
  spring:
    autoconfigure:
      # Flowable 自带 UserDetailsService 会替换 jingma 账号导致监控中心 401，只排除安全自动配置
      exclude:
        - org.flowable.spring.boot.FlowableSecurityAutoConfiguration
  flowable:
    database-schema-update: true   # 首次启动自动建 56 张 ACT_* 表
    process-definition-location-prefix: classpath*:/flowable/no-auto-deploy/
  ```
- 建表位置：`sjsj2_dev` 库，56 张 `ACT_*` 表（`ACT_RE_*` 仓库 / `ACT_RU_*` 运行时 / `ACT_HI_*` 历史 / `ACT_GE_*` 通用）。
- **刻意不走自动部署**：BPMN 放在 `classpath:/flowable/demo-process.bpmn20.xml`，由接口显式部署，保证每一步可验证。
- `database-schema-update: true` 仅首次建表需要，生产稳定后可改为 false 避免每次启动扫描。

## 4. 验证与常用命令

完整工作台前端入口（外网地址）：ys `https://trimdata.cn:2001/sjds/`、my `https://trimdata.cn:2000/`
→ 登录后进入「云能力Demo测试 → Flowable」标签。

旧版五步演示接口（仅 cloud profile 生效）调用示例（带登录 token）：

```bash
curl -s -H "token: $TOKEN" https://trimdata.cn:2000/sjds-ht/demo/flowable/deploy   # 部署流程模型
curl -s -H "token: $TOKEN" https://trimdata.cn:2000/sjds-ht/demo/flowable/start    # 启动实例
curl -s -H "token: $TOKEN" https://trimdata.cn:2000/sjds-ht/demo/flowable/tasks    # 查询任务
curl -s -H "token: $TOKEN" https://trimdata.cn:2000/sjds-ht/demo/flowable/complete # 完成任务
curl -s -H "token: $TOKEN" https://trimdata.cn:2000/sjds-ht/demo/flowable/status   # 状态汇总
```

实测结果（2026-12-01，`/demo/flowable/status`）：

```json
{"definitions":6,"runningInstances":1,"tasks":1}
```

说明引擎、建表、BPMN 部署、实例启动、任务查询整条链路可用。

数据库核对：

```sql
SELECT TABLE_SCHEMA, COUNT(*) FROM information_schema.TABLES
WHERE TABLE_NAME LIKE 'ACT_%' AND TABLE_SCHEMA LIKE 'sjsj2%' GROUP BY TABLE_SCHEMA;
-- sjsj2_dev 56
```

## 5. Spring Boot 接入样例

### 5.1 部署 BPMN 并启动实例

```java
Deployment deployment = repositoryService.createDeployment()
        .name("sjsj-demo-" + System.currentTimeMillis())
        .addClasspathResource("flowable/demo-process.bpmn20.xml")
        .deploy();
ProcessInstance instance = runtimeService.startProcessInstanceByKey("sjsjDemoProcess");
```

### 5.2 查询与完成任务

```java
Task task = taskService.createTaskQuery()
        .processDefinitionKey("sjsjDemoProcess")
        .orderByTaskCreateTime().desc().list().stream().findFirst().orElse(null);
if (task != null) {
    taskService.complete(task.getId());   // 完成即流转到下一节点
}
```

### 5.3 业务集成要点

- **业务主键关联**：启动实例时放变量 `runtimeService.startProcessInstanceByKey(key, Map.of("bizId", id))`，任务节点用 `${bizId}` 取回业务数据。
- **办理人**：BPMN 里 `flowable:assignee="${userCode}"`，启动变量传入；查询时 `taskService.createTaskQuery().taskAssignee(code)`。
- **事务**：Flowable 与业务共用一个 DataSource/事务管理器，`@Transactional` 内业务写库与流程推进原子提交。

## 6. 注意事项

1. **必须排除 FlowableSecurityAutoConfiguration**，否则监控中心 / actuator 的 Basic 认证（jingma）被替换成 Flowable 的 `flowable`/`flowable`，健康检查 401。
2. **UI 依赖已引入但当前未挂独立路由**：idm/modeler 的 jar 在依赖里，Modeler 页面需单独部署 UI 应用或加资源映射；本环境只用引擎 + demo 接口。
3. **`database-schema-update: true`** 会自动建表，但不会改已有表结构；升级 Flowable 版本要走官方 migration 脚本。
4. **不要依赖自动部署**：`process-definition-location-prefix` 指向空目录 `no-auto-deploy/`，流程由接口显式部署，版本可控。
5. **BPMN 的 process key 是唯一业务标识**：`startProcessInstanceByKey` 按 key 找**最新版本**，老实例不受影响。
6. **历史表会持续增长**：`ACT_HI_*` 记录所有已结束实例，定期归档，避免库膨胀。
7. **异步任务需要 AsyncExecutor**：本 demo 是同步用户任务，不需要；生产中有服务任务/定时器要开 `flowable.async-executor-activate=true`。

## 7. 面试常问

1. Flowable 和 Activiti 的关系？—— Flowable 是 Activiti 5 核心团队出走后 fork 的，架构更轻、社区活跃，BPMN 2.0 兼容更好。
2. ACT\_\* 表前缀含义？—— `RE` 仓库（静态定义）、`RU` 运行时（实例/任务/变量）、`HI` 历史、`GE` 通用（资源/属性）。
3. 流程挂了怎么排查？—— 看 `ACT_RU_EXECUTION`（卡在执行流）、`ACT_RU_TASK`（待办）、`ACT_RU_ACTOR`（候选人），结合 `ACT_HI_PROCINST` 历史。
4. 会签/或签怎么做？—— 多实例任务 `multiInstanceLoopCharacteristics`，`sequential=false` 并行会签，`completionCondition` 控制完成条件。
5. 和状态机有什么区别？—— 状态机适合简单状态流转（几个枚举），Flowable 适合有分支、并行、子流程、人工任务的复杂审批流。

---

## 8. 完整业务样例（工单 #29：请假 / 销假 + 审批场景全覆盖）

### 8.1 架构与落点

| 层 | 位置 | 职责 |
|---|---|---|
| BPMN 模型 | `services/sjsj/src/main/resources/flowable/*.bpmn20.xml` | 内置请假、销假、场景全覆盖三个可执行流程（含 BPMN DI 坐标） |
| 启动初始化 | `cn.trimdata.sjsj.demo.flowable.service.FlowBpmnBootstrap` | `ApplicationRunner` 幂等把内置 XML 写入 `ACT_RE_MODEL` 并部署，重启不重复升版本 |
| 业务注册表 | `cn.trimdata.sjsj.demo.flowable.domain.FlowBizRegistry` | 注册业务类型与动态表单字段；新增业务只需加一条描述 + 一份 BPMN |
| 统一服务 | `cn.trimdata.sjsj.demo.flowable.service.FlowWorkspaceService` | 模型保存/部署、实例发起/详情、任务办理/签收/加签/退回、历史查询 |
| 流程图 | `cn.trimdata.sjsj.demo.flowable.service.FlowDiagramService` | 基于 BPMN DI 自绘 SVG，高亮当前活跃节点 |
| REST 入口 | `cn.trimdata.sjsj.demo.flowable.controller.FlowWorkspaceController` | `/demo/flowable/workspace/**`，统一 `{status,msg,data}`，不限 profile |
| 前端工作台 | `web/sjsj-vue3-ts/src/views/kfzfw/kfgj/ynldemo/flowable/FlowableWorkspace.vue` | 业务发起 / 待办审批 / bpmn-js 可视化设计 / 场景学习 / 历史实例 |
| 回归用例 | `services/sjsj/src/test/java/cn/trimdata/sjsj/deploy/Issue29FlowableRegressionTest.java` | 12 条部署后真实 HTTP 用例，覆盖全部验收项 |

**数据落点（零新增业务表）**：模型源码存 `ACT_RE_MODEL` + `ACT_GE_BYTEARRAY`；业务表单数据随流程变量存 `ACT_RU_VARIABLE` / `ACT_HI_VARINST`；任务与身份链接存 `ACT_RU_TASK` / `ACT_RU_IDENTITYLINK`；历史存 `ACT_HI_*`。因此新增业务流程不需要改库表结构。

### 8.2 内置三个流程

1. **请假 `leaveProcess`**：填写请假单 → **部门主管或签**（`${deptApprovers}` 任一通过）→ 并行分叉：
   - **人事备案并签**（多实例 `${hrUsers}`，`nrOfCompletedInstances >= nrOfInstances`）
   - **复核会签**（`${generalManager}`，可加签、可退回）
   → 并行汇合 → 条件网关：`days > 3` 走总经理审批，否则直接结束。
2. **销假 `cancelLeaveProcess`**：填写销假单（选择关联的原请假实例 `leaveProcessInstanceId`）→ **销假主管或签** → **销假人事核验并签** → 条件网关：`needAttendanceAdjust` 为真走总经理确认，否则结束。请假实例与销假实例通过流程变量关联，形成真实业务闭环。
3. **场景全覆盖 `scenarioProcess`**：**或签** → 并行（**并签** + **加签主任务**）→ 条件网关：驳回走**退回修订**节点回到或签（可视化回路），通过则结束；同时支持通过 `/tasks/return` 直接移动执行流回退。

### 8.3 接口清单（`/demo/flowable/workspace`）

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/models` | 模型与最新流程定义列表 |
| GET | `/biz-types` | 业务类型与动态表单字段元数据 |
| GET | `/model/xml?key=` | 读取 BPMN XML（模型源码 / 内置资源 / 已部署定义） |
| POST | `/model/save` | 保存模型到 ACT_RE_MODEL；传入新 key 自动同步 process id |
| POST | `/model/deploy` | 部署 XML，生成新版本定义 |
| POST | `/instances/start` | 发起流程，自动规整集合/候选人/数值/布尔变量 |
| GET | `/instances`、`/instances/{id}` | 运行中/已结束实例与详情 |
| GET | `/instances/{id}/diagram` | 实时流程图 SVG（活跃节点高亮） |
| GET | `/tasks` | 按办理人/候选人/实例查询待办 |
| POST | `/tasks/complete`、`/tasks/claim` | 办理（通过/驳回）、或签签收 |
| POST | `/tasks/add-sign` | 动态加签（追加 candidate + participant 身份链接） |
| POST | `/tasks/return` | 退回指定节点（缺省首个用户任务） |
| GET | `/history` | 历史实例与已办任务 |

### 8.4 如何添加其他业务流程

1. 在前端「流程可视化设计」页拖拽设计或从空白模板新建，保存模型并部署；也可把 `.bpmn20.xml` 放 `resources/flowable/` 并在 `FlowWorkspaceService.BUILTIN_RESOURCES` 注册。
2. 在 `FlowBizRegistry` 构造器追加一条 `FlowBizDescriptor`，声明 key、名称与表单字段（字段名与 BPMN 变量一致）。
3. 前端业务下拉与动态表单自动出现该业务，无需改页面代码。已部署流程也可直接通过 `/instances/start` 传 `processKey` + `variables` 发起。

---

## 9. 开发踩坑与经验（工单 #29 实战记录）

1. **Flowable 8.0 与 6.x UI Modeler 不兼容**：根 POM 遗留 `flowable-spring-boot-starter-ui-modeler` 声明 `${flowable.version}=8.0.0`，但本地仓库只有 6.8.1 的 UI jar，直接引入会因版本错位启动失败。解决方案是前端用 `bpmn-js` 做可视化建模、后端用引擎原生 `ACT_RE_MODEL` 存模型源码，彻底解耦 UI 与引擎版本。
2. **8.0 与 6.x Java API 差异（编译期高频坑）**：
   - 新建模型是 `repositoryService.newModel()`，不是 `createModel()`；
   - 查询无 `limit(n)`，统一用 `Query.listPage(0, n)`；
   - `ProcessInstanceQuery` 排序用 `orderByStartTime()`（历史实例仍是 `orderByProcessInstanceStartTime()`）；
   - `HistoricTaskInstance` 在 `org.flowable.task.api.history`，`IdentityLink`/`IdentityLinkType` 在 `org.flowable.identitylink.api`；
   - `BpmnXMLConverter.convertToBpmnModel` 接收 `InputStreamProvider` 函数式参数，不是 `InputStream`。
3. **或签与加签的办理人语义**：`flowable:candidateUsers` 只是候选人；必须 `claim(taskId, user)` 后 `assignee` 才固定。若任务已被 A 认领，B 直接 complete 会绕过签收控制，服务层应显式校验并拒绝。加签用 `addCandidateUser` + `addUserIdentityLink(..., IdentityLinkType.PARTICIPANT)`，可在不重新部署定义的前提下扩展办理人。
4. **并签（多实例）集合变量类型**：`flowable:collection="${hrUsers}"` 要求变量为 `List` 或可解析集合，前端表单常传逗号字符串，必须在启动前统一转 `List<String>`；`elementVariable` 作为每个子任务的 `assignee` 表达式；`completionCondition` 中 `>` 要写成 `&gt;`。
5. **退回的两种实现与边界**：`ChangeActivityStateBuilder.moveActivityIdTo(currentActivityId, target)` 适合任意流程的通用退回，但要求源/目标在同一作用域（多实例子任务需先处理作用域），且不要对已结束实例调用；可视化回路（排他网关 + 驳回线回到前置节点）更适合作为可学习样例，两者在场景流程中同时提供以便对照。
6. **内置流程图只出 PNG/JPG**：`DefaultProcessDiagramGenerator` 底层走 `ImageIO.write`，不支持 SVG，且中文依赖镜像内 Noto Sans SC 字体。本项目改用 BPMN DI 坐标自绘 SVG（`FlowDiagramService`），无 AWT 字体依赖、支持活跃节点高亮；所以手写内置 BPMN 时**必须带 `bpmndi:BPMNDiagram` 坐标与连线 waypoint**，否则流程图为空白。
7. **模型 key 与 process id 同步**：`startProcessInstanceByKey` 按 BPMN `<process id>` 查找，而不是 `ACT_RE_MODEL.KEY`。在线「复制为新业务」时若只改模型 key 不改 XML 中的 process id，部署后仍会覆盖原流程；因此 `saveModel` 检测到两者不同会同步替换根 `<process id>`。
8. **自动部署开关**：`process-definition-location-prefix` 指向空目录 `no-auto-deploy/`，流程由 Bootstrap 与接口显式部署，避免重启时无脑升版本；`database-schema-update: true` 在版本一致时只校验不重复 DDL。
9. **安全自动配置排除**：`FlowableSecurityAutoConfiguration` 会替换 `spring.security.user` 的 jingma 账号导致监控中心 401，必须在 `spring.autoconfigure.exclude` 中排除（见 §3）。
10. **变量规整集中化**：表单提交的 `days`、`needAttendanceAdjust`、`approved` 可能是字符串，条件表达式 `${days > 3}`、`${approved == true}` 遇到字符串会求值异常；统一在 `normalizeVariables` 中转型并补齐默认值，避免流程卡死在网关。
11. **测试先行定位缺口**：先在真实外网地址跑 12 条回归用例，得到 12 条 404 FAIL，明确缺口是整套工作台接口而非单个流程；修复后再跑同一用例全 PASS，作为防回归资产留在仓库。
12. **ys 单体 entrypoint 的 jar 命名不一致（部署级坑）**：`docs/deploy/docker-compose.yml` 中 ys 单体原为 `-cp sjds.jar:lib/*`，而 `deploy.sh` 同步与指纹校验的都是 `sjsj.jar`（`Stage-App` 产物名）。新 jar 上传成功、指纹变化触发容器重建，但容器实际加载的仍是 12/15 遗留的旧 `sjds.jar`，导致新接口全部 404。已统一改为 `sjsj.jar` 并重放部署。排查手法：对比 `docker exec sjds-ys-sjsj ls -la sjds.jar` 与 `/data/sjds-ys/app/sjsj.jar` 的时间戳，不要只看部署脚本输出的成功日志。
13. **Vue 模板里把函数当对象访问**：`currentBiz = () => ...` 是函数，模板中写 `currentBiz.name` 取到的是压缩后函数名（如 `se`）、`currentBiz.fields` 为 `undefined`，导致业务表单标题显示乱码且全部字段消失（构建后才能复现）。必须用 `computed(() => ...)`，模板自动解包得到业务对象。
14. **静态直达路由不能是独立顶级路径**：主应用的 `setRouter(true)` 在 `zdpdxt` 模式下取 hash 第一段作为 `currentSystemCode` 并写入 localStorage；`/flowable-demo` 作为顶级路径会被当成不存在的系统编码，继而弹「没有该系统权限，请确认是否拥有该权限，重新登陆试试」并卡住登录。改用 `/sjdx/flowable-demo`，`path1==='sjdx'` 时框架不覆盖系统编码，直达入口与系统权限互不干扰。

---

## 10. 人工验证步骤（工单 #29）

外网入口（只用这两个）：ys `https://trimdata.cn:2001/sjds/`（公开账号 `sys`/`sys_123`），my `https://trimdata.cn:2000/`。

1. 登录 `https://trimdata.cn:2001/sjds/` 后，打开直达入口 `https://trimdata.cn:2001/sjds/#/sjdx/flowable-demo`（菜单入口：云能力Demo测试 → Flowable），确认出现「业务发起 / 待办与审批 / 流程可视化设计 / 场景学习 / 历史与实例」五个子页，且业务发起区显示「员工请假」标题与表单字段。
2. **请假闭环**：业务发起选「员工请假」→ 提交（默认 2 天、主管 zhangsan/lisi 或签、人事 hr1/hr2 并签）→ 查看绿色高亮流程图；切「待办与审批」，用 `lisi` 通过「部门主管或签」→ 依次办理两条「人事备案并签」与「复核会签」→ 实例结束。
3. **加签与退回**：发起新请假单 → 对「部门主管或签」点「加签」追加 `auditor` → 用 `auditor` 办理；另起一单点「退回」到 `submitLeave`，确认任务回到申请人 `sys`。
4. **销假闭环**：请假完成后，业务发起选「员工销假」→ 在「关联请假流程实例」选择已完成的请假实例 → 提交并完成「销假主管或签」「销假人事核验并签」→ 实例结束且流程图可见关联变量。
5. **在线可视化调整**：切「流程可视化设计」→ 选择 `leaveProcess` 加载画布 → 修改节点名称或连线 → 点「保存模型」与「部署上线」→ 新版本生效；或在「另存为新 key」输入新 key 点「复制为新业务」，再部署即可发起新流程。
6. **场景全覆盖**：切「场景学习」→ 一键发起 → 按或签、并签、加签、退回（驳回回路）逐步办理，核对每一种场景的节点行为。
