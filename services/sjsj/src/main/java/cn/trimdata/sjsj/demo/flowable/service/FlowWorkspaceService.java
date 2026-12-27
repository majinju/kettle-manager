package cn.trimdata.sjsj.demo.flowable.service;

import cn.trimdata.sjsj.demo.flowable.domain.FlowBizRegistry;
import org.flowable.bpmn.converter.BpmnXMLConverter;
import org.flowable.bpmn.model.BpmnModel;
import org.flowable.engine.HistoryService;
import org.flowable.engine.RepositoryService;
import org.flowable.engine.RuntimeService;
import org.flowable.engine.TaskService;
import org.flowable.engine.history.HistoricProcessInstance;
import org.flowable.task.api.history.HistoricTaskInstance;
import org.flowable.variable.api.history.HistoricVariableInstance;
import org.flowable.engine.repository.Deployment;
import org.flowable.engine.repository.DeploymentBuilder;
import org.flowable.engine.repository.Model;
import org.flowable.engine.repository.ProcessDefinition;
import org.flowable.engine.runtime.ChangeActivityStateBuilder;
import org.flowable.engine.runtime.ProcessInstance;
import org.flowable.identitylink.api.IdentityLink;
import org.flowable.identitylink.api.IdentityLinkType;
import org.flowable.task.api.Task;
import org.springframework.stereotype.Service;

import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Flowable 流程工作台统一服务（工单 #29）。
 *
 * <p>把引擎的仓库/运行时/任务/历史 API 收敛为业务可复用的操作：
 * BPMN 模型在线保存与部署、业务发起、或签/并签/加签/退回、历史追溯与流程图。
 * 业务单据数据随流程实例变量持久化在 ACT_RU_VARIABLE / ACT_HI_VARINST，
 * 无需额外业务表，新增业务流程只需提供一个 BPMN 并可注册元数据。</p>
 */
@Service
public class FlowWorkspaceService {

    /** 内置样例：流程 key → classpath 资源路径（由 FlowBpmnBootstrap 幂等部署） */
    public static final Map<String, String> BUILTIN_RESOURCES;

    static {
        Map<String, String> m = new LinkedHashMap<>();
        m.put("leaveProcess", "flowable/leave-process.bpmn20.xml");
        m.put("cancelLeaveProcess", "flowable/cancel-leave-process.bpmn20.xml");
        m.put("scenarioProcess", "flowable/scenario-process.bpmn20.xml");
        BUILTIN_RESOURCES = Collections.unmodifiableMap(m);
    }

    /** 多实例集合变量：启动时统一规整为 List<String> */
    private static final Set<String> COLLECTION_VARS = new LinkedHashSet<>(Arrays.asList("hrUsers", "andUsers"));

    /** 或签候选人变量：启动时统一规整为逗号分隔字符串 */
    private static final Set<String> CANDIDATE_VARS = new LinkedHashSet<>(Arrays.asList("deptApprovers", "orUsers"));

    private final RepositoryService repositoryService;
    private final RuntimeService runtimeService;
    private final TaskService taskService;
    private final HistoryService historyService;
    private final FlowBizRegistry bizRegistry;
    private final FlowDiagramService diagramService;

    public FlowWorkspaceService(RepositoryService repositoryService, RuntimeService runtimeService,
                                TaskService taskService, HistoryService historyService,
                                FlowBizRegistry bizRegistry, FlowDiagramService diagramService) {
        this.repositoryService = repositoryService;
        this.runtimeService = runtimeService;
        this.taskService = taskService;
        this.historyService = historyService;
        this.bizRegistry = bizRegistry;
        this.diagramService = diagramService;
    }

    // ========== 元数据与模型 ==========

    /** 返回注册的业务类型（前端动态表单数据源） */
    public Map<String, Object> bizTypes() {
        return ok(bizRegistry.all(), "业务类型查询成功");
    }

