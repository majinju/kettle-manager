package cn.trimdata.iframe;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.cache.Cache;
import cn.trimdata.iframe.cache.CacheConf;
import cn.trimdata.iframe.cache.CacheProvider;
import cn.trimdata.iframe.cache.CaffeineCache;
import cn.trimdata.iframe.cache.CaffeineCacheProvider;
import cn.trimdata.iframe.cache.LayeredCache;
import cn.trimdata.myutils.DateUtil;
import cn.trimdata.myutils.StringUtil;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.util.Collections;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 缓存工厂：按名称管理缓存，实现由配置决定，支持运行时注册新的实现类型
 */
public class CacheFactory {
    /**
     * 缓存类型-caffeine（本地）
     */
    public static final String TYPE_CAFFEINE = "caffeine";
    /**
     * 缓存类型-本地内存（caffeine 别名，用于锁等不可序列化对象）
     */
    public static final String TYPE_MEMORY = "memory";
    /**
     * 缓存类型-redis
     */
    public static final String TYPE_REDIS = "redis";
    /**
     * 全局默认类型配置键
     */
    public static final String CONF_TYPE = "myutils.cache.type";

    private static final Logger log = LoggerFactory.getLogger(CacheFactory.class);
    private static final Map<String, CacheProvider> PROVIDERS = new ConcurrentHashMap<>();
    private static final Map<String, Cache> CACHES = new ConcurrentHashMap<>();

    static {
        register(new CaffeineCacheProvider());
    }

    /**
     * 注册缓存实现，同名只允许注册一次
     */
    public static void register(CacheProvider provider) {
        CacheProvider old = PROVIDERS.putIfAbsent(provider.getType(), provider);
        if (old != null && old != provider) {
            throw new MyException("缓存实现类型重复注册：" + provider.getType());
        }
        if (TYPE_CAFFEINE.equals(provider.getType())) {
            PROVIDERS.put(TYPE_MEMORY, provider);
        }
    }

    /**
     * 获取缓存，实现类型由配置决定
     */
    public static Cache use(String key) {
        return use(key, null);
    }

    /**
     * 获取缓存，显式指定实现类型（优先级高于配置）
     */
    public static Cache use(String key, String type) {
        Cache cache = CACHES.get(key);
        if (cache != null) {
            return cache;
        }
        synchronized (CacheFactory.class) {
            cache = CACHES.get(key);
            if (cache == null) {
                cache = create(key, type);
                CACHES.put(key, cache);
            }
            return cache;
        }
    }

    private static Cache create(String name, String explicitType) {
        CacheConf conf = buildConf(name, explicitType);
        CacheProvider provider = PROVIDERS.get(conf.getType());
        if (provider == null) {
            throw new MyException("未注册的缓存类型：" + conf.getType() + "，已注册：" + PROVIDERS.keySet());
        }
        Cache remote = provider.create(conf);
        if (!TYPE_CAFFEINE.equals(conf.getType()) && conf.getLocalTtlMillis() > 0) {
            CacheConf localConf = new CacheConf();
            localConf.setName(name);
            localConf.setType(TYPE_CAFFEINE);
            localConf.setTtlMillis(conf.getLocalTtlMillis());
            localConf.setExpireMode("access");
            return new LayeredCache(conf, new CaffeineCache(localConf), remote);
        }
        return remote;
    }

    private static CacheConf buildConf(String name, String explicitType) {
        CacheConf conf = new CacheConf();
        conf.setName(name);
        String type = StringUtil.isNotBlank(explicitType) ? explicitType
                : getVal("myutils.cache." + name + ".type", getVal(CONF_TYPE, TYPE_CAFFEINE));
        if (TYPE_MEMORY.equals(type)) {
            type = TYPE_CAFFEINE;
        }
        conf.setType(type);
        conf.setTtlMillis(toMillis(getVal("myutils.cache." + name + ".ttl", null)));
        conf.setMaxSize(toLong(getVal("myutils.cache." + name + ".max-size", "0")));
        conf.setExpireMode(getVal("myutils.cache." + name + ".expire-mode", "write"));
        long localTtl = toMillis(getVal("myutils.cache." + name + ".local-ttl", null));
        if (!TYPE_CAFFEINE.equals(conf.getType()) && localTtl <= 0) {
            //远程实现默认挂一层短周期本地缓存，避免每次读都走网络
            localTtl = 60000;
        }
        conf.setLocalTtlMillis(localTtl);
        return conf;
    }

    /**
     * 静态初始化阶段配置可能不可用，异常一律回落默认值
     */
    private static String getVal(String key, String defaultValue) {
        try {
            String value = Conf.getVal(key);
            return StringUtil.isBlank(value) ? defaultValue : value;
        } catch (Throwable t) {
            log.debug("缓存配置读取失败，使用默认值：{}", key);
            return defaultValue;
        }
    }

    private static long toMillis(String value) {
        if (StringUtil.isBlank(value)) {
            return 0;
        }
        try {
            return DateUtil.scSjStrToLong(value);
        } catch (Exception e) {
            log.warn("缓存时间配置格式错误：{}，按不过期处理", value);
            return 0;
        }
    }

    private static long toLong(String value) {
        if (StringUtil.isBlank(value)) {
            return 0;
        }
        try {
            return Long.parseLong(value.trim());
        } catch (NumberFormatException e) {
            log.warn("缓存容量配置格式错误：{}，按不限制处理", value);
            return 0;
        }
    }

    /**
     * 清空全部缓存
     */
    public static void clear() {
        for (Cache cache : CACHES.values()) {
            cache.clear();
        }
    }

    /**
     * 清除指定缓存
     *
     * @return 清理前的条目数，缓存不存在返回 -1
     */
    public static int clear(String key) {
        Cache cache = CACHES.get(key);
        if (cache != null) {
            int size = cache.size();
            cache.clear();
            return size;
        }
        return -1;
    }

    /**
     * @return 全部缓存的只读视图
     */
    public static Map<String, Cache> getCacheMap() {
        return Collections.unmodifiableMap(CACHES);
    }
}
