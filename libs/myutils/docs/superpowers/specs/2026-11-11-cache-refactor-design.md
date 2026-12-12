# 缓存工具改造设计（CacheFactory → Cache 接口 + Caffeine/Redis 实现）

- 日期：2026-11-11
- 涉及仓库：`myutils`、`myutils-spring-boot-starter`、`myutils-kettle`（父工程 `my-parent` 仅加依赖版本）
- 状态：待评审

## 1. 背景

现有 [CacheFactory](../../../src/main/java/cn/trimdata/iframe/CacheFactory.java) 用一个静态 `Map<String, JSONObject>` 管理若干命名缓存，`use(key)` 返回 `JSONObject` 供调用方直接当 Map 使用：

- 只有 `memory` 一种实现，实际就是 `HashMap`：无过期、无容量上限、非线程安全（`UserManager`、`DefaultLjq` 里靠 `synchronized` 兜底）。
- `TYPE_REDIS` 声明了但直接抛异常。根因不是 `JSONObject` 不好封装，而是 `myutils` 核心库没有 Spring 依赖，拿不到 `RedisTemplate`。
- Redis 需求真实存在：[UserManager](../../../../myutils-spring-boot-starter/src/main/java/cn/trimdata/sjsj/web/UserManager.java) 已经手工实现了 “JSONObject + RedisTemplate” 的双写与回填。

改造目标（已与使用方确认）：

1. 引入 Caffeine，获得按条目 TTL、容量上限、线程安全，且不丢弃 Caffeine 原生能力。
2. Redis 真正可插拔，核心库保持零 Spring 依赖。
3. 彻底接口化，调用点一次性系统化改完。
4. 收敛 `UserManager` 的手工两级缓存。
5. 删除 fastjson 内存实现（Caffeine 只是一个 jar 依赖，无需再保留两套内存实现），但**保留 fastjson 的取值便捷性**。

## 2. 非目标

- 不接入 Spring Cache 抽象（`CacheManager` / `@Cacheable`）。现有用法是命令式操作（遍历、清空、miss 后手工加载再写回），Spring Cache 抽象不覆盖。
- 不做分布式锁、缓存预热、跨节点失效广播。
- 不改动缓存业务语义（哪个缓存存什么、什么时候清）。

## 3. 总体架构

```
myutils（核心库，零 Spring 依赖）
└─ cn.trimdata.iframe.cache
   ├─ Cache              接口：Map 语义 + 通用缓存语义 + 便捷方法 + 逃生舱
   ├─ CacheConf          单个缓存的配置载体（name/type/ttl/maxSize/expireMode/localTtl）
   ├─ CacheProvider      SPI：type() + create(CacheConf)
   ├─ AbstractCache      Map 方法委托给 data()；承载全部便捷方法
   ├─ CaffeineCache      本地实现 + CaffeineCacheProvider
   └─ LayeredCache       装饰器：L1 本地 Caffeine + L2 任意 Cache（local-ttl>0 时启用）
cn.trimdata.iframe.CacheFactory      门面，位置不变，内部整体重写

myutils-spring-boot-starter（有 Spring / RedisTemplate）
└─ cn.trimdata.sjsj.myutils.cache.RedisCache / RedisCacheProvider
   由 MyutilsAutoConfig 注入 RedisTemplate 后注册进 CacheFactory
```

依赖方向：核心库 → Caffeine（普通 jar）；starter → myutils；核心库不感知 Redis。新增实现只需实现 `CacheProvider` 并 `CacheFactory.register(...)`。

## 4. 接口设计

### 4.1 Cache

`Cache extends Map<String, Object>`，现有 `put/get/remove/keySet/size/clear/containsKey` 写法可直接沿用；`size()` 对 Caffeine 是估算值、对 Redis 是 SCAN 计数，仅用于展示与监控。

