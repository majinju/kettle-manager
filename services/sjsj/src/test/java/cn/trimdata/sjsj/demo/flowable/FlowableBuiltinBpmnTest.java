package cn.trimdata.sjsj.demo.flowable;

import org.flowable.bpmn.converter.BpmnXMLConverter;
import org.flowable.bpmn.model.BpmnModel;
import org.flowable.bpmn.model.FlowElement;
import org.flowable.bpmn.model.MultiInstanceLoopCharacteristics;
import org.flowable.bpmn.model.UserTask;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #29：内置 BPMN 语法与 DI 布局的单元测试（不依赖数据库/部署环境）。
 *
 * <p>确保请假、销假、场景全覆盖三个样例的 process key、用户任务、多实例并签配置
 * 与 BPMN DI 坐标齐全，避免部署后流程图空白或条件表达式无法解析。</p>
 */
class FlowableBuiltinBpmnTest {

    @ParameterizedTest
    @CsvSource({
            "leaveProcess, flowable/leave-process.bpmn20.xml, 5, 1",
            "cancelLeaveProcess, flowable/cancel-leave-process.bpmn20.xml, 4, 1",
            "scenarioProcess, flowable/scenario-process.bpmn20.xml, 4, 1"
    })
    void builtinBpmnParsesWithDiagram(String key, String resource, int minUserTasks, int minMultiInstance) throws Exception {
        String xml;
        try (InputStream in = getClass().getClassLoader().getResourceAsStream(resource)) {
            assertNotNull(in, "内置 BPMN 资源缺失：" + resource);
            xml = new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
        BpmnModel model = new BpmnXMLConverter().convertToBpmnModel(
                () -> new java.io.ByteArrayInputStream(xml.getBytes(StandardCharsets.UTF_8)), false, false);
        assertNotNull(model, "BPMN 解析失败：" + resource);
        assertNotNull(model.getMainProcess(), "缺少 process 定义：" + resource);
        assertEquals(key, model.getMainProcess().getId(), "process id 与注册 key 不一致：" + resource);

        int userTasks = 0, multiInstance = 0;
        for (FlowElement e : model.getMainProcess().getFlowElements()) {
            if (e instanceof org.flowable.bpmn.model.SequenceFlow) {
                assertFalse(model.getFlowLocationGraphicInfo(e.getId()).isEmpty(), "连线缺少 DI waypoint：" + e.getId());
            } else {
                assertNotNull(model.getGraphicInfo(e.getId()), "节点缺少 DI 坐标：" + e.getId());
            }
            if (e instanceof UserTask) {
                userTasks++;
                if (((UserTask) e).getLoopCharacteristics() instanceof MultiInstanceLoopCharacteristics) {
                    multiInstance++;
                    MultiInstanceLoopCharacteristics mi =
                            (MultiInstanceLoopCharacteristics) ((UserTask) e).getLoopCharacteristics();
                    assertFalse(mi.isSequential(), "并签必须为并行多实例：" + e.getId());
                    assertNotNull(mi.getInputDataItem(), "多实例缺少集合表达式：" + e.getId());
                    assertTrue(mi.getCompletionCondition().contains("nrOfCompletedInstances"),
                            "多实例缺少完成条件：" + e.getId());
                }
            }
        }
        assertTrue(userTasks >= minUserTasks, "用户任务数量不足：" + userTasks);
        assertEquals(minMultiInstance, multiInstance, "并签节点数量不符：" + resource);
        assertFalse(model.getLocationMap().isEmpty(), "缺少 DI 节点坐标：" + resource);
        assertFalse(model.getFlowLocationMap().isEmpty(), "缺少 DI 连线坐标：" + resource);
    }
}
