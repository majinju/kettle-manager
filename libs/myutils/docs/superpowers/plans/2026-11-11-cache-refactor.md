# 缓存工具改造实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 `CacheFactory` 从 `Map<String, JSONObject>` 改造成可插拔的 `Cache` 接口（Caffeine 本地实现 + Redis 远程实现 + L1 组合），并迁移三个仓库的全部调用点。

**Architecture:** 核心库 `myutils` 定义 `Cache extends Map<String,Object>` / `CacheConf` / `CacheProvider` / `AbstractCache` / `CaffeineCache` / `LayeredCache`，零 Spring 依赖；`myutils-spring-boot-starter` 提供 `RedisCache` 并在 `MyutilsAutoConfig` 中注册进工厂。默认配置“不过期、不限量”，升级后行为与现状等价。

**Tech Stack:** Java 21、Maven、fastjson 1.2.83、Caffeine 3.1.8、Spring Boot 2.7.12、Spring Data Redis、JUnit 4.13.2。

**设计文档:** `docs/superpowers/specs/2026-11-11-cache-refactor-design.md`

---

## 文件结构

**myutils（新建）**

| 文件 | 职责 |
|---|---|
| `src/main/java/cn/trimdata/iframe/cache/Cache.java` | 对外唯一缓存类型 |
| `src/main/java/cn/trimdata/iframe/cache/CacheConf.java` | 单缓存配置 |
| `src/main/java/cn/trimdata/iframe/cache/CacheProvider.java` | 实现 SPI |
| `src/main/java/cn/trimdata/iframe/cache/AbstractCache.java` | Map 委托 + 便捷方法 + JSON 视图 |
| `src/main/java/cn/trimdata/iframe/cache/CaffeineCache.java` | 本地实现 |
| `src/main/java/cn/trimdata/iframe/cache/CaffeineCacheProvider.java` | 本地实现 Provider |
| `src/main/java/cn/trimdata/iframe/cache/LayeredCache.java` | L1 + L2 组合 |

**myutils（修改）**

| 文件 | 改动 |
|---|---|
| `pom.xml` | 增加 caffeine 依赖 |
| `src/main/java/cn/trimdata/iframe/CacheFactory.java` | 重写 |
| `src/main/java/cn/trimdata/iframe/BasicObject.java:42` | `JSONObject` → `Cache`，显式 `TYPE_MEMORY` |
| `src/main/java/cn/trimdata/iframe/DictManager.java:40` | 类型改 `Cache` |
| `src/main/java/cn/trimdata/iframe/AutoId.java:40` | 类型改 `Cache`，显式 `TYPE_MEMORY` |
| `src/main/java/cn/trimdata/sjzt/BasicSjzt.java:38` | 类型改 `Cache` |

**my-parent（修改）**：`pom.xml` 增加 caffeine 版本管理

**myutils-spring-boot-starter（新建）**

| 文件 | 职责 |
|---|---|
| `src/main/java/cn/trimdata/sjsj/myutils/cache/RedisCache.java` | Redis 实现 |
| `src/main/java/cn/trimdata/sjsj/myutils/cache/RedisCacheProvider.java` | Redis Provider |

**myutils-spring-boot-starter（修改）**：`MyutilsAutoConfig.java`、`UserManager.java`、`DefaultLjq.java`、`CacheLjq.java`、`MyHandlerInterceptor.java`、`QyzsLjq.java`、`QympLjq.java`、`PlbdLjq.java`

**myutils-kettle（验证）**：`Kettle.java` 预期零改动

---

### Task 1: 依赖准备（my-parent + myutils）

**Files:**
- Modify: `F:\workspace\my-parent\pom.xml`（properties 段、dependencyManagement 段）
- Modify: `F:\workspace\myutils\pom.xml`

- [ ] **Step 1: my-parent 增加版本属性**

在 `<fastjson.version>` 同一 properties 块内增加：

```xml
<caffeine.version>3.1.8</caffeine.version>
```

- [ ] **Step 2: my-parent 增加依赖管理**