```java
package cn.trimdata.iframe.cache;

public interface Cache extends Map<String, Object> {
    String getName();
    String getType();
    CacheConf getConf();

    /** 取不到返回 null，不触发任何加载逻辑 */
    Object getIfPresent(String key);

    /** 单条 TTL 写入；ttlMillis <= 0 表示使用该缓存的默认策略 */
    Object put(String key, Object value, long ttlMillis);

    /** 取出并删除 */
    Object getAndRemove(String key);

    /**
     * 取不到则用 loader 加载并写回；同 key 并发只加载一次（实现尽量保证单飞）
     */
    Object get(String key, java.util.function.Function<String, Object> loader);

    /** 逃生舱：返回底层真实组件，不支持则抛 MyException */
    <T> T unwrap(Class<T> componentType);

    /**
     * 复用的 JSONObject 视图：仅包装同一个 Map，不复制数据；实现类只创建一个实例
     */
    JSONObject json();

    // ---- fastjson 便捷方法（统一委托 json()）----
    JSONObject getJSONObject(String key);
    JSONArray getJSONArray(String key);
    String getString(String key);
    String getString(String key, String defaultValue);
    int getIntValue(String key);
    long getLongValue(String key);
    boolean getBooleanValue(String key);
    BigDecimal getBigDecimal(String key);
    <T> T getObject(String key, Class<T> clazz);
    <T> T getObject(String key, Type type);
    Cache fluentPut(String key, Object value);
    String toJSONString();
    <T> T toJavaObject(Class<T> clazz);
}
```

便捷方法的实现要点：fastjson 的 `JSONObject` 内部仅持有一个 `Map` 引用，`new JSONObject(this)` 不复制数据。因此由 `AbstractCache` **懒加载并复用一个实例**，不用每次调用都新建：

```java
// AbstractCache
private JSONObject jsonView;

@Override
public JSONObject json() {
    return jsonView != null ? jsonView : (jsonView = new JSONObject(this));
}

// Cache 接口
default JSONObject getJSONObject(String key) {
    return json().getJSONObject(key);
}
default <T> T getObject(String key, Class<T> clazz) {
    return json().getObject(key, clazz);
}
```

语义与现有代码逐字一致（含 `JSONObject` ←→ JavaBean 的自动转换），不重复实现 fastjson 的转换逻辑。

### 4.2 CacheConf

```java
public class CacheConf {
    private String  name;            // 缓存名，如 dict、authAll
    private String  type;            // caffeine / redis
    private long    ttlMillis;       // <=0 表示不过期
    private long    maxSize;         // <=0 表示不限制
    private String  expireMode;      // write（默认） / access
    private long    localTtlMillis;  // 仅 redis 生效，>0 时叠加本地 L1
}
```

### 4.3 CacheProvider

```java
public interface CacheProvider {
    String getType();          // 与配置中的 type 对应
    Cache create(CacheConf conf);
}
```

约定：`create` 失败必须抛异常，不做静默降级；同名 `type` 重复注册抛 `MyException`。

### 4.4 AbstractCache

只做三件事，不含任何存储代码：

1. 把 `Map` 的全部方法委托给子类的 `data()`（不能依赖 `AbstractMap` 默认实现，它基于 `entrySet` 遍历，性能不可接受）。
2. 懒加载并复用唯一的 `JSONObject` 视图实例（`json()`）。
3. 实现 4.1 中的全部便捷方法与 `get(key, loader)` 的默认实现（get → 加载 → put，非原子，javadoc 注明）。

子类只实现存储原语与 `unwrap`。`putIfAbsent`、`computeIfAbsent`、`get(key, loader)` 继承自默认实现，但各实现应覆写为原子的底层操作（Caffeine `asMap().putIfAbsent` / `cache.get(k, loader)`，Redis `setIfAbsent`）。

## 5. 实现设计

### 5.1 CaffeineCache

- 构建：

```java
Caffeine<String, Object> builder = Caffeine.newBuilder().recordStats();
if (conf.getMaxSize() > 0) builder.maximumSize(conf.getMaxSize());
// 始终使用自定义 Expiry：既承载默认 TTL，也支持 put(k, v, ttl) 的单条 TTL
builder.expireAfter(new VarExpiry(conf.getTtlMillis(), conf.getExpireMode()));
```

- 单条 TTL：通过 `policy().expireVariably()` 写入；需单测确认 `ttl <= 0` 时不过期。
- `null` 值：Caffeine 禁止 null，内部用私有 `NULL_VALUE` 哨兵，`get / entrySet / values` 出口翻译回 `null`。
- 线程安全：由 Caffeine 保证，天然修掉现有 `HashMap` 共享隐患。
- 覆写 `computeIfAbsent` 为原生 `cache.get(key, loader)`，保留单飞（防击穿）；接口默认实现只做 get→加载→put，javadoc 注明非原子。
- 逃生舱：`unwrap(com.github.benmanes.caffeine.cache.Cache.class)`，调用方可用 `stats() / policy() / invalidateAll()` 等原生能力。

