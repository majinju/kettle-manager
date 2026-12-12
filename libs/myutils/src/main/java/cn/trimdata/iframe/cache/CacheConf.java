package cn.trimdata.iframe.cache;

/**
 * 单个缓存的配置 <br/>
 * ttl/maxSize 为 0 或负数表示不限制，保持升级前的行为。
 */
public class CacheConf {
    /**
     * 缓存名称
     */
    private String name;
    /**
     * 实现类型：caffeine / redis
     */
    private String type;
    /**
     * 过期时间（毫秒），<=0 表示不过期
     */
    private long ttlMillis;
    /**
     * 最大条目数，<=0 表示不限制
     */
    private long maxSize;
    /**
     * 过期模式：write（写入后过期，默认） / access（访问后过期）
     */
    private String expireMode = "write";
    /**
     * 本地 L1 过期时间（毫秒），仅远程实现生效，<=0 表示不启用
     */
    private long localTtlMillis;

    public boolean isAccessMode() {
        return "access".equalsIgnoreCase(expireMode);
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getType() {
        return type;
    }

    public void setType(String type) {
        this.type = type;
    }

    public long getTtlMillis() {
        return ttlMillis;
    }

    public void setTtlMillis(long ttlMillis) {
        this.ttlMillis = ttlMillis;
    }

    public long getMaxSize() {
        return maxSize;
    }

    public void setMaxSize(long maxSize) {
        this.maxSize = maxSize;
    }

    public String getExpireMode() {
        return expireMode;
    }

    public void setExpireMode(String expireMode) {
        this.expireMode = expireMode;
    }

    public long getLocalTtlMillis() {
        return localTtlMillis;
    }

    public void setLocalTtlMillis(long localTtlMillis) {
        this.localTtlMillis = localTtlMillis;
    }

    @Override
    public String toString() {
        return "CacheConf{name='" + name + "', type='" + type + "', ttlMillis=" + ttlMillis
                + ", maxSize=" + maxSize + ", expireMode='" + expireMode
                + "', localTtlMillis=" + localTtlMillis + '}';
    }
}
