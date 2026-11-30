package cn.trimdata.iframe.cache;

/**
 * 本地 Caffeine 缓存提供者
 */
public class CaffeineCacheProvider implements CacheProvider {
    @Override
    public String getType() {
        return "caffeine";
    }

    @Override
    public Cache create(CacheConf conf) {
        return new CaffeineCache(conf);
    }
}
