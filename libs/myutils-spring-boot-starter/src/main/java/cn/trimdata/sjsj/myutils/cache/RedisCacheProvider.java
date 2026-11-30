package cn.trimdata.sjsj.myutils.cache;

import cn.trimdata.iframe.cache.Cache;
import cn.trimdata.iframe.cache.CacheConf;
import cn.trimdata.iframe.cache.CacheProvider;
import org.springframework.data.redis.core.RedisTemplate;

/**
 * Redis 缓存提供者
 */
public class RedisCacheProvider implements CacheProvider {
    private final RedisTemplate<String, Object> redisTemplate;

    public RedisCacheProvider(RedisTemplate<String, Object> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    @Override
    public String getType() {
        return "redis";
    }

    @Override
    public Cache create(CacheConf conf) {
        return new RedisCache(conf, redisTemplate);
    }
}
