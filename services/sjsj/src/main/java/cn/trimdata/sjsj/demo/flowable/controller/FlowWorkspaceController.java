package cn.trimdata.sjsj.demo.flowable.controller;

import cn.trimdata.sjsj.demo.flowable.service.FlowWorkspaceService;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Flowable 完整样例工作台接口（工单 #29）。
 *
 * <p>所有 JSON 接口统一返回 {@code {status, msg, data}}，与平台现有前端请求约定一致；
 * 流程图接口返回 image/svg+xml。接口不限 profile，供「云能力Demo测试 → Flowable」页面调用。</p>
 */
@RestController
@RequestMapping("/demo/flowable/workspace")
public class FlowWorkspaceController {

    private final FlowWorkspaceService service;

    public FlowWorkspaceController(FlowWorkspaceService service) {
        this.service = service;
    }

    /** 查询内置/在线保存的模型与最新部署定义 */
    @GetMapping("/models")
    public Map<String, Object> models() {
        return guard(() -> service.models());
    }

    /** 查询业务类型注册表（驱动前端动态表单） */
    @GetMapping("/biz-types")
    public Map<String, Object> bizTypes() {
        return guard(() -> service.bizTypes());
    }

    /** 读取指定 key 的 BPMN XML，供可视化设计器加载 */
    @GetMapping("/model/xml")
    public Map<String, Object> modelXml(@RequestParam String key) {
        return guard(() -> service.modelXml(key));
    }

    /** 保存在线设计的 BPMN 模型到 ACT_RE_MODEL */
    @PostMapping("/model/save")
    public Map<String, Object> saveModel(@RequestBody Map<String, Object> body) {
        return guard(() -> service.saveModel(str(body.get("modelId")), str(body.get("key")),
                str(body.get("name")), str(body.get("bpmnXml"))));
    }

    /** 部署 BPMN（模型 / 内置资源 / 请求体 XML），生成新版本流程定义 */
    @PostMapping("/model/deploy")
    public Map<String, Object> deployModel(@RequestBody Map<String, Object> body) {
        return guard(() -> service.deployModel(str(body.get("modelId")), str(body.get("key")),
                str(body.get("name")), str(body.get("bpmnXml"))));
    }

    /** 按业务 key 发起流程实例 */
    @PostMapping("/instances/start")
    public Map<String, Object> start(@RequestBody Map<String, Object> body) {
        return guard(() -> service.startProcess(str(body.get("processKey")), str(body.get("businessKey")),
                map(body.get("variables"))));
    }

    /** 查询运行中或已结束实例 */
    @GetMapping("/instances")
    public Map<String, Object> instances(@RequestParam(required = false) String key,
                                         @RequestParam(defaultValue = "false") boolean finished,
                                         @RequestParam(defaultValue = "30") int limit) {
        return guard(() -> service.instances(key, finished, limit));
    }

    /** 查询实例详情（变量、活跃节点、待办） */
    @GetMapping("/instances/{id}")
    public Map<String, Object> instance(@PathVariable("id") String id) {
        return guard(() -> service.instanceDetail(id));
    }

    /** 生成实例实时流程图 SVG（当前节点高亮） */
    @GetMapping(value = "/instances/{id}/diagram", produces = "image/svg+xml;charset=UTF-8")
    public ResponseEntity<String> diagram(@PathVariable("id") String id) {
        try {
            return ResponseEntity.ok().contentType(MediaType.parseMediaType("image/svg+xml;charset=UTF-8"))
                    .body(service.diagramSvg(id));
        } catch (Exception e) {
            return ResponseEntity.badRequest()
                    .contentType(MediaType.parseMediaType("image/svg+xml;charset=UTF-8"))
                    .body("<svg xmlns=\"http://www.w3.org/2000/svg\"><text x=\"10\" y=\"20\">"
                            + escape(e.getMessage()) + "</text></svg>");
        }
    }

    /** 查询待办/候选任务 */
    @GetMapping("/tasks")
    public Map<String, Object> tasks(@RequestParam(required = false) String assignee,
                                     @RequestParam(required = false) String candidate,
                                     @RequestParam(required = false) String processInstanceId,
                                     @RequestParam(defaultValue = "50") int limit) {
        return guard(() -> service.tasks(assignee, candidate, processInstanceId, limit));
    }

    /** 办理任务（approve/reject、或签签收、附加变量） */
    @PostMapping("/tasks/complete")
    public Map<String, Object> complete(@RequestBody Map<String, Object> body) {
        return guard(() -> service.completeTask(str(body.get("taskId")), str(body.get("action")),
                str(body.get("assignee")), str(body.get("comment")), map(body.get("variables"))));
    }

    /** 显式签收或签任务 */
    @PostMapping("/tasks/claim")
    public Map<String, Object> claim(@RequestBody Map<String, Object> body) {
        return guard(() -> service.claimTask(str(body.get("taskId")), str(body.get("assignee"))));
    }

    /** 动态加签（追加候选办理人） */
    @PostMapping("/tasks/add-sign")
    public Map<String, Object> addSign(@RequestBody Map<String, Object> body) {
        return guard(() -> service.addSign(str(body.get("taskId")), list(body.get("userIds")),
                str(body.get("comment"))));
    }

    /** 退回指定节点（缺省退回首个用户任务） */
    @PostMapping("/tasks/return")
    public Map<String, Object> returnTask(@RequestBody Map<String, Object> body) {
        return guard(() -> service.returnTask(str(body.get("taskId")), str(body.get("targetActivityId")),
                str(body.get("comment"))));
    }

    /** 历史实例与已办任务 */
    @GetMapping("/history")
    public Map<String, Object> history(@RequestParam(defaultValue = "20") int limit) {
        return guard(() -> service.history(limit));
    }

    private static Map<String, Object> guard(java.util.function.Supplier<Map<String, Object>> action) {
        try {
            return action.get();
        } catch (Exception e) {
            Map<String, Object> r = new LinkedHashMap<>();
            r.put("status", false);
            r.put("msg", e.getMessage());
            r.put("data", null);
            return r;
        }
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> map(Object o) {
        return o instanceof Map ? (Map<String, Object>) o : null;
    }

    @SuppressWarnings("unchecked")
    private static List<String> list(Object o) {
        return o instanceof List ? (List<String>) o : null;
    }

    private static String str(Object o) {
        return o == null ? null : String.valueOf(o);
    }

    private static String escape(String s) {
        return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
    }
}