    /** 返回可在线编辑的模型列表与已部署流程定义（按 key 去重取最新版本） */
    public Map<String, Object> models() {
        List<Map<String, Object>> list = new ArrayList<>();
        Map<String, Model> modelsByKey = new LinkedHashMap<>();
        for (Model m : repositoryService.createModelQuery().orderByCreateTime().asc().list()) {
            if (m.getKey() != null) modelsByKey.put(m.getKey(), m);
        }
        Map<String, ProcessDefinition> defsByKey = new LinkedHashMap<>();
        for (ProcessDefinition d : repositoryService.createProcessDefinitionQuery().latestVersion().list()) {
            defsByKey.put(d.getKey(), d);
        }
        Set<String> keys = new LinkedHashSet<>(BUILTIN_RESOURCES.keySet());
        keys.addAll(modelsByKey.keySet());
        keys.addAll(defsByKey.keySet());
        for (String key : keys) {
            Model model = modelsByKey.get(key);
            ProcessDefinition def = defsByKey.get(key);
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", model == null ? key : model.getId());
            item.put("key", key);
            item.put("name", def != null ? def.getName() : (model != null ? model.getName() : key));
            item.put("modelId", model == null ? null : model.getId());
            item.put("deploymentId", def == null ? null : def.getDeploymentId());
            item.put("definitionId", def == null ? null : def.getId());
            item.put("version", def == null ? null : def.getVersion());
            item.put("builtin", BUILTIN_RESOURCES.containsKey(key));
            item.put("hasEditorSource", model != null && model.hasEditorSource());
            item.put("deployed", def != null);
            list.add(item);
        }
        return ok(list, "模型列表查询成功");
    }

    /** 返回指定 key 的 BPMN XML：优先 ACT_RE_MODEL 编辑源码，其次内置资源，最后已部署定义 */
    public Map<String, Object> modelXml(String key) {
        try {
            String xml = resolveBpmnXml(key, null, null);
            Model model = repositoryService.createModelQuery().modelKey(key).latestVersion().singleResult();
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("key", key);
            data.put("name", model != null ? model.getName() : key);
            data.put("modelId", model == null ? null : model.getId());
            data.put("bpmnXml", xml);
            return ok(data, "模型XML查询成功");
        } catch (Exception e) {
            return fail("读取模型XML失败：" + e.getMessage());
        }
    }

    /**
     * 保存在线设计的 BPMN 模型到 ACT_RE_MODEL（含 editorSource）。
     * 若传入 key 与 XML 中的 process id 不同，自动同步 process id 以支持"另存为新业务"。
     */
    public Map<String, Object> saveModel(String modelId, String key, String name, String bpmnXml) {
        try {
            BpmnModel parsed = validateXml(bpmnXml);
            String actualKey = key != null && !key.isBlank() ? key.trim() : parsed.getMainProcess().getId();
            String normalized = normalizeProcessId(bpmnXml, parsed.getMainProcess().getId(), actualKey);
            validateXml(normalized);
            Model model;
            if (modelId != null && !modelId.isBlank()) {
                model = repositoryService.getModel(modelId);
                if (model == null) return fail("模型不存在：" + modelId);
            } else {
                model = repositoryService.newModel();
                model.setKey(actualKey);
            }
            model.setName(name == null || name.isBlank() ? actualKey : name);
            model.setVersion((model.getVersion() == null ? 0 : model.getVersion()) + 1);
            repositoryService.saveModel(model);
            repositoryService.addModelEditorSource(model.getId(), normalized.getBytes(StandardCharsets.UTF_8));
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("modelId", model.getId());
            data.put("key", actualKey);
            data.put("name", model.getName());
            data.put("version", model.getVersion());
            return ok(data, "模型保存成功");
        } catch (Exception e) {
            return fail("模型保存失败：" + e.getMessage());
        }
    }