### 5.2 RedisCache（starter 模块）

- 键结构：`myutils:cache:<name>:<key>` 扁平键。**不用 HASH**：Redis 的 hash 过期只能整表过期，无法按条目 TTL，而 `userCache` 这类会话缓存需要按 token 独立过期。
- 序列化：复用 `MyutilsAutoConfig` 中已有的 `RedisTemplate<String, Object>` 配置，与现网数据格式一致。
- 映射：

| Cache 方法 | Redis 操作 |
|---|---|
| `get` / `getIfPresent` | `opsForValue().get(key)`；`expire-mode=access` 时用 `GETEX` 顺带续期 |
| `put(k, v)` | `opsForValue().set(key, v)`，有 TTL 时带过期时间 |
| `put(k, v, ttl)` | `set(key, v, ttl)` |
| `putIfAbsent` | `setIfAbsent` |
| `getAndRemove` | `getAndDelete`（低版本用 get + delete） |
| `remove` | `delete` |
| `keySet` / `size` / `clear` | `SCAN`（禁用 `KEYS`，避免大库阻塞） |
| `put(k, null)` | 等价 `remove(k)`（Redis 不存 null） |

**滑动过期语义**：Redis 的 TTL 只随时间递减，`GET` 不会续期。`expire-mode=access` 时由 `get` 内部刷新 TTL（Redis ≥ 6.2 用 `GETEX`，低版本 `GET + EXPIRE`，必要时用 Lua 保证原子），业务代码不再手工 `expire`；`expire-mode=write` 则是绝对过期，活跃用户到点也会失效。

- 逃生舱：`unwrap(RedisTemplate.class)`、`unwrap(ValueOperations.class)`。
- 运行期 Redis 异常直接上抛，**不静默降级到本地**，避免多节点数据不一致。
- Redis 相关测试单独隔离，不进入核心库单测。

### 5.3 LayeredCache（L1 本地 + L2 Redis）

`local-ttl > 0` 时不再由 `RedisCache` 内部兼职，而是用装饰器组合：

```
LayeredCache(conf)
 ├─ L1: CaffeineCache（expireAfterAccess = localTtlMillis）
 └─ L2: RedisCache
```

- `get`：L1 命中直接返回；L1 miss → L2 取到后回填 L1。`get(key, loader)` 在 L1 上做单飞，避免并发回源。
- `put` / `remove`：写穿，两边同时处理；删除失败先删 L1 再删 L2。
- `keySet` / `size`：以 L2 为准，L1 只做加速。
- `expire-mode=access` 时，L1 用 `expireAfterAccess` 对齐；**但 L1 命中不会访问 Redis，Redis TTL 不会被续期**，因此 `local-ttl` 必须远小于 Redis TTL（建议 60s 对 12h），让 L1 miss 自然触发 Redis 续期。
- 跨节点失效无广播（非目标），陈旧窗口 = `local-ttl`。

这正好对应 `UserManager` 现有的手工写法：以前是手写“本地 miss 查 Redis 回填 + 双写 + 手工续期”，现在全部由 `LayeredCache` 承担，`userCache` 只需配置 `type=redis` + `local-ttl=60s` + `expire-mode=access`。

## 6. 工厂与配置

```java
public class CacheFactory {
    public static final String TYPE_CAFFEINE = "caffeine";
    public static final String TYPE_REDIS    = "redis";
    /** 显式本地内存：注册为 caffeine 的别名，用于锁、Condition 等不可序列化对象 */
    public static final String TYPE_MEMORY   = "memory";

    public static void  register(CacheProvider provider);
    public static Cache use(String name);                 // 按配置（全局默认 + 单缓存覆盖）
    public static Cache use(String name, String type);    // 显式指定实现，不受配置影响
    public static Map<String, Cache> getCacheMap();       // 只读视图，供管理页
    public static int   clear(String name);               // 返回清理前的条目数
    public static void  clear();                          // 清空全部缓存
}
```

`use(name)` 与 `use(name, type)` 的分工：前者完全由配置决定，配置可以把某个缓存切到 redis；后者是硬覆盖，用于“这里必须本地内存”的场景（`defaultCache` 存 `Lock`/`Condition`），即使全局配置改成 redis 也不会被带偏。

配置项（缺省值刻意与现状等价，升级不改变运行行为）：

