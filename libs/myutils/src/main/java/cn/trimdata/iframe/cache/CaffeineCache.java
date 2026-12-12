package cn.trimdata.iframe.cache;

import cn.trimdata.exception.MyException;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.github.benmanes.caffeine.cache.Expiry;
import com.github.benmanes.caffeine.cache.Policy;
import com.github.benmanes.caffeine.cache.Ticker;

import java.util.AbstractMap;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;

/**
 * Caffeine 本地缓存实现
 */
public class CaffeineCache extends AbstractCache {
    /**
     * Caffeine 不允许 null 值，统一用该对象占位
     */
    private static final Object NULL_VALUE = new Object();

    private final CacheConf conf;
    private final com.github.benmanes.caffeine.cache.Cache<String, Object> nativeCache;
    private final Map<String, Object> data;

    public CaffeineCache(CacheConf conf) {
        this(conf, System::nanoTime);
    }

    CaffeineCache(CacheConf conf, Ticker ticker) {
        this.conf = conf;
        Caffeine<Object, Object> builder = Caffeine.newBuilder().recordStats().ticker(ticker);
        if (conf.getMaxSize() > 0) {
            builder.maximumSize(conf.getMaxSize());
        }
        builder.expireAfter(new TtlExpiry(conf));
        this.nativeCache = builder.build();
        this.data = new MaskedMap();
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
        return data;
    }

    @Override
    public Object put(String key, Object value, long ttlMillis) {
        if (ttlMillis > 0) {
            Optional<Policy.VarExpiration<String, Object>> var = nativeCache.policy().expireVariably();
            if (var.isPresent()) {
                var.get().put(key, mask(value), ttlMillis, TimeUnit.MILLISECONDS);
                return null;
            }
        }
        return put(key, value);
    }

    @Override
    public Object get(String key, Function<String, Object> loader) {
        return unmask(nativeCache.get(key, k -> mask(loader.apply(k))));
    }

    @Override
    public void touch(String key, long ttlMillis) {
        if (ttlMillis <= 0 || nativeCache.getIfPresent(key) == null) {
            return;
        }
        Optional<Policy.VarExpiration<String, Object>> var = nativeCache.policy().expireVariably();
        if (var.isPresent()) {
            var.get().setExpiresAfter(key, ttlMillis, TimeUnit.MILLISECONDS);
        }
    }

    @Override
    public Object putIfAbsent(String key, Object value) {
        return unmask(nativeCache.asMap().putIfAbsent(key, mask(value)));
    }

    @Override
    public Object computeIfAbsent(String key, Function<? super String, ?> mappingFunction) {
        Object value = nativeCache.get(key, k -> mask(mappingFunction.apply(k)));
        return unmask(value);
    }

    @Override
    @SuppressWarnings("unchecked")
    public <T> T unwrap(Class<T> componentType) {
        if (componentType.isInstance(nativeCache)) {
            return (T) nativeCache;
        }
        throw new MyException("缓存[" + getName() + "]不支持获取组件：" + componentType.getName()
                + "，可用类型：" + com.github.benmanes.caffeine.cache.Cache.class.getName());
    }

    private static Object mask(Object value) {
        return value == null ? NULL_VALUE : value;
    }

    private static Object unmask(Object value) {
        return value == NULL_VALUE ? null : value;
    }

    /**
     * 默认 TTL + 单条 TTL 的统一过期策略
     */
    private static final class TtlExpiry implements Expiry<String, Object> {
        private final long ttlNanos;
        private final boolean access;

        private TtlExpiry(CacheConf conf) {
            this.ttlNanos = conf.getTtlMillis() > 0
                    ? TimeUnit.MILLISECONDS.toNanos(conf.getTtlMillis()) : Long.MAX_VALUE;
            this.access = conf.isAccessMode();
        }

        @Override
        public long expireAfterCreate(String key, Object value, long currentTime) {
            return ttlNanos;
        }

        @Override
        public long expireAfterUpdate(String key, Object value, long currentTime, long currentDuration) {
            return access ? ttlNanos : currentDuration;
        }

        @Override
        public long expireAfterRead(String key, Object value, long currentTime, long currentDuration) {
            return access ? ttlNanos : currentDuration;
        }
    }

    /**
     * 屏蔽 null 占位的 Map 视图
     */
    private final class MaskedMap extends AbstractMap<String, Object> {
        @Override
        public Object get(Object key) {
            return unmask(nativeCache.getIfPresent((String) key));
        }

        @Override
        public boolean containsKey(Object key) {
            return nativeCache.getIfPresent((String) key) != null;
        }

        @Override
        public Object put(String key, Object value) {
            Object old = nativeCache.getIfPresent(key);
            nativeCache.put(key, mask(value));
            return unmask(old);
        }

        @Override
        public Object remove(Object key) {
            Object old = nativeCache.getIfPresent((String) key);
            nativeCache.invalidate((String) key);
            return unmask(old);
        }

        @Override
        public void clear() {
            nativeCache.invalidateAll();
        }

        @Override
        public int size() {
            return (int) nativeCache.estimatedSize();
        }

        @Override
        public boolean isEmpty() {
            return nativeCache.estimatedSize() == 0;
        }

        @Override
        public Set<Entry<String, Object>> entrySet() {
            Set<Entry<String, Object>> set = new LinkedHashSet<>();
            for (Entry<String, Object> entry : nativeCache.asMap().entrySet()) {
                set.add(new SimpleEntry<>(entry.getKey(), unmask(entry.getValue())));
            }
            return set;
        }
    }
}