    /** 部署 BPMN XML（来自模型库 / 内置资源 / 请求体），返回新版本流程定义信息 */
    public Map<String, Object> deployModel(String modelId, String key, String name, String bpmnXml) {
        try {
            String xml = resolveBpmnXml(key, modelId, bpmnXml);
            BpmnModel parsed = validateXml(xml);
            String processKey = parsed.getMainProcess().getId();
            String deployName = name == null || name.isBlank()
                    ? (parsed.getMainProcess().getName() == null ? processKey : parsed.getMainProcess().getName())
                    : name;
            DeploymentBuilder builder = repositoryService.createDeployment()
                    .name(deployName)
                    .key(processKey)
                    .addString(processKey + ".bpmn20.xml", xml);
            Deployment deployment = builder.deploy();
            ProcessDefinition def = repositoryService.createProcessDefinitionQuery()
                    .deploymentId(deployment.getId()).singleResult();
            Model model = modelId != null && !modelId.isBlank()
                    ? repositoryService.getModel(modelId)
                    : repositoryService.createModelQuery().modelKey(processKey).latestVersion().singleResult();
            if (model != null) {
                model.setDeploymentId(deployment.getId());
                repositoryService.saveModel(model);
            }
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("deploymentId", deployment.getId());
            data.put("definitionId", def == null ? null : def.getId());
            data.put("key", def == null ? processKey : def.getKey());
            data.put("name", deployName);
            data.put("version", def == null ? null : def.getVersion());
            return ok(data, "流程部署成功");
        } catch (Exception e) {
            return fail("流程部署失败：" + e.getMessage());
        }
    }

    // ========== 实例与任务 ==========

    /** 启动流程实例，规整变量后返回实例、变量与首节点任务 */
    public Map<String, Object> startProcess(String processKey, String businessKey, Map<String, Object> variables) {
        try {
            if (processKey == null || processKey.isBlank()) return fail("processKey 不能为空");
            Map<String, Object> vars = normalizeVariables(variables);
            ProcessInstance pi = (businessKey == null || businessKey.isBlank())
                    ? runtimeService.startProcessInstanceByKey(processKey, vars)
                    : runtimeService.startProcessInstanceByKey(processKey, businessKey, vars);
            Map<String, Object> data = instanceData(pi.getId());
            return ok(data, "流程发起成功");
        } catch (Exception e) {
            return fail("流程发起失败：" + e.getMessage());
        }
    }

    /** 查询运行中实例或已结束实例（limit 最大 100） */
    public Map<String, Object> instances(String key, boolean finished, int limit) {
        int size = Math.max(1, Math.min(limit <= 0 ? 30 : limit, 100));
        List<Map<String, Object>> list = new ArrayList<>();
        if (finished) {
            for (HistoricProcessInstance h : historyService.createHistoricProcessInstanceQuery()
                    .finished().orderByProcessInstanceEndTime().desc().listPage(0, size)) {
                if (key != null && !key.isBlank() && !key.equals(h.getProcessDefinitionKey())) continue;
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("processInstanceId", h.getId());
                m.put("businessKey", h.getBusinessKey());
                m.put("processDefinitionId", h.getProcessDefinitionId());
                m.put("key", h.getProcessDefinitionKey());
                m.put("startTime", h.getStartTime());
                m.put("endTime", h.getEndTime());
                m.put("ended", true);
                list.add(m);
            }
        } else {
            for (ProcessInstance pi : runtimeService.createProcessInstanceQuery()
                    .orderByStartTime().desc().listPage(0, size)) {
                if (key != null && !key.isBlank() && !key.equals(pi.getProcessDefinitionKey())) continue;
                Map<String, Object> data = instanceData(pi.getId());
                data.remove("variables");
                list.add(data);
            }
        }
        return ok(list, "实例列表查询成功");
    }

    /** 查询单个实例详情（含变量、当前待办与活跃节点） */
    public Map<String, Object> instanceDetail(String processInstanceId) {
        try {
            return ok(instanceData(processInstanceId), "实例详情查询成功");
        } catch (Exception e) {
            return fail("实例详情查询失败：" + e.getMessage());
        }
    }

