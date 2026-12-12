package cn.trimdata.iframe;

import cn.trimdata.iframe.cache.Cache;
import cn.trimdata.iframe.cache.CacheConf;
import cn.trimdata.iframe.cache.CacheProvider;
import cn.trimdata.iframe.cache.CaffeineCache;
import cn.trimdata.iframe.cache.LayeredCache;
import org.junit.Test;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertSame;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

public class CacheFactoryTest {

    /**
     * 模拟远程实现，用于验证本地L1的默认装配
     */
    public static class StubRemoteProvider implements CacheProvider {
        @Override
        public String getType() {
            return "stub-remote";
        }

        @Override
        public Cache create(CacheConf conf) {
            return new CaffeineCache(conf);
        }
    }

    @Test
    public void remoteTypeGetsLocalL1ByDefaultTest() {
        CacheFactory.register(new StubRemoteProvider());
        Cache cache = CacheFactory.use("factory-t7", "stub-remote");
        assertTrue(cache instanceof LayeredCache);
        cache.put("k", "v");
        assertEquals("v", cache.get("k"));
    }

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