在 `<dependencyManagement><dependencies>` 内（`fastjson` 条目之后）增加：

```xml
<dependency>
    <groupId>com.github.ben-manes.caffeine</groupId>
    <artifactId>caffeine</artifactId>
    <version>${caffeine.version}</version>
</dependency>
```

- [ ] **Step 3: myutils 增加依赖**

在 `pom.xml` 的 `<dependencies>` 内（`fastjson` 之后）增加：

```xml
<dependency>
    <groupId>com.github.ben-manes.caffeine</groupId>
    <artifactId>caffeine</artifactId>
</dependency>
```

- [ ] **Step 4: 安装父工程并编译**

Run: `mvn -q -N install`（cwd: `F:\workspace\my-parent`）
Expected: BUILD SUCCESS

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

- [ ] **Step 5: Commit**

```bash
git -C F:/workspace/my-parent add pom.xml
git -C F:/workspace/my-parent commit -m "build: 增加 caffeine 版本管理"
git -C F:/workspace/myutils add pom.xml
git -C F:/workspace/myutils commit -m "build: 引入 caffeine 依赖"
```

---

### Task 2: CacheConf

**Files:**
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\CacheConf.java`

- [ ] **Step 1: 创建 CacheConf**

```java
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
     * 本地 L1 过期时间（毫秒），仅 redis 生效，<=0 表示不启用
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
```

- [ ] **Step 2: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

- [ ] **Step 3: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/cache/CacheConf.java
git -C F:/workspace/myutils commit -m "feat(cache): 新增缓存配置对象 CacheConf"
```

---

### Task 3: Cache 接口

**Files:**
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\Cache.java`

- [ ] **Step 1: 创建接口**

```java
package cn.trimdata.iframe.cache;

import com.alibaba.fastjson.JSONArray;
import com.alibaba.fastjson.JSONObject;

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
     * @return 复用的 JSONObject 视图，仅包装当前缓存，不复制数据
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
```

- [ ] **Step 2: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

- [ ] **Step 3: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/cache/Cache.java
git -C F:/workspace/myutils commit -m "feat(cache): 定义 Cache 接口"
```

---

### Task 4: CacheProvider + AbstractCache

**Files:**
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\CacheProvider.java`
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\AbstractCache.java`

- [ ] **Step 1: 创建 CacheProvider**

```java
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
```

- [ ] **Step 2: 创建 AbstractCache**

```java
package cn.trimdata.iframe.cache;

import com.alibaba.fastjson.JSONObject;

import java.util.Collection;
import java.util.Map;
import java.util.Set;

/**
 * 缓存抽象基类：把 Map 语义委托给 data()，并复用唯一的 JSONObject 视图。
 * 子类只需实现存储原语与 data()。
 */
public abstract class AbstractCache implements Cache {
    private volatile JSONObject jsonView;

    /**
     * @return 底层 Map 存储视图
     */
    protected abstract Map<String, Object> data();

    @Override
    public JSONObject json() {
        JSONObject view = jsonView;
        if (view == null) {
            view = new JSONObject(this);
            jsonView = view;
        }
        return view;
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
```

- [ ] **Step 3: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

- [ ] **Step 4: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/cache/CacheProvider.java src/main/java/cn/trimdata/iframe/cache/AbstractCache.java
git -C F:/workspace/myutils commit -m "feat(cache): 新增 CacheProvider 与 AbstractCache"
```

---

### Task 5: CaffeineCache（TDD）

**Files:**
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\CaffeineCache.java`
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\CaffeineCacheProvider.java`
- Test: `F:\workspace\myutils\src\test\java\cn\trimdata\iframe\cache\CaffeineCacheTest.java`

- [ ] **Step 1: 先写失败测试**

```java
package cn.trimdata.iframe.cache;

import com.alibaba.fastjson.JSONObject;
import com.github.benmanes.caffeine.cache.Cache;
import org.junit.Test;

import java.lang.reflect.Type;
import java.util.concurrent.atomic.AtomicInteger;

