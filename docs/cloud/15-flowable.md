# 15 Flowable：嵌入式工作流引擎

## 1. 在 Cloud 体系里它解决什么问题

- **流程编排**：审批、工单、物联网设备控制等"按固定步骤流转"的业务，不用在每个状态写 if-else。
- **状态持久化**：流程实例、任务、历史全部落库（ACT\_\* 表），服务重启后流程不丢。
- **标准 BPMN 2.0**：流程模型是 XML，可用 Flowable Modeler 画图，也能代码部署。

和 Kafka 的分工：**Kafka 是异步消息（事件驱动，不管流程状态），Flowable 是有状态流程（谁来做、做到哪一步、下一步去哪）**。

本

环境不是独立部署 Flowable Server，而是 **Flowable 8.0 随 sjsj 主应用同栈运行**（`flowable-spring-boot-starter`），cloud profile 下启用。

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

演示接口（仅 cloud profile 生效），前端入口：`http://192.168.1.25:8096/` → 云能力 Demo → Flowable 标签。

```bash
# 依次调用（带登录 token）
curl -s -H "token: $TOKEN" http://192.168.1.25:8096/sjsj-ht/demo/flowable/deploy   # 部署流程模型
curl -s -H "token: $TOKEN" http://192.168.1.25:8096/sjsj-ht/demo/flowable/start    # 启动实例
curl -s -H "token: $TOKEN" http://192.168.1.25:8096/sjsj-ht/demo/flowable/tasks    # 查询任务
curl -s -H "token: $TOKEN" http://192.168.1.25:8096/sjsj-ht/demo/flowable/complete # 完成任务
curl -s -H "token: $TOKEN" http://192.168.1.25:8096/sjsj-ht/demo/flowable/status   # 状态汇总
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
