package cn.trimdata.sjsj.demo.flowable.service;

import org.flowable.engine.RepositoryService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 内置 BPMN 样例的幂等初始化入口（工单 #29）。
 *
 * <p>启动行为：应用上下文就绪后，检查 {@link FlowWorkspaceService#BUILTIN_RESOURCES} 中的
 * 请假、销假、场景全覆盖三个模型；仅当 ACT_RE_MODEL 或 ACT_RE_PROCDEF 缺失时才保存/部署，
 * 已部署的流程定义绝不重复升版本，保证运行中实例不受重启影响。</p>
 *
 * <p>停止行为：无后台线程、无需清理；所有模型与定义持久化在 ACT_* 表。</p>
 *
 * <p>降级行为：若数据库尚未就绪或某份 BPMN 校验失败，只记录 WARN 并跳过该模型，
 * 不阻断主应用启动；工作台接口在首次读取模型时会按内置资源兜底。</p>
 */
@Component
public class FlowBpmnBootstrap implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(FlowBpmnBootstrap.class);

    private final RepositoryService repositoryService;
    private final FlowWorkspaceService workspaceService;

    public FlowBpmnBootstrap(RepositoryService repositoryService, FlowWorkspaceService workspaceService) {
        this.repositoryService = repositoryService;
        this.workspaceService = workspaceService;
    }

    @Override
    public void run(ApplicationArguments args) {
        for (Map.Entry<String, String> entry : FlowWorkspaceService.BUILTIN_RESOURCES.entrySet()) {
            String key = entry.getKey();
            boolean hasModel = repositoryService.createModelQuery().modelKey(key).count() > 0;
            boolean hasDefinition = repositoryService.createProcessDefinitionQuery()
                    .processDefinitionKey(key).count() > 0;
            if (hasModel && hasDefinition) continue;
            try {
                String xml;
                try (InputStream in = getClass().getClassLoader().getResourceAsStream(entry.getValue())) {
                    if (in == null) throw new IllegalStateException("内置流程资源缺失：" + entry.getValue());
                    xml = new String(in.readAllBytes(), StandardCharsets.UTF_8);
                }
                if (!hasModel) {
                    workspaceService.saveModel(null, key, null, xml);
                }
                if (!hasDefinition) {
                    Map<String, Object> r = workspaceService.deployModel(null, key, null, xml);
                    log.info("[Flowable#29] 内置流程初始化 {} -> {}", key, r.get("msg"));
                }
            } catch (Exception e) {
                log.warn("[Flowable#29] 内置流程 {} 初始化跳过（不影响启动）：{}", key, e.getMessage());
            }
        }
    }
}
