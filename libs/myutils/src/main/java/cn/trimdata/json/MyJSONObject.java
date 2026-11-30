package cn.trimdata.json;

import cn.trimdata.constants.UtilConstInstance;
import cn.trimdata.myutils.StringUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.JSONPath;
import com.alibaba.fastjson2.JSONReader;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.util.TypeUtils;
import lombok.extern.slf4j.Slf4j;

import java.lang.reflect.Method;
import java.lang.reflect.Type;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 自定义的JSON对象：在官方 fastjson2 之上补充 JSONPath 写法的取值/赋值能力。
 * <p>
 * 历史背景：此前为支持 {@code json.getString("$.sys.key")}，fork 了 fastjson 1.x 并直接改
 * {@code JSONObject} 源码，每次升级官方版本都要手工解冲突。现改为原生 fastjson2，
 * 路径能力收敛到本类与 {@link JsonUtil}，库保持官方原版。
 * </p>
 * <p>
 * 行为说明：
 * <ul>
 *   <li>以 {@code $} 开头的 key 按 JSONPath 解析；普通 key 与官方 {@code JSONObject} 完全一致。</li>
 *   <li>取值时<b>字面量 key 优先</b>：如果 map 里真的存在 {@code "$.a.b"} 这个 key，直接返回它的值，
 *       这样 {@link cn.trimdata.domain.BasicBean} 的扁平扩展属性语义不受影响。</li>
 *   <li>赋值时若字面量 key 已存在则更新字面量，否则按路径写入（父层级不存在会自动创建）。</li>
 *   <li>所有取值方法统一走 {@link #get(Object)} 再转换，因此 {@link #wrap(Map)} 出来的实时视图
 *       只需在 get 里分派一次，即可让整个取值体系作用于被包装的 Map。</li>
 * </ul>
 * </p>
 *
 * @author jingma
 */
@Slf4j
public class MyJSONObject extends JSONObject implements UtilConstInstance {

    /**
     * 实时视图模式下被包装的 Map，为 null 表示普通模式（数据在本对象内部）
     */
    private Map<String, Object> delegate = null;

    public MyJSONObject() {
        super();
    }

    public MyJSONObject(Map<String, Object> map) {
        super(map == null ? new HashMap<>() : map);
    }

    /**
     * fastjson2 的 JSONObject 基于 LinkedHashMap，天然有序，此构造器仅为兼容旧调用保留
     *
     * @param ordered 是否有序（忽略）
     */
    public MyJSONObject(boolean ordered) {
        super();
    }

    public MyJSONObject(int initialCapacity) {
        super(initialCapacity);
    }

    /**
     * fastjson2 无 (int, boolean) 构造器，容量之外的有序参数已无意义
     *
     * @param initialCapacity 初始容量
     * @param ordered         有序参数（忽略）
     */
    public MyJSONObject(int initialCapacity, boolean ordered) {
        super(initialCapacity);
    }

    private MyJSONObject(Map<String, Object> data, boolean wrap) {
        super(0);
        if (wrap) {
            this.delegate = data;
        } else {
            super.putAll(data);
        }
    }

    /**
     * 包装外部 Map 为实时读取视图：不复制数据，取值直接作用于该 Map
     *
     * @param data 被包装的 Map
     * @return 实时读取视图
     */
    public static MyJSONObject wrap(Map<String, Object> data) {
        return new MyJSONObject(data, true);
    }

    /**
     * 支持JSONPath方式取数据，实时视图在此处统一分派
     *
     * @param key 键
     * @return 值
     */
    @Override
    public Object get(Object key) {
        Object val = delegate != null ? delegate.get(key) : super.get(key);
        if (val == null && JsonUtil.isPath(key)) {
            Map<String, Object> root = root();
            addBeanFields(root);
            //如此可以方便的获取多层结构下的值，如：json.getJSONObject("$.sys.key")
            val = JSONPath.eval(root, key.toString());
        }
        return val;
    }

    @Override
    public Object get(String key) {
        return get((Object) key);
    }

    @Override
    public String getString(String key) {
        Object value = get(key);
        return value == null ? null : value.toString();
    }

    @Override
    public String getString(String key, String defaultValue) {
        Object value = get(key);
        return value == null ? defaultValue : value.toString();
    }

    @Override
    public Boolean getBoolean(String key) {
        return JsonUtil.castToBoolean(get(key));
    }

    @Override
    public boolean getBooleanValue(String key) {
        Boolean value = getBoolean(key);
        return value != null && value;
    }

    @Override
    public Integer getInteger(String key) {
        return TypeUtils.toInteger(get(key));
    }

    @Override
    public int getIntValue(String key) {
        Integer value = getInteger(key);
        return value == null ? 0 : value;
    }

    @Override
    public Long getLong(String key) {
        return TypeUtils.toLong(get(key));
    }

    @Override
    public long getLongValue(String key) {
        Long value = getLong(key);
        return value == null ? 0L : value;
    }

    @Override
    public Double getDouble(String key) {
        return TypeUtils.toDouble(get(key));
    }

    @Override
    public double getDoubleValue(String key) {
        Double value = getDouble(key);
        return value == null ? 0D : value;
    }

    @Override
    public BigDecimal getBigDecimal(String key) {
        return TypeUtils.toBigDecimal(get(key));
    }

    @Override
    public JSONObject getJSONObject(String key) {
        return JsonUtil.castToJSONObject(get(key));
    }

    @Override
    public JSONArray getJSONArray(String key) {
        return JsonUtil.castToJSONArray(get(key));
    }

    @Override
    public <T> T getObject(String key, Class<T> clazz, JSONReader.Feature... features) {
        Object value = get(key);
        if (value == null) {
            return null;
        }
        if (clazz == JSONObject.class) {
            return clazz.cast(JsonUtil.castToJSONObject(value));
        }
        if (clazz == JSONArray.class) {
            return clazz.cast(JsonUtil.castToJSONArray(value));
        }
        return TypeUtils.cast(value, clazz);
    }

    @Override
    @SuppressWarnings("unchecked")
    public <T> T getObject(String key, Type type, JSONReader.Feature... features) {
        //目标类型为通用 JSON 容器时，实体需要先转成 JSON（fastjson2 的 TypeUtils.cast 不支持实体转 JSONObject）
        if (type instanceof Class) {
            return getObject(key, (Class<T>) type, features);
        }
        return TypeUtils.cast(get(key), type);
    }

    @Override
    public boolean containsKey(Object key) {
        return containsLiteral(key) || get(key) != null;
    }

    @Override
    public boolean containsKey(String key) {
        return containsKey((Object) key);
    }

    @Override
    public Object remove(Object key) {
        Object value = delegate != null ? delegate.remove(key) : super.remove(key);
        if (value == null && JsonUtil.isPath(key)) {
            JSONPath.remove(root(), key.toString());
        }
        return value;
    }

    @Override
    public Object put(String key, Object value) {
        if (JsonUtil.isPath(key) && !containsLiteral(key)) {
            JSONPath.set(root(), key, value);
            return null;
        }
        return delegate != null ? delegate.put(key, value) : super.put(key, value);
    }

    /**
     * 通过JSONPath进行多层值设置
     *
     * @param key   路径
     * @param value 值
     * @return 设置结果，始终返回 true（与旧定制版 boolean 语义保持一致）
     */
    public boolean set(String key, Object value) {
        put(key, value);
        return true;
    }

    @Override
    public void putAll(Map<? extends String, ?> map) {
        if (delegate != null) {
            delegate.putAll(map);
        } else {
            super.putAll(map);
        }
    }

    @Override
    public void clear() {
        if (delegate != null) {
            delegate.clear();
        } else {
            super.clear();
        }
    }

    @Override
    public boolean isEmpty() {
        return size() == 0;
    }

    /**
     * 数据根：代理模式下是被包装的 Map，否则是自身
     *
     * @return 数据根
     */
    private Map<String, Object> root() {
        return delegate != null ? delegate : this;
    }

    /**
     * 是否包含字面量 key（不解析 JSONPath）
     *
     * @param key 键
     * @return true 表示存在
     */
    private boolean containsLiteral(Object key) {
        return delegate != null ? delegate.containsKey(key) : super.containsKey(key);
    }

    @Override
    public Set<String> keySet() {
        addBeanFields(root());
        return delegate != null ? delegate.keySet() : super.keySet();
    }

    @Override
    public Set<Map.Entry<String, Object>> entrySet() {
        addBeanFields(root());
        return delegate != null ? delegate.entrySet() : super.entrySet();
    }

    @Override
    public Collection<Object> values() {
        addBeanFields(root());
        return delegate != null ? delegate.values() : super.values();
    }

    @Override
    public int size() {
        addBeanFields(root());
        return delegate != null ? delegate.size() : super.size();
    }

    /**
     * 把本类声明的 get 属性回填到目标 map，只补 map 中不存在的键
     *
     * @param target 目标 map
     */
    private void addBeanFields(Map<String, Object> target) {
        String field;
        for (Method m : this.getClass().getDeclaredMethods()) {
            field = null;
            //获取所有get属性进行设置，只处理get无参的
            if (m.getName().startsWith("get") && m.getParameterCount() == 0) {
                field = StringUtil.lowerCaseFast(m.getName().substring(3));
            } else if (m.getName().startsWith("is") && m.getParameterCount() == 0) {
                field = StringUtil.lowerCaseFast(m.getName().substring(2));
            }
            //class、empty 是 Map/对象结构方法，不是业务属性
            if (field == null || "class".equals(field) || "empty".equals(field)
                    || target.containsKey(field)) {
                continue;
            }
            try {
                Object value = m.invoke(this);
                if (value != null) {
                    target.put(field, value);
                }
            } catch (Exception e) {
                log.debug("获取属性失败：{}", m.getName());
            }
        }
    }

    /**
     * 序列化用的快照，避免回填属性污染原对象
     *
     * @return 快照
     */
    private Map<String, Object> snapshot() {
        Map<String, Object> copy = new LinkedHashMap<>();
        if (delegate != null) {
            copy.putAll(delegate);
        } else {
            //用 super.entrySet() 直接取本对象数据，避免触发回填造成并发修改
            for (Map.Entry<String, Object> e : super.entrySet()) {
                copy.put(e.getKey(), e.getValue());
            }
        }
        addBeanFields(copy);
        return copy;
    }

    /**
     * 解析字符串为JSON对象
     *
     * @param text     待解析文本
     * @param features 解析特性
     * @return JSON 对象
     */
    /**
     * 兼容 fastjson 1.x 默认宽松语义（1.x 的 DEFAULT_PARSER_FEATURE 默认开启 AllowUnQuotedFieldNames）。
     * 低代码 kzxx 等人工配置常写成类 JS 对象：字段名不加引号、字符串用单引号，例如
     * {@code { cllxkz:{ select:{ jshj:"合计" } } }}。迁移到 fastjson2 后若显式传空 Feature 数组，
     * 这些宽松语法会被全部关闭，抛 {@code not allow unquoted fieldName}，进而导致
     * SysSjglSjzd.setKzxx 赋值失败、数据对象等页面的 jcxx 初始化整体报错。
     */
    private static final JSONReader.Feature[] LENIENT_FEATURES = {
            JSONReader.Feature.AllowUnQuotedFieldNames
    };

    public static MyJSONObject parseObject(String text, JSONReader.Feature... features) {
        JSONReader.Feature[] base = features == null ? new JSONReader.Feature[0] : features;
        boolean hasUnQuoted = false;
        for (JSONReader.Feature f : base) {
            if (f == JSONReader.Feature.AllowUnQuotedFieldNames) {
                hasUnQuoted = true;
                break;
            }
        }
        JSONReader.Feature[] fs = base;
        if (!hasUnQuoted) {
            fs = Arrays.copyOf(base, base.length + LENIENT_FEATURES.length);
            System.arraycopy(LENIENT_FEATURES, 0, fs, base.length, LENIENT_FEATURES.length);
        }
        JSONObject obj = JSON.parseObject(text, fs);
        if (obj == null) {
            return new MyJSONObject();
        }
        // fastjson2 在 AllowUnQuotedFieldNames 下会把 {1:"A"} 的 key 解析成 Integer，
        // 而序列化时又原样输出为 {1:"A"}（非 String key 不加引号），生成非法 JSON。
        // fastjson 1.x 的 JSONObject key 恒为 String，此处统一归一，恢复 1.x 语义并保证输出合法。
        return new MyJSONObject(normalizeKeys(obj));
    }

    /**
     * 把 Map 中所有非 String key 转成 String（递归处理嵌套 Map/Collection）。
     *
     * @param src 待归一化对象
     * @return key 全为 String 的新 JSONObject
     */
    private static Map<String, Object> normalizeKeys(Map<?, ?> src) {
        JSONObject dst = new JSONObject();
        for (Map.Entry<?, ?> entry : src.entrySet()) {
            dst.put(String.valueOf(entry.getKey()), normalizeValue(entry.getValue()));
        }
        return dst;
    }

    private static Object normalizeValue(Object value) {
        if (value instanceof Map) {
            return normalizeKeys((Map<?, ?>) value);
        }
        if (value instanceof Collection) {
            Collection<?> src = (Collection<?>) value;
            List<Object> list = new ArrayList<>(src.size());
            for (Object item : src) {
                list.add(normalizeValue(item));
            }
            return list;
        }
        return value;
    }

    /**
     * 序列化为 JSON 字符串；fastjson2 的 JSONObject 只有 toJSONString(Feature...)，此处补无参重载
     *
     * @return JSON 字符串
     */
    public String toJSONString() {
        return JSON.toJSONString(snapshot());
    }

    /**
     * 解析字符串为JSON对象
     *
     * @param text 待解析文本
     * @return JSON 对象
     */
    public static MyJSONObject parseObject(String text) {
        return parseObject(text, new JSONReader.Feature[0]);
    }

    @Override
    public String toString() {
        return toJSONString();
    }

    /**
     * 按指定特性序列化
     *
     * @param features 序列化特性
     * @return JSON 字符串
     */
    public String toString(JSONWriter.Feature... features) {
        return JSON.toJSONString(snapshot(), features);
    }
}
