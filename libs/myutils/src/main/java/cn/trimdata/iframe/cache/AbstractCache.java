package cn.trimdata.iframe.cache;

import java.util.Collection;
import java.util.Map;
import java.util.Set;

import com.alibaba.fastjson2.JSONObject;

import cn.trimdata.json.MyJSONObject;

/**
 * 缓存抽象基类：把 Map 语义委托给 data()，并复用唯一的 JSONObject 实时读写视图。 子类只需实现存储原语与 data()。
 */
public abstract class AbstractCache implements Cache {
    private volatile JSONObject jsonView;

    /**
     * @return 底层 Map 存储视图
     */
    protected abstract Map<String, Object> data();

    @Override
    public JSONObject json() {
        if (jsonView == null) {
            // fastjson2 的 JSONObject(Map) 构造是复制语义，这里用 MyJSONObject 包装为实时读写视图
            jsonView = MyJSONObject.wrap(this);
        }
        return jsonView;
    }

    @Override
    public int size() {
        return data().size();
    }

    @Override
    public boolean isEmpty() {
        return data().isEmpty();
    }

    @Override
    public boolean containsKey(Object key) {
        return data().containsKey(key);
    }

    @Override
    public boolean containsValue(Object value) {
        return data().containsValue(value);
    }

    @Override
    public Object get(Object key) {
        return data().get(key);
    }

    @Override
    public Object put(String key, Object value) {
        return data().put(key, value);
    }

    @Override
    public Object remove(Object key) {
        return data().remove(key);
    }

    @Override
    public void putAll(Map<? extends String, ?> m) {
        data().putAll(m);
    }

    @Override
    public void clear() {
        data().clear();
    }

    @Override
    public Set<String> keySet() {
        return data().keySet();
    }

    @Override
    public Collection<Object> values() {
        return data().values();
    }

    @Override
    public Set<Entry<String, Object>> entrySet() {
        return data().entrySet();
    }

    @Override
    public Object getAndRemove(String key) {
        Object value = get(key);
        remove(key);
        return value;
    }

    @Override
    public Object put(String key, Object value, long ttlMillis) {
        return put(key, value);
    }
}