| 配置键 | 默认 | 说明 |
|---|---|---|
| `myutils.cache.type` | `caffeine` | 全局默认实现 |
| `myutils.cache.<name>.type` | 继承全局 | 单缓存指定 `caffeine` / `memory` / `redis` |
| `myutils.cache.<name>.ttl` | 不设 | 支持 `30m` / `1h` / `60s`，复用 `DateUtil.scSjStrToLong` |
| `myutils.cache.<name>.max-size` | 不设 | Caffeine `maximumSize` |
| `myutils.cache.<name>.expire-mode` | `write` | `write`（绝对过期） / `access`（滑动续期，会话类用这个） |
| `myutils.cache.<name>.local-ttl` | 不设 | 仅 Redis 生效，>0 时组合出 `LayeredCache`（本地 L1） |

推荐配置（会话缓存，滑动过期）：

```properties
myutils.cache.type=redis
myutils.cache.user.type=redis
myutils.cache.user.ttl=12h
myutils.cache.user.expire-mode=access
myutils.cache.user.local-ttl=60s
```

配置读取约束：

- `BasicObject.defaultCache` 在类加载早期初始化，此时 `Conf` 可能尚未 `defaultInit`（`getConfig()` 会抛异常）。因此配置读取必须 `try/catch Throwable` 回落默认值，且绝不能触发 `Db` / `DictManager` 查询。
- 内存实现默认 `ttl` 与 `max-size` 均不设置，即“永不过期、不限量”，与现状一致；能力靠显式配置开启。
- `setCacheMap()` 无任何调用方，删除。

## 7. 兼容性与迁移清单

### A 类：零改动

| 文件 | 说明 |
|---|---|
| `myutils-kettle` Kettle.java | `Map<String,Object> tpMap = CacheFactory.use(...)`，`Cache` 即 `Map` |
| starter SjztLjq.java | 内联 `use("sjzt").remove/containsKey` |
| starter SjdxLjq.java | 仅 `CacheFactory.clear(KEY)` |

### B 类：只改声明类型（`JSONObject` → `Cache`，方法体不动）

| 文件 | 字段/方法 |
|---|---|
| myutils BasicObject.java | `defaultCache` |
| myutils DictManager.java | `dictCache` |
| myutils AutoId.java | `cache` |
| myutils BasicSjzt.java | `cache`（`TYPE_MEMORY` 保留可用） |
| starter UserManager.java | `authAllCache`、`userCache` |
| starter DefaultLjq.java | `sjdxMap`、`fieldsCache` |
| starter MyHandlerInterceptor.java | `bfCache` |
| starter QyzsLjq / QympLjq / PlbdLjq | `tjhc` |
| starter CacheLjq.java | `Map<String,JSONObject>` → `Map<String,Cache>`；4 处 `JSONObject hc` → `Cache hc` |

### C 类：行为约束与遗留整理

1. **`defaultCache` 硬约束**：`DefaultLjq` 把 `Lock` / `Condition` / 异步结果放进 `defaultCache` 做跨线程等待。因此 `defaultCache` 必须用 `CacheFactory.use(name, CacheFactory.TYPE_MEMORY)` 显式声明本地实现，且**不得配置 TTL 与 max-size**；该约束写入配置注释与文档。硬覆盖的好处是即使全局默认被配成 redis，也不会把锁写进 Redis。
2. `AutoId`、`DictManager` 属于“全局唯一/权威数据”语义，默认不得配置 max-size 与 TTL，避免被驱逐或过期后无法重建。
3. `UserManager` 收敛（本次一并实施，单独 commit）：
   - `userCache` 配 `type=redis` + `local-ttl=60s` + `expire-mode=access`，由 `LayeredCache` 承担现有手工逻辑；会话语义保持“活跃即续期”。
   - 删除 `redisTemplate.expire(...)` 手工续期：滑动续期改由 `RedisCache.get` 的 `GETEX` 完成。
   - 删除 `dlsj` 时间戳手工判断与过期 remove：本地过期交给 L1 的 `expireAfterAccess`。
   - `addUser` 的双写改为单次写 `userCache`；`getUser` 里“本地没有则回查 Redis 并回填”的代码删除，由 L1 自动回源回填。
   - `getYhdlhhs` / `getYhhhsByIp` 中写死的 `redisTemplate.keys("user*")` 改为 `userCache.keySet()`，前缀由 RedisCache 统一管理。
   - `authAllCache` 保持本地 Caffeine（每节点独立加载）。
   - 注意：L1 生效后命中不再访问 Redis，因此 `local-ttl`（60s）必须远小于会话 TTL（12h），否则 Redis 侧会误过期。

