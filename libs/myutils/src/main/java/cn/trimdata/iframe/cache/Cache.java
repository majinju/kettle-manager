package cn.trimdata.iframe.cache;

import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;

import java.lang.reflect.Type;
import java.math.BigDecimal;
import java.util.Map;
import java.util.function.Function;

/**
 * 缓存接口：Map 语义 + 通用缓存语义 + fastjson 便捷方法 + 组件逃生舱 <br/>
 * 默认实现不做任何存储，存储能力由具体实现提供。
 */
public interface Cache extends Map<String, Object> {
    /**
     * @return 缓存名称
     */
    String getName();

    /**
     * @return 实现类型
     */
    String getType();

    /**
     * @return 配置
     */
    CacheConf getConf();

    /**
     * @return 复用的 JSONObject 实时读取视图，取值直接作用于当前缓存，不复制数据
     */
    JSONObject json();

    /**
     * 取不到返回 null，不触发加载
     */
    default Object getIfPresent(String key) {
        return get(key);
    }

    /**
     * 单条 TTL 写入，ttlMillis <= 0 表示使用缓存默认策略
     *
     * @return 旧值，可能为 null
     */
    Object put(String key, Object value, long ttlMillis);

    /**
     * 取出并删除
     */
    Object getAndRemove(String key);

    /**
     * 续期，条目不存在时不做处理，ttlMillis <= 0 表示忽略
     */
    void touch(String key, long ttlMillis);

    /**
     * 取不到则用 loader 加载并写回，loader 返回 null 时不写入
     */
    default Object get(String key, Function<String, Object> loader) {
        Object value = get(key);
        if (value == null) {
            value = loader.apply(key);
            if (value != null) {
                put(key, value);
            }
        }
        return value;
    }

    /**
     * 获取底层真实组件，便于使用组件特有功能
     *
     * @throws cn.trimdata.exception.MyException 当前实现不支持该类型时抛出
     */
    <T> T unwrap(Class<T> componentType);

    default JSONObject getJSONObject(String key) {
        return json().getJSONObject(key);
    }

    default JSONArray getJSONArray(String key) {
        return json().getJSONArray(key);
    }

    default String getString(String key) {
        return json().getString(key);
    }

    default String getString(String key, String defaultValue) {
        String value = getString(key);
        return value == null ? defaultValue : value;
    }

    default int getIntValue(String key) {
        return json().getIntValue(key);
    }

    default long getLongValue(String key) {
        return json().getLongValue(key);
    }

    default boolean getBooleanValue(String key) {
        return json().getBooleanValue(key);
    }

    default BigDecimal getBigDecimal(String key) {
        return json().getBigDecimal(key);
    }

    default <T> T getObject(String key, Class<T> clazz) {
        return json().getObject(key, clazz);
    }

    default <T> T getObject(String key, Type type) {
        return json().getObject(key, type);
    }

    default Cache fluentPut(String key, Object value) {
        put(key, value);
        return this;
    }

    default String toJSONString() {
        return json().toJSONString();
    }

    default <T> T toJavaObject(Class<T> clazz) {
        return json().toJavaObject(clazz);
    }
}
