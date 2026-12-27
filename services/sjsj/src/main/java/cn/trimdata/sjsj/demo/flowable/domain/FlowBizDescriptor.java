package cn.trimdata.sjsj.demo.flowable.domain;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 可审批业务的类型描述（工单 #29）。
 *
 * <p>作为业务与流程引擎之间的契约：前端据此渲染动态发起表单，
 * 服务层据此把表单值转换成流程启动变量；新增业务时不改前端代码。</p>
 */
public class FlowBizDescriptor {

    /** 业务唯一标识，等于 BPMN process id（如 leaveProcess） */
    private String key;
    /** 业务中文名称 */
    private String name;
    /** 对应流程定义 key；为空时取 key */
    private String processKey;
    /** 业务说明与典型审批场景 */
    private String description;
    /** 业务图标名（Element Plus 图标） */
    private String icon;
    /** 发起表单字段清单 */
    private List<Field> fields = new ArrayList<>();

    public FlowBizDescriptor() {
    }

    public FlowBizDescriptor(String key, String name, String description, String icon) {
        this.key = key;
        this.name = name;
        this.processKey = key;
        this.description = description;
        this.icon = icon;
    }

    /** 追加一个表单字段并返回自身，便于链式注册 */
    public FlowBizDescriptor field(String name, String label, String type, boolean required, String defaultValue) {
        fields.add(new Field(name, label, type, required, defaultValue));
        return this;
    }

    /** 转成前端可直接消费的 Map */
    public Map<String, Object> toMap() {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("key", key);
        m.put("name", name);
        m.put("processKey", processKey == null ? key : processKey);
        m.put("description", description);
        m.put("icon", icon);
        List<Map<String, Object>> fs = new ArrayList<>();
        for (Field f : fields) fs.add(f.toMap());
        m.put("fields", fs);
        return m;
    }

    public String getKey() { return key; }
    public void setKey(String key) { this.key = key; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getProcessKey() { return processKey; }
    public void setProcessKey(String processKey) { this.processKey = processKey; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public String getIcon() { return icon; }
    public void setIcon(String icon) { this.icon = icon; }
    public List<Field> getFields() { return fields; }
    public void setFields(List<Field> fields) { this.fields = fields; }

    /** 表单字段元数据：type 支持 text/number/textarea/boolean/users/userList */
    public static class Field {
        private String name;
        private String label;
        private String type;
        private boolean required;
        private String defaultValue;

        public Field() {
        }

        public Field(String name, String label, String type, boolean required, String defaultValue) {
            this.name = name;
            this.label = label;
            this.type = type;
            this.required = required;
            this.defaultValue = defaultValue;
        }

        public Map<String, Object> toMap() {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", name);
            m.put("label", label);
            m.put("type", type);
            m.put("required", required);
            m.put("defaultValue", defaultValue);
            return m;
        }

        public String getName() { return name; }
        public void setName(String name) { this.name = name; }
        public String getLabel() { return label; }
        public void setLabel(String label) { this.label = label; }
        public String getType() { return type; }
        public void setType(String type) { this.type = type; }
        public boolean isRequired() { return required; }
        public void setRequired(boolean required) { this.required = required; }
        public String getDefaultValue() { return defaultValue; }
        public void setDefaultValue(String defaultValue) { this.defaultValue = defaultValue; }
    }
}
