package cn.trimdata.iframe.cache;

import org.junit.Test;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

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