    /** 查询任务列表，支持按办理人/候选人/实例过滤 */
    public Map<String, Object> tasks(String assignee, String candidate, String processInstanceId, int limit) {
        int size = Math.max(1, Math.min(limit <= 0 ? 50 : limit, 200));
        org.flowable.task.api.TaskQuery q = taskService.createTaskQuery();
        if (processInstanceId != null && !processInstanceId.isBlank()) q.processInstanceId(processInstanceId);
        if (assignee != null && !assignee.isBlank()) q.taskAssignee(assignee);
        if (candidate != null && !candidate.isBlank()) q.taskCandidateOrAssigned(candidate);
        List<Map<String, Object>> list = new ArrayList<>();
        for (Task t : q.orderByTaskCreateTime().desc().listPage(0, size)) list.add(taskData(t));
        return ok(list, "任务查询成功");
    }

    /** 办理任务：支持或签签收、通过/驳回、加签后由新办理人完成 */
    public Map<String, Object> completeTask(String taskId, String action, String assignee,
                                            String comment, Map<String, Object> variables) {
        try {
            Task task = taskService.createTaskQuery().taskId(taskId).singleResult();
            if (task == null) return fail("任务不存在：" + taskId);
            if (assignee != null && !assignee.isBlank()) {
                if (task.getAssignee() == null || task.getAssignee().isBlank()) {
                    taskService.claim(taskId, assignee);
                } else if (!assignee.equals(task.getAssignee())) {
                    // 或签任务已由他人签收时，明确拒绝而不是静默错误办理
                    return fail("任务已由 " + task.getAssignee() + " 认领，不能由 " + assignee + " 办理");
                }
            }
            Map<String, Object> vars = normalizeVariables(variables);
            if (action != null && !action.isBlank()) {
                vars.put("lastAction", action);
                vars.put("approved", "approve".equalsIgnoreCase(action));
            }
            if (comment != null && !comment.isBlank()) vars.put("lastComment", comment);
            String pid = task.getProcessInstanceId();
            taskService.complete(taskId, vars);
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("completedTaskId", taskId);
            data.put("processInstanceId", pid);
            data.put("ended", runtimeService.createProcessInstanceQuery().processInstanceId(pid).count() == 0);
            data.put("nextTasks", findTasks(pid));
            return ok(data, "任务办理成功");
        } catch (Exception e) {
            return fail("任务办理失败：" + e.getMessage());
        }
    }

    /** 或签任务显式签收 */
    public Map<String, Object> claimTask(String taskId, String assignee) {
        try {
            Task task = taskService.createTaskQuery().taskId(taskId).singleResult();
            if (task == null) return fail("任务不存在：" + taskId);
            taskService.claim(taskId, assignee);
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("taskId", taskId);
            data.put("assignee", assignee);
            return ok(data, "任务签收成功");
        } catch (Exception e) {
            return fail("任务签收失败：" + e.getMessage());
        }
    }

    /** 加签：为任务追加候选办理人（participant 身份链接 + candidate 身份链接） */
    public Map<String, Object> addSign(String taskId, List<String> userIds, String comment) {
        try {
            Task task = taskService.createTaskQuery().taskId(taskId).singleResult();
            if (task == null) return fail("任务不存在：" + taskId);
            if (userIds == null || userIds.isEmpty()) return fail("加签办理人不能为空");
            for (String user : userIds) {
                if (user == null || user.isBlank()) continue;
                taskService.addCandidateUser(taskId, user.trim());
                taskService.addUserIdentityLink(taskId, user.trim(), IdentityLinkType.PARTICIPANT);
            }
            if (comment != null && !comment.isBlank()) {
                runtimeService.setVariable(task.getProcessInstanceId(), "lastAddSignComment", comment);
            }
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("taskId", taskId);
            data.put("candidateUsers", candidateUsers(taskId));
            return ok(data, "加签成功");
        } catch (Exception e) {
            return fail("加签失败：" + e.getMessage());
        }
    }

