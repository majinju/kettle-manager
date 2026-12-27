package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.net.URI;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #29 回归用例：Flowable 完整业务样例（请假/销假 + 或签/并签/加签/退回 + 可视化模型部署）。
 *
 * <p>部署后真实环境测试（§2.5）：对外部可访问地址执行完整 HTTP 流程，
 * 依次覆盖内置业务注册、模型保存与部署、请假闭环、销假闭环、场景能力、流程图与可扩展自定义流程。</p>
 *
 * <p>运行参数沿用 BaseSmokeTest：
 * {@code -Dsjsj.test.base-url=https://trimdata.cn:2001/sjds-ht -Dsjsj.test.user=sys -Dsjsj.test.password=sys_123}</p>
 */
@DisplayName("工单#29 Flowable完整样例")
class Issue29FlowableRegressionTest extends BaseSmokeTest {

    private static final String ROOT = "/demo/flowable/workspace";

    // ========== HTTP 辅助 ==========

    /** GET JSON 接口，断言 HTTP 200 与业务 status=true */
    private static JsonNode getJson(String path) throws Exception {
        HttpRequest req = HttpRequest.newBuilder(URI.create(BASE_URL + ROOT + path))
                .timeout(Duration.ofSeconds(30))
                .header("token", token)
                .GET().build();
        HttpResponse<String> resp = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertEquals(200, resp.statusCode(), "GET " + path + " HTTP=" + resp.statusCode() + " body=" + resp.body());
        JsonNode j = MAPPER.readTree(resp.body());
        ok(j, "GET " + path);
        return j;
    }

    /** POST JSON 接口，断言 HTTP 200 与业务 status=true */
    private static JsonNode postJson(String path, Map<String, Object> body) throws Exception {
        HttpRequest req = HttpRequest.newBuilder(URI.create(BASE_URL + ROOT + path))
                .timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json")
                .header("token", token)
                .POST(HttpRequest.BodyPublishers.ofString(MAPPER.writeValueAsString(body)))
                .build();
        HttpResponse<String> resp = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertEquals(200, resp.statusCode(), "POST " + path + " HTTP=" + resp.statusCode() + " body=" + resp.body());
        JsonNode j = MAPPER.readTree(resp.body());
        ok(j, "POST " + path);
        return j;
    }

    private static Map<String, Object> map(Object... kv) {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i < kv.length; i += 2) m.put(String.valueOf(kv[i]), kv[i + 1]);
        return m;
    }

    /** 按任务名在当前实例中查找一条待办，并返回其 taskId */
    private static String taskIdByName(JsonNode tasks, String name) {
        assertTrue(tasks.isArray(), "tasks 应为数组：" + tasks);
        for (JsonNode t : tasks) {
            if (name.equals(t.path("taskName").asText())) return t.path("taskId").asText();
        }
        fail("未找到任务节点 [" + name + "]，当前任务：" + tasks);
        return null;
    }

    /** 启动实例并断言成功，返回 processInstanceId */
    private static String start(String processKey, Map<String, Object> variables) throws Exception {
        JsonNode r = postJson("/instances/start", map("processKey", processKey, "variables", variables));
        String id = r.path("data").path("processInstanceId").asText();
        assertFalse(id.isBlank(), "启动未返回 processInstanceId：" + r);
        return id;
    }

    /** 查询指定实例的当前待办 */
    private static JsonNode tasksOf(String processInstanceId) throws Exception {
        return getJson("/tasks?processInstanceId=" + processInstanceId).path("data");
    }

    /** 申请人提交单据（填写请假单 / 填写销假单），流转到审批节点 */
    private static void submitForm(String processInstanceId, String taskName) throws Exception {
        String tid = taskIdByName(tasksOf(processInstanceId), taskName);
        postJson("/tasks/complete", map("taskId", tid, "action", "approve", "comment", "提交申请"));
    }

    // ========== 用例 ==========

    @Test
    @DisplayName("I29-01 内置业务模型齐全：请假/销假/场景全覆盖")
    void I29_01_builtinModelsRegistered() throws Exception {
        requireLogin();
        JsonNode data = getJson("/models").path("data");
        assertTrue(data.isArray() && data.size() >= 3, "内置模型应不少于3个：" + data);
        List<String> keys = new ArrayList<>();
        for (JsonNode n : data) keys.add(n.path("key").asText());
        assertTrue(keys.contains("leaveProcess"), "缺少请假流程 leaveProcess：" + keys);
        assertTrue(keys.contains("cancelLeaveProcess"), "缺少销假流程 cancelLeaveProcess：" + keys);
        assertTrue(keys.contains("scenarioProcess"), "缺少场景演示流程 scenarioProcess：" + keys);
    }

    @Test
    @DisplayName("I29-02 业务类型注册表可驱动前端动态表单")
    void I29_02_bizTypesExposeFormSchema() throws Exception {
        requireLogin();
        JsonNode data = getJson("/biz-types").path("data");
        assertTrue(data.isArray() && data.size() >= 3, "业务类型应不少于3个：" + data);
        boolean hasLeave = false, hasCancel = false;
        for (JsonNode n : data) {
            if ("leaveProcess".equals(n.path("processKey").asText())
                    && n.path("fields").isArray() && n.path("fields").size() >= 3) hasLeave = true;
            if ("cancelLeaveProcess".equals(n.path("processKey").asText())
                    && n.path("fields").isArray() && n.path("fields").size() >= 2) hasCancel = true;
        }
        assertTrue(hasLeave && hasCancel, "请假/销假业务元数据或表单字段不足：" + data);
    }

    @Test
    @DisplayName("I29-03 模型保存 + BPMN XML 在线部署可随时调整流程")
    void I29_03_modelSaveAndDeploy() throws Exception {
        requireLogin();
        String key = "issue29InlineDeploy";
        JsonNode xml = getJson("/model/xml?key=leaveProcess").path("data");
        String bpmn = xml.path("bpmnXml").asText();
        assertTrue(bpmn.contains("<definitions") && bpmn.contains("userTask"), "模型XML不可用：" + xml);
        JsonNode saved = postJson("/model/save", map("key", key, "name", "在线调整演示流程", "bpmnXml", bpmn))
                .path("data");
        assertFalse(saved.path("modelId").asText().isBlank(), "保存模型未返回 modelId");
        JsonNode deployed = postJson("/model/deploy", map("modelId", saved.path("modelId").asText())).path("data");
        assertEquals(key, deployed.path("key").asText(), "部署key不一致：" + deployed);
        assertTrue(deployed.path("version").asInt(0) >= 1, "部署版本号无效：" + deployed);
    }

    @Test
    @DisplayName("I29-04 请假流程：发起 → 或签（任一候选人可办理）")
    void I29_04_leaveOrSign() throws Exception {
        requireLogin();
        String pid = start("leaveProcess", map(
                "applicant", "sys", "days", 2, "reason", "工单29请假或签验证",
                "deptApprovers", "zhangsan,lisi", "hrUsers", Arrays.asList("hr1", "hr2"),
                "generalManager", "gm"));
        submitForm(pid, "填写请假单");
        String tid = taskIdByName(tasksOf(pid), "部门主管或签");
        JsonNode r = postJson("/tasks/complete", map("taskId", tid, "action", "approve",
                "assignee", "lisi", "comment", "或签由 lisi 一人通过"));
        assertTrue(r.path("data").path("ended").asBoolean(false) == false, "请假流程不应在或签后立即结束");
    }

    @Test
    @DisplayName("I29-05 请假流程：并行分支并签（全部办理人才继续）")
    void I29_05_leaveParallelAllSign() throws Exception {
        requireLogin();
        String pid = start("leaveProcess", map(
                "applicant", "sys", "days", 1, "reason", "工单29并签验证",
                "deptApprovers", "zhangsan,lisi", "hrUsers", Arrays.asList("hr1", "hr2"),
                "generalManager", "gm"));
        submitForm(pid, "填写请假单");
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(pid), "部门主管或签"),
                "action", "approve", "assignee", "zhangsan"));
        JsonNode tasks = tasksOf(pid);
        String hr1 = taskIdByName(tasks, "人事备案并签");
        // 多实例并签会产生 2 条任务，完成第 1 条后流程仍不应结束
        long hrCount = 0;
        for (JsonNode t : tasks) if ("人事备案并签".equals(t.path("taskName").asText())) hrCount++;
        assertEquals(2, hrCount, "并签应生成2条任务：" + tasks);
        postJson("/tasks/complete", map("taskId", hr1, "action", "approve"));
        assertFalse(getJson("/instances/" + pid).path("data").path("ended").asBoolean(true),
                "并签仅完成1人时流程不应结束");
        // 完成第 2 条并签 + 并行分支另一路
        JsonNode rest = tasksOf(pid);
        String hr2 = taskIdByName(rest, "人事备案并签");
        postJson("/tasks/complete", map("taskId", hr2, "action", "approve"));
        String gmReview = taskIdByName(tasksOf(pid), "复核会签");
        JsonNode done = postJson("/tasks/complete", map("taskId", gmReview, "action", "approve"));
        assertTrue(done.path("data").path("ended").asBoolean(false), "1天请假完成全部审批后应结束：" + done);
    }

    @Test
    @DisplayName("I29-06 加签：审批任务动态追加办理人")
    void I29_06_addSign() throws Exception {
        requireLogin();
        String pid = start("leaveProcess", map(
                "applicant", "sys", "days", 1, "reason", "工单29加签验证",
                "deptApprovers", "zhangsan", "hrUsers", Arrays.asList("hr1"),
                "generalManager", "gm"));
        submitForm(pid, "填写请假单");
        String tid = taskIdByName(tasksOf(pid), "部门主管或签");
        JsonNode r = postJson("/tasks/add-sign", map("taskId", tid,
                "userIds", Arrays.asList("viceManager", "auditor"), "comment", "加签会审"));
        JsonNode users = r.path("data").path("candidateUsers");
        assertTrue(users.isArray() && users.size() >= 3, "加签后候选人应包含新增人员：" + r);
        JsonNode after = postJson("/tasks/complete", map("taskId", tid, "action", "approve", "assignee", "auditor"));
        ok(after, "加签后由新增办理人完成");
    }

    @Test
    @DisplayName("I29-07 退回：审批节点退回申请人重新提交")
    void I29_07_returnToApplicant() throws Exception {
        requireLogin();
        String pid = start("leaveProcess", map(
                "applicant", "sys", "days", 1, "reason", "工单29退回验证",
                "deptApprovers", "zhangsan", "hrUsers", Arrays.asList("hr1"),
                "generalManager", "gm"));
        submitForm(pid, "填写请假单");
        String tid = taskIdByName(tasksOf(pid), "部门主管或签");
        JsonNode r = postJson("/tasks/return", map("taskId", tid,
                "targetActivityId", "submitLeave", "comment", "事由不清请补充"));
        assertEquals("submitLeave", r.path("data").path("returnedTo").asText(), "退回目标节点不符：" + r);
        JsonNode tasks = tasksOf(pid);
        assertEquals("sys", tasks.get(0).path("assignee").asText(), "退回后应回到申请人：" + tasks);
    }

    @Test
    @DisplayName("I29-08 销假流程：关联请假实例并完整跑通")
    void I29_08_cancelLeaveEndToEnd() throws Exception {
        requireLogin();
        String leavePid = start("leaveProcess", map(
                "applicant", "sys", "days", 1, "reason", "销假关联请假",
                "deptApprovers", "zhangsan", "hrUsers", Arrays.asList("hr1"),
                "generalManager", "gm"));
        submitForm(leavePid, "填写请假单");
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(leavePid), "部门主管或签"),
                "action", "approve", "assignee", "zhangsan"));
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(leavePid), "人事备案并签"),
                "action", "approve"));
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(leavePid), "复核会签"),
                "action", "approve"));
        String cancelPid = start("cancelLeaveProcess", map(
                "applicant", "sys", "leaveProcessInstanceId", leavePid, "days", 1,
                "reason", "提前返岗销假", "deptApprovers", "lisi",
                "hrUsers", Arrays.asList("hr2"), "needAttendanceAdjust", false));
        submitForm(cancelPid, "填写销假单");
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(cancelPid), "销假主管或签"),
                "action", "approve", "assignee", "lisi"));
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(cancelPid), "销假人事核验并签"),
                "action", "approve"));
        JsonNode detail = getJson("/instances/" + cancelPid).path("data");
        assertTrue(detail.path("ended").asBoolean(false), "销假流程应已结束：" + detail);
        assertEquals(leavePid, detail.path("variables").path("leaveProcessInstanceId").asText(),
                "销假单未关联原请假实例");
    }

    @Test
    @DisplayName("I29-09 场景流程：或签/并签/加签/退回全覆盖可操作")
    void I29_09_scenarioShowcase() throws Exception {
        requireLogin();
        String pid = start("scenarioProcess", map(
                "applicant", "sys", "orUsers", "u1,u2",
                "andUsers", Arrays.asList("a1", "a2"), "addSignOwner", "owner"));
        JsonNode first = tasksOf(pid);
        String orTask = taskIdByName(first, "场景或签");
        postJson("/tasks/add-sign", map("taskId", orTask, "userIds", Arrays.asList("u3")));
        postJson("/tasks/complete", map("taskId", orTask, "action", "approve", "assignee", "u2"));
        JsonNode parallel = tasksOf(pid);
        assertEquals(3, parallel.size(), "并行后应有2条并签+1条加签任务：" + parallel);
        postJson("/tasks/complete", map("taskId", taskIdByName(parallel, "场景并签"), "action", "approve"));
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(pid), "场景并签"), "action", "approve"));
        // 驳回使条件网关走退回分支，产生「场景退回修订」任务
        postJson("/tasks/complete", map("taskId", taskIdByName(tasksOf(pid), "场景加签"), "action", "reject"));
        String finalTask = taskIdByName(tasksOf(pid), "场景退回修订");
        postJson("/tasks/return", map("taskId", finalTask, "targetActivityId", "scenarioOrSign",
                "comment", "退回重审"));
        assertTrue(tasksOf(pid).size() > 0, "退回后应回到或签节点");
    }

    @Test
    @DisplayName("I29-10 流程图 SVG 可实时渲染当前节点")
    void I29_10_diagramSvg() throws Exception {
        requireLogin();
        String pid = start("leaveProcess", map(
                "applicant", "sys", "days", 1, "reason", "流程图验证",
                "deptApprovers", "zhangsan", "hrUsers", Arrays.asList("hr1"),
                "generalManager", "gm"));
        HttpRequest req = HttpRequest.newBuilder(URI.create(BASE_URL + ROOT + "/instances/" + pid + "/diagram"))
                .timeout(Duration.ofSeconds(30)).header("token", token).GET().build();
        HttpResponse<String> resp = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertEquals(200, resp.statusCode(), "SVG HTTP=" + resp.statusCode() + " body=" + resp.body());
        String svg = resp.body();
        assertTrue(svg.contains("<svg") && svg.length() > 200, "流程图SVG为空或无DI布局：" + svg);
    }

    @Test
    @DisplayName("I29-11 历史实例与已办任务可追溯")
    void I29_11_historyQuery() throws Exception {
        requireLogin();
        JsonNode data = getJson("/history?limit=20").path("data");
        assertTrue(data.has("instances") && data.path("instances").isArray(), "历史实例结构缺失：" + data);
        assertTrue(data.has("tasks") && data.path("tasks").isArray(), "已办任务结构缺失：" + data);
    }

    @Test
    @DisplayName("I29-12 可扩展：任意自定义 BPMN 部署后可直接发起")
    void I29_12_customBusinessExtension() throws Exception {
        requireLogin();
        String customKey = "issue29Custom" + System.currentTimeMillis();
        String xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
                + "<definitions xmlns=\"http://www.omg.org/spec/BPMN/20100524/MODEL\" "
                + "xmlns:flowable=\"http://flowable.org/bpmn\" targetNamespace=\"http://trimdata.cn/flowable/demo\">"
                + "<process id=\"" + customKey + "\" name=\"自定义扩展流程\" isExecutable=\"true\">"
                + "<startEvent id=\"s1\"/>"
                + "<sequenceFlow id=\"f1\" sourceRef=\"s1\" targetRef=\"t1\"/>"
                + "<userTask id=\"t1\" name=\"自定义审批\" flowable:assignee=\"${handler}\"/>"
                + "<sequenceFlow id=\"f2\" sourceRef=\"t1\" targetRef=\"e1\"/>"
                + "<endEvent id=\"e1\"/>"
                + "</process></definitions>";
        JsonNode dep = postJson("/model/deploy", map("key", customKey, "name", "自定义扩展流程", "bpmnXml", xml))
                .path("data");
        assertEquals(customKey, dep.path("key").asText(), "自定义流程部署失败：" + dep);
        String pid = start(customKey, map("handler", "sys"));
        assertEquals("自定义审批", tasksOf(pid).get(0).path("taskName").asText());
        postJson("/tasks/complete", map("taskId", tasksOf(pid).get(0).path("taskId").asText(), "action", "approve"));
        assertTrue(getJson("/instances/" + pid).path("data").path("ended").asBoolean(false), "自定义流程未结束");
    }
}
