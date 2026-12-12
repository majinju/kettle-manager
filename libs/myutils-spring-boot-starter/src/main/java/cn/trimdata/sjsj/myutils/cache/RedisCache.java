package cn.trimdata.sjsj.myutils.cache;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.cache.AbstractCache;
import cn.trimdata.iframe.cache.CacheConf;
import org.springframework.data.redis.core.Cursor;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ScanOptions;
import org.springframework.data.redis.core.ValueOperations;

import java.nio.charset.StandardCharsets;
import java.util.AbstractMap;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.TimeUnit;

/**
 * Redis 缓存实现，键结构：myutils:cache:&lt;name&gt;:&lt;key&gt;
 */
public class RedisCache extends AbstractCache {
    private static final String PREFIX = "myutils:cache:";

    private final CacheConf conf;
    private final RedisTemplate<String, Object> redisTemplate;
    private final String keyPrefix;
    private final Map<String, Object> data = new RedisMap();

    public RedisCache(CacheConf conf, RedisTemplate<String, Object> redisTemplate) {
        this.conf = conf;
        this.redisTemplate = redisTemplate;
        this.keyPrefix = PREFIX + conf.getName() + ":";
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
        if (value == null) {
            return getAndRemove(key);
        }
        Object old = redisGet(key);
        long ttl = ttlMillis > 0 ? ttlMillis : conf.getTtlMillis();
        if (ttl > 0) {
            redisTemplate.opsForValue().set(fullKey(key), value, ttl, TimeUnit.MILLISECONDS);
        } else {
            redisTemplate.opsForValue().set(fullKey(key), value);
        }
        return old;
    }

    @Override
    public Object getAndRemove(String key) {
        Object old = redisGet(key);
        redisTemplate.delete(fullKey(key));
        return old;
    }

    @Override
    public void touch(String key, long ttlMillis) {
        if (ttlMillis > 0) {
            redisTemplate.expire(fullKey(key), ttlMillis, TimeUnit.MILLISECONDS);
        }
    }

    @Override
    @SuppressWarnings("unchecked")
    public <T> T unwrap(Class<T> componentType) {
        if (componentType.isInstance(redisTemplate)) {
            return (T) redisTemplate;
        }
        if (componentType.isInstance(redisTemplate.opsForValue())) {
            return (T) redisTemplate.opsForValue();
        }
        throw new MyException("缓存[" + getName() + "]不支持获取组件：" + componentType.getName()
                + "，可用类型：" + RedisTemplate.class.getName() + "、" + ValueOperations.class.getName());
    }

    private String fullKey(Object key) {
        return keyPrefix + key;
    }

    private Object redisGet(Object key) {
        Object value = redisTemplate.opsForValue().get(fullKey(key));
        if (value != null && conf.isAccessMode() && conf.getTtlMillis() > 0) {
            redisTemplate.expire(fullKey(key), conf.getTtlMillis(), TimeUnit.MILLISECONDS);
        }
        return value;
    }

    private Set<String> scanKeys() {
        Set<String> keys = redisTemplate.execute((RedisCallback<Set<String>>) connection -> {
            Set<String> result = new LinkedHashSet<>();
            ScanOptions options = ScanOptions.scanOptions().match(keyPrefix + "*").count(1000).build();
            try (Cursor<byte[]> cursor = connection.keyCommands().scan(options)) {
                while (cursor.hasNext()) {
                    result.add(new String(cursor.next(), StandardCharsets.UTF_8));
                }
            }
            return result;
        });
        Set<String> shortKeys = new LinkedHashSet<>();
        if (keys != null) {
            for (String key : keys) {
                shortKeys.add(key.substring(keyPrefix.length()));
            }
        }
        return shortKeys;
    }

    /**
     * Redis Map 视图，管理页与遍历场景使用
     */
    private final class RedisMap extends AbstractMap<String, Object> {
        @Override
        public Object get(Object key) {
            return redisGet(key);
        }

        @Override
        public boolean containsKey(Object key) {
            return redisGet(key) != null;
        }

        @Override
        public Object put(String key, Object value) {
            return RedisCache.this.put(key, value, 0);
        }

        @Override
        public Object remove(Object key) {
            return RedisCache.this.getAndRemove((String) key);
        }

        @Override
        public void clear() {
            Set<String> keys = scanKeys();
            if (!keys.isEmpty()) {
                Set<String> fullKeys = new LinkedHashSet<>();
                for (String key : keys) {
                    fullKeys.add(fullKey(key));
                }
                redisTemplate.delete(fullKeys);
            }
        }

        @Override
        public int size() {
            return scanKeys().size();
        }

        @Override
        public boolean isEmpty() {
            return scanKeys().isEmpty();
        }

        @Override
        public Set<String> keySet() {
            return scanKeys();
        }

        @Override
        public Set<Entry<String, Object>> entrySet() {
            Set<Entry<String, Object>> set = new LinkedHashSet<>();
            for (String key : scanKeys()) {
                set.add(new SimpleEntry<>(key, redisGet(key)));
            }
            return set;
        }
    }
}