    /** 退回：把当前任务的执行流移回指定历史/前置节点（默认退回 firstUserTask） */
    public Map<String, Object> returnTask(String taskId, String targetActivityId, String comment) {
        try {
            Task task = taskService.createTaskQuery().taskId(taskId).singleResult();
            if (task == null) return fail("任务不存在：" + taskId);
            ProcessDefinition def = repositoryService.createProcessDefinitionQuery()
                    .processDefinitionId(task.getProcessDefinitionId()).singleResult();
            String target = targetActivityId;
            if (target == null || target.isBlank()) {
                BpmnModel model = repositoryService.getBpmnModel(task.getProcessDefinitionId());
                target = firstUserTaskId(model);
            }
            if (target == null || target.isBlank()) return fail("未找到可退回的目标节点");
            if (def != null && repositoryService.getBpmnModel(def.getId()).getFlowElement(target) == null) {
                return fail("目标节点不存在于流程定义中：" + target);
            }
            ChangeActivityStateBuilder builder = runtimeService.createChangeActivityStateBuilder()
                    .processInstanceId(task.getProcessInstanceId())
                    .moveActivityIdTo(task.getTaskDefinitionKey(), target);
            if (comment != null && !comment.isBlank()) builder.processVariable("returnComment", comment);
            builder.processVariable("lastAction", "return");
            builder.changeState();
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("processInstanceId", task.getProcessInstanceId());
            data.put("returnedTo", target);
            data.put("tasks", findTasks(task.getProcessInstanceId()));
            return ok(data, "退回成功");
        } catch (Exception e) {
            return fail("退回失败：" + e.getMessage());
        }
    }

