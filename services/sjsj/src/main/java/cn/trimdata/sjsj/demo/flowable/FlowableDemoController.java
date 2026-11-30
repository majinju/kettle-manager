package cn.trimdata.sjsj.demo.flowable;

import org.flowable.engine.RepositoryService;
import org.flowable.engine.RuntimeService;
import org.flowable.engine.TaskService;
import org.flowable.engine.repository.Deployment;
import org.flowable.engine.repository.ProcessDefinition;
import org.flowable.engine.runtime.ProcessInstance;
import org.flowable.task.api.Task;
import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Flowable 8.0 同栈演示：流程模型部署 → 启动实例 → 查询/完成任务。
 * 仅 cloud profile 生效，接口与前端「云能力Demo」Flowable 标签对应。
 */
@RestController
@RequestMapping("/demo/flowable")
@Profile("cloud")
public class FlowableDemoController {

    private static final String BPMN_RESOURCE = "flowable/demo-process.bpmn20.xml";
    private static final String PROCESS_KEY = "sjsjDemoProcess";

    private final RepositoryService repositoryService;
    private final RuntimeService runtimeService;
    private final TaskService taskService;

    public FlowableDemoController(RepositoryService repositoryService,
                                  RuntimeService runtimeService,
                                  TaskService taskService) {
        this.repositoryService = repositoryService;
        this.runtimeService = runtimeService;
        this.taskService = taskService;
    }

    @GetMapping("/deploy")
    public Map<String, Object> deploy() {
        Deployment deployment = repositoryService.createDeployment()
                .name("sjsj-demo-" + System.currentTimeMillis())
                .addClasspathResource(BPMN_RESOURCE)
                .deploy();
        ProcessDefinition definition = repositoryService.createProcessDefinitionQuery()
                .deploymentId(deployment.getId())
                .singleResult();
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "流程模型部署成功");
        result.put("deploymentId", deployment.getId());
        result.put("processDefinitionId", definition == null ? null : definition.getId());
        result.put("processDefinitionKey", definition == null ? PROCESS_KEY : definition.getKey());
        result.put("version", definition == null ? null : definition.getVersion());
        return result;
    }

    @GetMapping("/start")
    public Map<String, Object> start() {
        ProcessInstance instance = runtimeService.startProcessInstanceByKey(PROCESS_KEY);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "流程实例启动成功");
        result.put("processInstanceId", instance.getId());
        result.put("processDefinitionId", instance.getProcessDefinitionId());
        result.put("active", !instance.isEnded());
        return result;
    }

    @GetMapping("/tasks")
    public Map<String, Object> tasks() {
        List<Task> tasks = taskService.createTaskQuery()
                .processDefinitionKey(PROCESS_KEY)
                .orderByTaskCreateTime().desc()
                .list();
        List<Map<String, Object>> items = new java.util.ArrayList<>();
        for (Task task : tasks) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("taskId", task.getId());
            item.put("name", task.getName());
            item.put("assignee", task.getAssignee());
            item.put("processInstanceId", task.getProcessInstanceId());
            items.add(item);
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "任务查询成功");
        result.put("count", items.size());
        result.put("tasks", items);
        return result;
    }

    @GetMapping("/complete")
    public Map<String, Object> complete() {
        Task task = taskService.createTaskQuery()
                .processDefinitionKey(PROCESS_KEY)
                .orderByTaskCreateTime().desc()
                .list()
                .stream()
                .findFirst()
                .orElse(null);
        Map<String, Object> result = new LinkedHashMap<>();
        if (task == null) {
            result.put("result", "没有待完成任务，请先启动流程实例");
            return result;
        }
        taskService.complete(task.getId());
        result.put("result", "任务已完成，流程实例结束");
        result.put("taskId", task.getId());
        result.put("processInstanceId", task.getProcessInstanceId());
        return result;
    }

    @GetMapping("/status")
    public Map<String, Object> status() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("definitions", repositoryService.createProcessDefinitionQuery()
                .processDefinitionKey(PROCESS_KEY).count());
        result.put("runningInstances", runtimeService.createProcessInstanceQuery()
                .processDefinitionKey(PROCESS_KEY).count());
        result.put("tasks", taskService.createTaskQuery()
                .processDefinitionKey(PROCESS_KEY).count());
        return result;
    }
}