import static org.junit.Assert.*;

public class CaffeineCacheTest {

    private static CacheConf conf(String name, long ttlMillis, long maxSize) {
        CacheConf conf = new CacheConf();
        conf.setName(name);
        conf.setType("caffeine");
        conf.setTtlMillis(ttlMillis);
        conf.setMaxSize(maxSize);
        return conf;
    }

    @Test
    public void ttlTest() throws Exception {
        cn.trimdata.iframe.cache.Cache cache = new CaffeineCache(conf("t1", 80, 0));
        cache.put("k", "v");
        assertEquals("v", cache.get("k"));
        Thread.sleep(200);
        assertNull(cache.get("k"));
    }

    @Test
    public void maxSizeTest() {
        cn.trimdata.iframe.cache.Cache cache = new CaffeineCache(conf("t2", 0, 2));
        cache.put("a", 1);
        cache.put("b", 2);
        cache.put("c", 3);
        assertTrue(cache.size() <= 2);
    }

    @Test
    public void nullValueTest() {
        cn.trimdata.iframe.cache.Cache cache = new CaffeineCache(conf("t3", 0, 0));
        cache.put("k", null);
        assertTrue(cache.containsKey("k"));
        assertNull(cache.get("k"));
        assertNull(cache.getJSONObject("k"));
    }

    @Test
    public void jsonConvenienceTest() {
        cn.trimdata.iframe.cache.Cache cache = new CaffeineCache(conf("t4", 0, 0));
        JSONObject value = new JSONObject();
        value.put("mc", "名称");
        cache.put("k", value);
        assertEquals("名称", cache.getJSONObject("k").getString("mc"));
        assertEquals("名称", cache.getString("k"));
        assertSame(cache.json(), cache.json());
    }

    @Test
    public void loaderOnlyLoadOnceTest() throws Exception {
        cn.trimdata.iframe.cache.Cache cache = new CaffeineCache(conf("t5", 0, 0));
        AtomicInteger count = new AtomicInteger();
        Runnable task = () -> cache.get("k", key -> {
            count.incrementAndGet();
            return "v";
        });
        Thread[] threads = new Thread[8];
        for (int i = 0; i < threads.length; i++) {
            threads[i] = new Thread(task);
            threads[i].start();
        }
        for (Thread thread : threads) {
            thread.join();
        }
        assertEquals(1, count.get());
    }