    /** 历史实例与已办任务（便于审核追溯） */
    public Map<String, Object> history(int limit) {
        int size = Math.max(1, Math.min(limit <= 0 ? 20 : limit, 100));
        List<Map<String, Object>> instances = new ArrayList<>();
        for (HistoricProcessInstance h : historyService.createHistoricProcessInstanceQuery()
                .orderByProcessInstanceStartTime().desc().listPage(0, size)) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("processInstanceId", h.getId());
            m.put("key", h.getProcessDefinitionKey());
            m.put("startTime", h.getStartTime());
            m.put("endTime", h.getEndTime());
            m.put("ended", h.getEndTime() != null);
            instances.add(m);
        }
        List<Map<String, Object>> tasks = new ArrayList<>();
        for (HistoricTaskInstance h : historyService.createHistoricTaskInstanceQuery()
                .orderByTaskCreateTime().desc().listPage(0, size)) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("taskId", h.getId());
            m.put("taskName", h.getName());
            m.put("assignee", h.getAssignee());
            m.put("processInstanceId", h.getProcessInstanceId());
            tasks.add(m);
        }
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("instances", instances);
        data.put("tasks", tasks);
        return ok(data, "历史查询成功");
    }

    /** 生成实例实时流程图 SVG（高亮当前活跃节点） */
    public String diagramSvg(String processInstanceId) {
        ProcessInstance pi = runtimeService.createProcessInstanceQuery()
                .processInstanceId(processInstanceId).singleResult();
        String definitionId = pi != null ? pi.getProcessDefinitionId() : null;
        if (definitionId == null) {
            HistoricProcessInstance h = historyService.createHistoricProcessInstanceQuery()
                    .processInstanceId(processInstanceId).singleResult();
            if (h != null) definitionId = h.getProcessDefinitionId();
        }
        if (definitionId == null) throw new IllegalArgumentException("流程实例不存在：" + processInstanceId);
        BpmnModel model = repositoryService.getBpmnModel(definitionId);
        if (model == null) throw new IllegalStateException("流程定义模型缺失：" + definitionId);
        Collection<String> active = pi != null ? runtimeService.getActiveActivityIds(processInstanceId)
                : Collections.emptyList();
        return diagramService.svg(model, active);
    }

    // ========== 内部辅助 ==========

    /** 组装统一响应结构 */
    private static Map<String, Object> ok(Object data, String msg) {
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("status", true);
        r.put("msg", msg);
        r.put("data", data);
        return r;
    }

    private static Map<String, Object> fail(String msg) {
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("status", false);
        r.put("msg", msg);
        r.put("data", null);
        return r;
    }

    private BpmnModel validateXml(String xml) {
        if (xml == null || xml.isBlank()) throw new IllegalArgumentException("BPMN XML 不能为空");
        BpmnModel model = new BpmnXMLConverter().convertToBpmnModel(
                () -> new ByteArrayInputStream(xml.getBytes(StandardCharsets.UTF_8)), false, false);
        if (model == null || model.getMainProcess() == null) {
            throw new IllegalArgumentException("BPMN XML 解析失败，缺少可执行 process 定义");
        }
        return model;
    }

    /** 仅替换根 process 的 id，避免误改节点 id 或其他文本 */
    private static String normalizeProcessId(String xml, String oldId, String newId) {
        if (oldId == null || oldId.equals(newId)) return xml;
        String tag = "id=\"" + oldId + "\"";
        int idx = xml.indexOf("<process ");
        if (idx < 0) return xml;
        int end = xml.indexOf('>', idx);
        String head = xml.substring(idx, end);
        return xml.substring(0, idx) + head.replace(tag, "id=\"" + newId + "\"") + xml.substring(end);
    }

    /** 按 modelId / key / 显式 XML / 内置资源 / 已部署定义解析 BPMN 文本 */
    private String resolveBpmnXml(String key, String modelId, String bpmnXml) throws Exception {
        if (bpmnXml != null && !bpmnXml.isBlank()) return bpmnXml;
        if (modelId != null && !modelId.isBlank()) {
            Model model = repositoryService.getModel(modelId);
            if (model == null) throw new IllegalArgumentException("模型不存在：" + modelId);
            byte[] src = repositoryService.getModelEditorSource(modelId);
            if (src != null && src.length > 0) return new String(src, StandardCharsets.UTF_8);
            key = model.getKey();
        }
        if (key == null || key.isBlank()) throw new IllegalArgumentException("必须提供 key 或 modelId 或 bpmnXml");
        Model model = repositoryService.createModelQuery().modelKey(key).latestVersion().singleResult();
        if (model != null) {
            byte[] src = repositoryService.getModelEditorSource(model.getId());
            if (src != null && src.length > 0) return new String(src, StandardCharsets.UTF_8);
        }
        String resource = BUILTIN_RESOURCES.get(key);
        if (resource != null) {
            try (InputStream in = getClass().getClassLoader().getResourceAsStream(resource)) {
                if (in != null) return new String(in.readAllBytes(), StandardCharsets.UTF_8);
            }
        }
        ProcessDefinition def = repositoryService.createProcessDefinitionQuery()
                .processDefinitionKey(key).latestVersion().singleResult();
        if (def != null) {
            try (InputStream in = repositoryService.getProcessModel(def.getId())) {
                if (in != null) return new String(in.readAllBytes(), StandardCharsets.UTF_8);
            }
        }
        throw new IllegalArgumentException("未找到流程模型：" + key);
    }

    /** 规整启动/办理变量：集合转 List、候选人转逗号字符串、数值与布尔转型 */
    @SuppressWarnings("unchecked")
    private static Map<String, Object> normalizeVariables(Map<String, Object> raw) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (raw == null) return result;
        for (Map.Entry<String, Object> e : raw.entrySet()) {
            Object v = e.getValue();
            if (v == null) continue;
            if (v instanceof String && ((String) v).isBlank()) continue;
            if (COLLECTION_VARS.contains(e.getKey())) {
                result.put(e.getKey(), toStringList(v));
            } else if (CANDIDATE_VARS.contains(e.getKey())) {
                result.put(e.getKey(), String.join(",", toStringList(v)));
            } else if (v instanceof Number && e.getKey().equals("days")) {
                result.put(e.getKey(), ((Number) v).intValue());
            } else if (v instanceof String && e.getKey().equals("days")) {
                try { result.put(e.getKey(), Integer.valueOf((String) v)); }
                catch (NumberFormatException ex) { result.put(e.getKey(), v); }
            } else if (v instanceof String && ("needAttendanceAdjust".equals(e.getKey()) || "approved".equals(e.getKey()))) {
                result.put(e.getKey(), Boolean.valueOf((String) v));
            } else {
                result.put(e.getKey(), v);
            }
        }
        // 集合 / 候选人默认补齐，避免 BPMN 表达式求值为 null
        result.putIfAbsent("approved", false);
        result.putIfAbsent("needAttendanceAdjust", false);
        return result;
    }

    private static List<String> toStringList(Object v) {
        if (v instanceof Collection) {
            List<String> list = new ArrayList<>();
            for (Object o : (Collection<?>) v) if (o != null && !o.toString().isBlank()) list.add(o.toString().trim());
            return list;
        }
        String s = v.toString().trim();
        if (s.isBlank()) return Collections.emptyList();
        List<String> list = new ArrayList<>();
        for (String part : s.split("[,，;；]")) if (!part.isBlank()) list.add(part.trim());
        return list;
    }

    private Map<String, Object> instanceData(String processInstanceId) {
        ProcessInstance pi = runtimeService.createProcessInstanceQuery()
                .processInstanceId(processInstanceId).singleResult();
        boolean ended = pi == null;
        ProcessDefinition def = ended ? null : repositoryService.createProcessDefinitionQuery()
                .processDefinitionId(pi.getProcessDefinitionId()).singleResult();
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("processInstanceId", processInstanceId);
        data.put("processDefinitionId", ended ? null : pi.getProcessDefinitionId());
        data.put("businessKey", ended ? null : pi.getBusinessKey());
        data.put("key", def == null ? null : def.getKey());
        data.put("ended", ended);
        // 已结束实例从 ACT_HI_VARINST 读取历史变量，保证销假关联的原请假实例等单据信息仍可追溯
        Map<String, Object> variables = new LinkedHashMap<>();
        if (ended) {
            for (HistoricVariableInstance v : historyService.createHistoricVariableInstanceQuery()
                    .processInstanceId(processInstanceId).list()) {
                if (v.getVariableName() != null) variables.put(v.getVariableName(), v.getValue());
            }
        } else {
            variables.putAll(runtimeService.getVariables(processInstanceId));
        }
        data.put("variables", variables);
        data.put("activities", ended ? Collections.emptyList() : runtimeService.getActiveActivityIds(processInstanceId));
        data.put("tasks", findTasks(processInstanceId));
        return data;
    }

    private List<Map<String, Object>> findTasks(String processInstanceId) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (Task t : taskService.createTaskQuery().processInstanceId(processInstanceId)
                .orderByTaskCreateTime().asc().list()) {
            list.add(taskData(t));
        }
        return list;
    }

    private Map<String, Object> taskData(Task t) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("taskId", t.getId());
        m.put("taskName", t.getName());
        m.put("taskDefinitionKey", t.getTaskDefinitionKey());
        m.put("activityId", t.getTaskDefinitionKey());
        m.put("assignee", t.getAssignee());
        m.put("candidateUsers", candidateUsers(t.getId()));
        m.put("processInstanceId", t.getProcessInstanceId());
        m.put("processDefinitionId", t.getProcessDefinitionId());
        m.put("createTime", t.getCreateTime());
        return m;
    }

    /** 汇总任务的 candidate / participant 身份链接与 assignee */
    private List<String> candidateUsers(String taskId) {
        Set<String> users = new LinkedHashSet<>();
        for (IdentityLink link : taskService.getIdentityLinksForTask(taskId)) {
            if (link.getUserId() == null) continue;
            if (IdentityLinkType.CANDIDATE.equals(link.getType())
                    || IdentityLinkType.PARTICIPANT.equals(link.getType())) {
                users.add(link.getUserId());
            }
        }
        return new ArrayList<>(users);
    }

    private static String firstUserTaskId(BpmnModel model) {
        if (model == null || model.getMainProcess() == null) return null;
        for (org.flowable.bpmn.model.FlowElement e : model.getMainProcess().getFlowElements()) {
            if (e instanceof org.flowable.bpmn.model.UserTask) return e.getId();
        }
        return null;
    }
}
