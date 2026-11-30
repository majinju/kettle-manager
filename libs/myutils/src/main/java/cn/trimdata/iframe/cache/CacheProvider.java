package cn.trimdata.iframe.cache;

/**
 * 缓存实现提供者
 */
public interface CacheProvider {
    /**
     * @return 实现类型标识，与配置中的 type 对应
     */
    String getType();

    /**
     * 创建缓存实例，失败必须抛异常，不做静默降级
     */
    Cache create(CacheConf conf);
}