    @Test
    public void unwrapTest() {
        CaffeineCache cache = new CaffeineCache(conf("t6", 0, 0));
        assertNotNull(cache.unwrap(Cache.class));
        assertNotNull(cache.unwrap(com.github.benmanes.caffeine.cache.Cache.class));
        try {
            cache.unwrap(String.class);
            fail("应当抛出异常");
        } catch (Exception e) {
            assertTrue(e.getMessage().contains("不支持"));
        }
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `mvn -q -Dtest=CaffeineCacheTest test`（cwd: `F:\workspace\myutils`）
Expected: 编译失败，`CaffeineCache` 不存在

- [ ] **Step 3: 实现 CaffeineCache**

```java
package cn.trimdata.iframe.cache;

import cn.trimdata.exception.MyException;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.github.benmanes.caffeine.cache.Expiry;
import com.github.benmanes.caffeine.cache.VarExpiration;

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
        this.conf = conf;
        Caffeine<String, Object> builder = Caffeine.newBuilder().recordStats();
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
            Optional<VarExpiration<String, Object>> var = nativeCache.policy().expireVariably();
            if (var.isPresent()) {
                var.get().put(key, mask(value), ttlMillis, TimeUnit.MILLISECONDS);
                return null;
            }
        }
        return put(key, value);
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
            return unmask(nativeCache.getIfPresent(key));
        }

        @Override
        public boolean containsKey(Object key) {
            return nativeCache.getIfPresent(key) != null;
        }

        @Override
        public Object put(String key, Object value) {
            Object old = nativeCache.getIfPresent(key);
            nativeCache.put(key, mask(value));
            return unmask(old);
        }

        @Override
        public Object remove(Object key) {
            Object old = nativeCache.getIfPresent(key);
            nativeCache.invalidate(key);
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
```

- [ ] **Step 4: 实现 CaffeineCacheProvider**

```java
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
```

- [ ] **Step 5: 运行测试**

Run: `mvn -q -Dtest=CaffeineCacheTest test`（cwd: `F:\workspace\myutils`）
Expected: 6 个测试全部 PASS。若 `loaderOnlyLoadOnceTest` 失败，说明 `computeIfAbsent` 未走原生单飞，检查是否被 `AbstractCache` 的默认实现覆盖。

- [ ] **Step 6: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/cache/CaffeineCache.java src/main/java/cn/trimdata/iframe/cache/CaffeineCacheProvider.java src/test/java/cn/trimdata/iframe/cache/CaffeineCacheTest.java
git -C F:/workspace/myutils commit -m "feat(cache): 实现 Caffeine 本地缓存"
```

---

### Task 6: LayeredCache（TDD）

**Files:**
- Create: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\cache\LayeredCache.java`
- Test: `F:\workspace\myutils\src\test\java\cn\trimdata\iframe\cache\LayeredCacheTest.java`

- [ ] **Step 1: 写失败测试**

```java
package cn.trimdata.iframe.cache;

import org.junit.Test;

import static org.junit.Assert.*;

public class LayeredCacheTest {

    private static CacheConf conf(String name) {
        CacheConf conf = new CacheConf();
        conf.setName(name);
        conf.setType("caffeine");
        return conf;
    }

    @Test
    public void hitL1WithoutRemoteTest() {
        Cache local = new CaffeineCache(conf("l1"));
        Cache remote = new CaffeineCache(conf("l2"));
        LayeredCache cache = new LayeredCache(conf("layered"), local, remote);
        cache.put("k", "v");
        remote.remove("k");
        assertEquals("v", cache.get("k"));
    }

    @Test
    public void missL1LoadRemoteAndFillTest() {
        Cache local = new CaffeineCache(conf("l1"));
        Cache remote = new CaffeineCache(conf("l2"));
        LayeredCache cache = new LayeredCache(conf("layered"), local, remote);
        remote.put("k", "v");
        assertEquals("v", cache.get("k"));
        remote.remove("k");
        assertEquals("v", cache.get("k"));
    }

    @Test
    public void writeThroughTest() {
        Cache local = new CaffeineCache(conf("l1"));
        Cache remote = new CaffeineCache(conf("l2"));
        LayeredCache cache = new LayeredCache(conf("layered"), local, remote);
        cache.put("k", "v");
        assertEquals("v", remote.get("k"));
        cache.remove("k");
        assertNull(remote.get("k"));
        assertNull(local.get("k"));
    }

    @Test
    public void sizeAndKeysUseRemoteTest() {
        Cache local = new CaffeineCache(conf("l1"));
        Cache remote = new CaffeineCache(conf("l2"));
        LayeredCache cache = new LayeredCache(conf("layered"), local, remote);
        remote.put("onlyRemote", 1);
        assertEquals(1, cache.size());
        assertTrue(cache.keySet().contains("onlyRemote"));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `mvn -q -Dtest=LayeredCacheTest test`（cwd: `F:\workspace\myutils`）
Expected: 编译失败，`LayeredCache` 不存在

- [ ] **Step 3: 实现 LayeredCache**

```java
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
        local.put(key, value, localTtl > 0 ? localTtl : 0);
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
    public <T> T unwrap(Class<T> componentType) {
        return remote.unwrap(componentType);
    }
}
```

- [ ] **Step 4: 运行测试**

Run: `mvn -q -Dtest=LayeredCacheTest test`（cwd: `F:\workspace\myutils`）
Expected: 4 个测试全部 PASS

- [ ] **Step 5: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/cache/LayeredCache.java src/test/java/cn/trimdata/iframe/cache/LayeredCacheTest.java
git -C F:/workspace/myutils commit -m "feat(cache): 实现 L1+L2 两级缓存"
```

---

### Task 7: 重写 CacheFactory（TDD）

**Files:**
- Modify: `F:\workspace\myutils\src\main\java\cn\trimdata\iframe\CacheFactory.java`（整体替换）
- Test: `F:\workspace\myutils\src\test\java\cn\trimdata\iframe\CacheFactoryTest.java`

- [ ] **Step 1: 写失败测试**

```java
package cn.trimdata.iframe;

import cn.trimdata.iframe.cache.Cache;
import org.junit.Test;

import static org.junit.Assert.*;

public class CacheFactoryTest {

    @Test
    public void useReturnsSameInstanceTest() {
        Cache first = CacheFactory.use("factory-t1");
        Cache second = CacheFactory.use("factory-t1");
        assertSame(first, second);
    }

    @Test
    public void defaultTypeIsCaffeineTest() {
        assertEquals(CacheFactory.TYPE_CAFFEINE, CacheFactory.use("factory-t2").getType());
    }

    @Test
    public void memoryTypeIsLocalTest() {
        Cache cache = CacheFactory.use("factory-t3", CacheFactory.TYPE_MEMORY);
        assertEquals(CacheFactory.TYPE_CAFFEINE, cache.getType());
        assertNotNull(cache.unwrap(com.github.benmanes.caffeine.cache.Cache.class));
    }

    @Test
    public void unregisteredTypeThrowsTest() {
        try {
            CacheFactory.use("factory-t4", "redis");
            fail("未注册 redis 时应抛出异常");
        } catch (Exception e) {
            assertTrue(e.getMessage().contains("未注册"));
        }
    }

    @Test
    public void clearReturnsEntryCountTest() {
        Cache cache = CacheFactory.use("factory-t5");
        cache.put("a", 1);
        cache.put("b", 2);
        assertEquals(2, CacheFactory.clear("factory-t5"));
        assertTrue(cache.isEmpty());
    }

    @Test
    public void getCacheMapContainsCacheTest() {
        Cache cache = CacheFactory.use("factory-t6");
        assertSame(cache, CacheFactory.getCacheMap().get("factory-t6"));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `mvn -q -Dtest=CacheFactoryTest test`（cwd: `F:\workspace\myutils`）
Expected: 编译失败（`CacheFactory.use` 返回类型不匹配）

- [ ] **Step 3: 重写 CacheFactory**

```java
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
        if (TYPE_REDIS.equals(conf.getType()) && conf.getLocalTtlMillis() > 0) {
            CacheConf localConf = new CacheConf();
            localConf.setName(name);
            localConf.setType(TYPE_CAFFEINE);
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
        conf.setLocalTtlMillis(toMillis(getVal("myutils.cache." + name + ".local-ttl", null)));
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
```

- [ ] **Step 4: 运行测试**

Run: `mvn -q -Dtest=CacheFactoryTest test`（cwd: `F:\workspace\myutils`）
Expected: 6 个测试全部 PASS

- [ ] **Step 5: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/CacheFactory.java src/test/java/cn/trimdata/iframe/CacheFactoryTest.java
git -C F:/workspace/myutils commit -m "refactor(cache): 重写 CacheFactory，支持可插拔实现"
```

---

### Task 8: 迁移 myutils 调用点

**Files:**
- Modify: `src/main/java/cn/trimdata/iframe/BasicObject.java:42`
- Modify: `src/main/java/cn/trimdata/iframe/DictManager.java:40`
- Modify: `src/main/java/cn/trimdata/iframe/AutoId.java:40`
- Modify: `src/main/java/cn/trimdata/sjzt/BasicSjzt.java:38`

- [ ] **Step 1: BasicObject（锁等不可序列化对象存这里，必须显式本地）**

```java
public static final Cache defaultCache = CacheFactory.use(UtilConst.DEFAULT, CacheFactory.TYPE_MEMORY);
```

导入改为 `import cn.trimdata.iframe.cache.Cache;`，删除未使用的 `com.alibaba.fastjson.JSONObject` 导入（若文件其他地方仍使用则保留）。

- [ ] **Step 2: DictManager**

```java
private static final Cache dictCache = CacheFactory.use("dict", CacheFactory.TYPE_MEMORY);
```

- [ ] **Step 3: AutoId**

```java
private static Cache cache = CacheFactory.use(AutoId.class.getSimpleName(), CacheFactory.TYPE_MEMORY);
```

- [ ] **Step 4: BasicSjzt**

```java
protected static final Cache cache = CacheFactory.use("sjzt", CacheFactory.TYPE_MEMORY);
```

- [ ] **Step 5: 编译并运行已有测试**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

Run: `mvn -q -Dtest=CaffeineCacheTest,CacheFactoryTest,LayeredCacheTest test`（cwd: `F:\workspace\myutils`）
Expected: 全部 PASS

- [ ] **Step 6: 全量编译安装到本地仓库**

Run: `mvn -q -DskipTests install`（cwd: `F:\workspace\myutils`）
Expected: BUILD SUCCESS

- [ ] **Step 7: Commit**

```bash
git -C F:/workspace/myutils add src/main/java/cn/trimdata/iframe/BasicObject.java src/main/java/cn/trimdata/iframe/DictManager.java src/main/java/cn/trimdata/iframe/AutoId.java src/main/java/cn/trimdata/sjzt/BasicSjzt.java
git -C F:/workspace/myutils commit -m "refactor(cache): 迁移 myutils 内的缓存调用点"
```

---

### Task 9: RedisCache + Provider

**Files:**
- Create: `F:\workspace\myutils-spring-boot-starter\src\main\java\cn\trimdata\sjsj\myutils\cache\RedisCache.java`
- Create: `F:\workspace\myutils-spring-boot-starter\src\main\java\cn\trimdata\sjsj\myutils\cache\RedisCacheProvider.java`

- [ ] **Step 1: 实现 RedisCache**

```java
package cn.trimdata.sjsj.myutils.cache;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.cache.AbstractCache;
import cn.trimdata.iframe.cache.Cache;
import cn.trimdata.iframe.cache.CacheConf;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ScanOptions;
import org.springframework.data.redis.core.ValueOperations;
import org.springframework.data.redis.core.Cursor;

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
            return RedisCache.this.getAndRemove(key);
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
```

- [ ] **Step 2: 实现 RedisCacheProvider**

```java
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
```

- [ ] **Step 3: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils-spring-boot-starter`）
Expected: BUILD SUCCESS

- [ ] **Step 4: Commit**

```bash
git -C F:/workspace/myutils-spring-boot-starter add src/main/java/cn/trimdata/sjsj/myutils/cache
git -C F:/workspace/myutils-spring-boot-starter commit -m "feat(cache): 新增 Redis 缓存实现"
```

---

### Task 10: 注册 Redis 实现 + 迁移 starter 调用点

**Files:**
- Modify: `src/main/java/cn/trimdata/sjsj/myutils/MyutilsAutoConfig.java:64-76`
- Modify: `src/main/java/cn/trimdata/sjsj/web/DefaultLjq.java:96,100`
- Modify: `src/main/java/cn/trimdata/sjsj/web/UserManager.java:59,72`
- Modify: `src/main/java/cn/trimdata/sjsj/myutils/MyHandlerInterceptor.java:53`
- Modify: `src/main/java/cn/trimdata/sjsj/ljq/sjgl/CacheLjq.java:34,64,75,83`
- Modify: `src/main/java/cn/trimdata/sjsj/ljq/zyzy/QyzsLjq.java:36`、`QympLjq.java:33`、`PlbdLjq.java:39`

- [ ] **Step 1: MyutilsAutoConfig 注册 Redis 实现**

在 `redisTemplate` 方法中 `new UserManager(redisTemplate);` 之后增加：

```java
CacheFactory.register(new RedisCacheProvider(redisTemplate));
```

新增导入：

```java
import cn.trimdata.iframe.CacheFactory;
import cn.trimdata.sjsj.myutils.cache.RedisCacheProvider;
```

- [ ] **Step 2: DefaultLjq 两个字段改类型**

```java
protected static final Cache sjdxMap = CacheFactory.use(KEY_SJDX, CacheFactory.TYPE_MEMORY);
protected static Cache fieldsCache = CacheFactory.use(KEY_FIELDS, CacheFactory.TYPE_MEMORY);
```

新增 `import cn.trimdata.iframe.cache.Cache;`。

- [ ] **Step 3: UserManager 两个字段改类型**

```java
protected static final Cache authAllCache = CacheFactory.use("authAll", CacheFactory.TYPE_MEMORY);
private static final Cache userCache = CacheFactory.use(LjqInterface.KEY_USER);
```

新增 `import cn.trimdata.iframe.cache.Cache;`。

- [ ] **Step 4: MyHandlerInterceptor**

```java
private static final Cache bfCache = CacheFactory.use("bfCache", CacheFactory.TYPE_MEMORY);
```

新增 `import cn.trimdata.iframe.cache.Cache;`。

- [ ] **Step 5: CacheLjq**

```java
Map<String, Cache> cache = CacheFactory.getCacheMap();
...
Cache hc = CacheFactory.use(ids.getString(0));
```

新增 `import cn.trimdata.iframe.cache.Cache;`，删除不再使用的 `com.alibaba.fastjson.JSONObject` 导入前先确认文件中已无其他用法（`select` 内仍使用 `JSONObject` 组装行数据，需保留导入）。

- [ ] **Step 6: QyzsLjq / QympLjq / PlbdLjq**

```java
public static Cache tjhc = CacheFactory.use("qyzs-tjhc", CacheFactory.TYPE_MEMORY);
public static Cache tjhc = CacheFactory.use("qymp-tjhc", CacheFactory.TYPE_MEMORY);
public static Cache tjhc = CacheFactory.use("plbd-tjhc", CacheFactory.TYPE_MEMORY);
```

各自新增 `import cn.trimdata.iframe.cache.Cache;`。

- [ ] **Step 7: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils-spring-boot-starter`）
Expected: BUILD SUCCESS。若报 `JSONObject` 相关类型不匹配，说明该处调用了 `Cache` 没有的方法，按编译错误逐处改为 `cache.getJSONObject(...)` 等等价写法。

- [ ] **Step 8: Commit**

```bash
git -C F:/workspace/myutils-spring-boot-starter add src/main/java/cn/trimdata/sjsj
git -C F:/workspace/myutils-spring-boot-starter commit -m "refactor(cache): 迁移 starter 缓存调用点并注册 Redis 实现"
```

---

### Task 11: UserManager 两级缓存收敛

**Files:**
- Modify: `src/main/java/cn/trimdata/sjsj/web/UserManager.java`

- [ ] **Step 1: 删除手工续期与本地过期判断**

`getUser` 中删除以下逻辑：

```java
// 删除：本地 dlsj 过期判断
long dlsj = (long) user.get(DLSJ);
if (System.currentTimeMillis() - dlsj > sessionYxq) { ... }
// 删除：手工续期
if (redisTemplate != null) {
    redisTemplate.expire(LjqInterface.KEY_USER + ":" + token, sessionYxq, TimeUnit.MILLISECONDS);
}
// 删除：本地没有回查 Redis 并回填
if (user == null && redisTemplate != null) { ... }
```

保留 `user.set(DLSJ, ...)` 仅用于展示最近访问时间（若页面未使用则一并删除 DLSJ 相关代码）。

- [ ] **Step 2: `addUser` 只写 userCache**

```java
synchronized (userCache) {
    SysQxYhxx oldUser = userCache.getObject(token, SysQxYhxx.class);
    // ... 原有会话数限制逻辑保持不变
    user.setToken(token);
    user.set(DLSJ, System.currentTimeMillis());
    userCache.put(token, user);
    XtxxWebSocket.setUserByToken(token, user);
}
```

删除末尾的 `redisTemplate.opsForValue().set(...)` 双写。

- [ ] **Step 3: 会话统计改用缓存键集合**

`getYhdlhhs` 与 `getYhhhsByIp` 统一改为：

```java
for (String key : userCache.keySet()) {
    SysQxYhxx u = userCache.getObject(key, SysQxYhxx.class);
    if (u == null) {
        continue;
    }
    if (user.getId().equals(u.getId())) {
        count++;
    }
}
```

删除 `redisTemplate.keys("user*")` 分支。

- [ ] **Step 4: 编译**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils-spring-boot-starter`）
Expected: BUILD SUCCESS

- [ ] **Step 5: 手工验证（需 redis 环境）**

配置：

```properties
myutils.cache.user.type=redis
myutils.cache.user.ttl=12h
myutils.cache.user.expire-mode=access
myutils.cache.user.local-ttl=60s
```

验证顺序：
1. 登录成功后 `redis-cli --scan --pattern "myutils:cache:user:*"` 能查到 key。
2. `redis-cli TTL "myutils:cache:user:<token>"` 约等于 12 小时对应的秒数。
3. 携带 token 连续访问两次，第二次 `TTL` 不减小（滑动续期生效）。
4. 重启应用后同一 token 仍可登录（数据来自 Redis）。
5. 缓存管理页能看到 `user` 缓存及条目数。

- [ ] **Step 6: Commit**

```bash
git -C F:/workspace/myutils-spring-boot-starter add src/main/java/cn/trimdata/sjsj/web/UserManager.java
git -C F:/workspace/myutils-spring-boot-starter commit -m "refactor(cache): 用户会话改用统一两级缓存"
```

---

### Task 12: 下游验证与收尾

**Files:**
- Verify: `F:\workspace\myutils-kettle\src\main\java\cn\trimdata\kettle\mytuils\Kettle.java:67`

- [ ] **Step 1: kettle 编译验证**

Run: `mvn -q -DskipTests compile`（cwd: `F:\workspace\myutils-kettle`）
Expected: BUILD SUCCESS。`Map<String, Object> tpMap = CacheFactory.use(...)` 无需改动；若报错则把该行改为 `Cache tpMap = CacheFactory.use("kettleTP", CacheFactory.TYPE_MEMORY);`

- [ ] **Step 2: 回归检查清单**

- 字典功能：打开任意使用字典的页面，确认字典下拉有数据（`DictManager` 正常回源）。
- 数据载体：刷新对象管理页面，确认字段信息正常（`DefaultLjq.fieldsCache`）。
- 自动编号：新增一条业务数据，确认编号生成正常（`AutoId`）。
- 异步互动：触发一次需要等待的互动请求，确认不卡死（`defaultCache` 中的 Lock/Condition）。
- 缓存管理页：列表、键列表、完整值、清空四个动作正常。

- [ ] **Step 3: 发布前确认版本**

`myutils` 与 `myutils-spring-boot-starter` 版本号同步 +1（二进制不兼容），三个仓库同时发布；默认配置下运行行为不变。

---

## 自检记录

- 设计文档 §4.1~§4.4 → Task 2~4；§5.1 → Task 5；§5.2 → Task 9；§5.3 → Task 6；§6 → Task 7；§7 → Task 8、10、11；§9 → 各任务测试步骤与 Task 12 回归清单；§10 → Task 1~12 顺序一致。
- 类型一致性：`Cache.put(String,Object,long)`、`getAndRemove(String)`、`unwrap(Class<T>)`、`json()`、`CacheConf` 字段名在全部任务中保持同名。
- 已知待验证点：Caffeine `policy().expireVariably()` 的单条 TTL 行为由 `CaffeineCacheTest` 覆盖；若该 API 在选定版本不可用，改为在 `TtlExpiry` 中按值内嵌过期时间实现，并相应调整 `MaskedMap`。
