package cn.trimdata.sjsj.demo.flowable.domain;

import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 业务类型注册表（工单 #29：方便添加其他业务流程的扩展点）。
 *
 * <p>内置请假、销假、场景全覆盖三类样例。新增业务只需调用 {@link #register(FlowBizDescriptor)}
 * 并部署对应 BPMN（或在线通过模型设计器部署），前端业务下拉与动态表单自动出现新业务。</p>
 */
@Component
public class FlowBizRegistry {

    private final Map<String, FlowBizDescriptor> descriptors = new LinkedHashMap<>();

    public FlowBizRegistry() {
        register(new FlowBizDescriptor("leaveProcess", "员工请假", "或签 → 并行(人事并签+复核会签) → 超3天总经理审批，支持加签与退回", "Calendar")
                .field("applicant", "请假人", "text", true, "sys")
                .field("days", "请假天数", "number", true, "2")
                .field("reason", "请假事由", "textarea", true, "")
                .field("deptApprovers", "部门主管(或签)", "users", true, "zhangsan,lisi")
                .field("hrUsers", "人事备案(并签)", "userList", true, "hr1,hr2")
                .field("generalManager", "复核/总经理", "text", true, "gm"));

        register(new FlowBizDescriptor("cancelLeaveProcess", "员工销假", "关联原请假实例 → 销假主管或签 → 人事并签 → 按需总经理确认", "CircleCheck")
                .field("applicant", "销假人", "text", true, "sys")
                .field("leaveProcessInstanceId", "关联请假流程实例", "text", true, "")
                .field("days", "销假天数", "number", true, "1")
                .field("reason", "销假说明", "textarea", true, "")
                .field("deptApprovers", "销假主管(或签)", "users", true, "lisi")
                .field("hrUsers", "人事核验(并签)", "userList", true, "hr2")
                .field("needAttendanceAdjust", "需调整考勤", "boolean", false, "false"));

        register(new FlowBizDescriptor("scenarioProcess", "场景全覆盖演示", "一个流程串联或签、并签、动态加签与条件退回回路，便于对照学习", "Share")
                .field("applicant", "申请人", "text", true, "sys")
                .field("orUsers", "或签候选人", "users", true, "u1,u2")
                .field("andUsers", "并签办理人", "userList", true, "a1,a2")
                .field("addSignOwner", "加签主办理人", "text", true, "owner"));
    }

    /** 注册或覆盖一个业务描述；返回原描述（若为新注册则为 null） */
    public FlowBizDescriptor register(FlowBizDescriptor descriptor) {
        if (descriptor == null || descriptor.getKey() == null || descriptor.getKey().isBlank()) {
            throw new IllegalArgumentException("业务描述 key 不能为空");
        }
        return descriptors.put(descriptor.getKey(), descriptor);
    }

    /** 按业务 key 查找 */
    public FlowBizDescriptor find(String key) {
        return descriptors.get(key);
    }

    /** 全部业务描述（按注册顺序） */
    public List<Map<String, Object>> all() {
        List<Map<String, Object>> list = new ArrayList<>();
        for (FlowBizDescriptor d : descriptors.values()) list.add(d.toMap());
        return Collections.unmodifiableList(list);
    }
}