### 破坏性变更

- `CacheFactory.use(...)` 返回类型由 `JSONObject` 变为 `Cache`，二进制不兼容：`myutils` 需升小版本，三个仓库同步发版。
- `CacheFactory.setCacheMap(...)` 删除。
- 外部若对 `use(...)` 结果做 `instanceof JSONObject` 或强转将编译/运行失败（当前工作区内未发现此类用法）。

## 8. 风险与对策

| 风险 | 对策 |
|---|---|
| 默认开启 TTL/容量导致权威缓存丢失 | 默认全不设置，能力靠配置显式开启 |
| `defaultCache` 配成 Redis 或设了 TTL，导致锁丢失、请求卡死 | 代码层面禁止（见 C-1），配置文档加红字约束 |
| Caffeine `size()` 为估算值，含未清理的过期项 | 管理页仅作展示；需要精确统计时用 `unwrap(Cache).stats()` |
| Redis `keys()` 大库阻塞 | 一律用 SCAN |
| 配置在静态初始化期不可用 | 配置读取 try/catch 回落默认值，不触发 DB |
| `Cache` 与 Spring `org.springframework.cache.Cache` 同名 | 出现同文件冲突时使用全限定名；当前代码无 Spring Cache 引用 |

## 9. 测试策略

- 核心库单测：
  - 默认 TTL 到期后取不到值；`put(k, v, ttl)` 单条 TTL 生效；`ttl <= 0` 不过期。
  - `max-size` 触发驱逐。
  - `null` 值可写入并读回 `null`。
  - `getObject(key, Class)` / `getJSONObject` 转换正确。
  - `fluentPut`、`toJSONString`、`clear` 返回值、`unwrap` 异常信息、`json()` 复用同一实例。
  - 并发 put/get 不丢数据、`computeIfAbsent` 与 `get(key, loader)` 只加载一次。
- `LayeredCache` 单测（用假 L2 或嵌入式 Redis）：L1 命中不回源、L1 miss 回源并回填、写穿、删除双删、L1 过期后重新回源。
- starter 集成测试：Redis key 前缀、`expire-mode=access` 下读取会续期（`TTL` 变大）、`write` 下不续期、`keySet`、管理页四个动作（列表 / 键列表 / 清空 / 按 key 取值）。
- `UserManager` 回归：登录写入后可从 Redis 取到、活跃访问会续期、超过会话 TTL 后失效、L1 命中不回源、多节点会话统计（`getYhdlhhs`）正常。
- 回归重点：字典加载（`DictManager`）、数据载体元数据（`DefaultLjq`）、自动编号（`AutoId`）、异步互动（`Lock`/`Condition` 场景）。

## 10. 实施顺序

1. `my-parent`：`dependencyManagement` 增加 Caffeine（版本显式声明，不依赖 BOM 漂移）。
2. `myutils`：新增 `cn.trimdata.iframe.cache` 包、重写 `CacheFactory`、改 4 处调用点、补单测、发版。
3. `myutils-spring-boot-starter`：新增 `RedisCache` / `RedisCacheProvider` 并在 `MyutilsAutoConfig` 注册、改 8 处调用点、验证管理页。
4. `myutils-spring-boot-starter`：`UserManager` 两级缓存收敛（独立 commit），会话语义保持 `access` 滑动续期。
5. `myutils-kettle`：编译验证（预期零改动）。
6. 按环境为业务缓存开启 TTL / max-size（默认配置下行为不变）。

## 11. 旧新 API 对照

| 旧 | 新 |
|---|---|
| `JSONObject c = CacheFactory.use("dict")` | `Cache c = CacheFactory.use("dict")` |
| `CacheFactory.use(k, TYPE_MEMORY)` | 保留，语义明确为“强制本地内存”，不受配置影响 |
| `c.getJSONObject(k)` | 不变 |
| `c.getObject(k, Clazz.class)` | 不变 |
| `CacheFactory.getCacheMap()` → `Map<String,JSONObject>` | → `Map<String,Cache>`（只读视图） |
| `CacheFactory.clear(k)` | 不变，返回清理前条目数 |
| `CacheFactory.setCacheMap(m)` | 已删除 |
