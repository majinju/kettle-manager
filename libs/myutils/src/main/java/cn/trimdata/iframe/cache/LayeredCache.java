package cn.trimdata.iframe.cache;

import java.util.Map;

/**
 * 两级缓存：L1 本地 + L2 远程，读取优先 L1，写入写穿
 */
public class LayeredCache extends AbstractCache {
    private final CacheConf conf;
    private final Cache local;
    private final Cache remote;

    public LayeredCache(CacheConf conf, Cache local, Cache remote) {
        this.conf = conf;
        this.local = local;
        this.remote = remote;
    }

    @Override
    public String getName() {
        return conf.getName();
    }

    @Override
    public String getType() {
        return conf.getType();
    }

    @Override
    public CacheConf getConf() {
        return conf;
    }

    @Override
    protected Map<String, Object> data() {
        return remote;
    }

    @Override
    public Object get(Object key) {
        Object value = local.get(key);
        if (value == null) {
            value = remote.get(key);
            if (value != null) {
                local.put((String) key, value);
            }
        }
        return value;
    }

    @Override
    public Object put(String key, Object value) {
        local.put(key, value);
        return remote.put(key, value);
    }

    @Override
    public Object put(String key, Object value, long ttlMillis) {
        long localTtl = conf.getLocalTtlMillis();
        local.put(key, value, localTtl > 0 ? localTtl : ttlMillis);
        return remote.put(key, value, ttlMillis);
    }

    @Override
    public Object remove(Object key) {
        local.remove(key);
        return remote.remove(key);
    }

    @Override
    public void clear() {
        local.clear();
        remote.clear();
    }

    @Override
    public Object getAndRemove(String key) {
        local.remove(key);
        return remote.getAndRemove(key);
    }

    @Override
    public void touch(String key, long ttlMillis) {
        long localTtl = conf.getLocalTtlMillis();
        local.touch(key, localTtl > 0 ? localTtl : ttlMillis);
        remote.touch(key, ttlMillis);
    }

    @Override
    public <T> T unwrap(Class<T> componentType) {
        return remote.unwrap(componentType);
    }
}
