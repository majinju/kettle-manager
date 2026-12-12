package cn.trimdata.iframe.cache;

import com.alibaba.fastjson2.JSONObject;
import com.github.benmanes.caffeine.cache.Ticker;
import org.junit.jupiter.api.Test;

import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.fail;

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
        Cache cache = new CaffeineCache(conf("t1", 80, 0));
        cache.put("k", "v");
        assertEquals("v", cache.get("k"));
        Thread.sleep(200);
        assertNull(cache.get("k"));
    }

    @Test
    public void maxSizeTest() {
        Cache cache = new CaffeineCache(conf("t2", 0, 2));
        cache.put("a", 1);
        cache.put("b", 2);
        cache.put("c", 3);
        cache.unwrap(com.github.benmanes.caffeine.cache.Cache.class).cleanUp();
        assertTrue(cache.size() <= 2);
    }

    @Test
    public void nullValueTest() {
        Cache cache = new CaffeineCache(conf("t3", 0, 0));
        cache.put("k", null);
        assertTrue(cache.containsKey("k"));
        assertNull(cache.get("k"));
        assertNull(cache.getJSONObject("k"));
    }

    @Test
    public void jsonConvenienceTest() {
        Cache cache = new CaffeineCache(conf("t4", 0, 0));
        JSONObject value = new JSONObject();
        value.put("mc", "名称");
        cache.put("k", value);
        assertEquals("名称", cache.getJSONObject("k").getString("mc"));
        assertEquals("名称", cache.getObject("k", JSONObject.class).getString("mc"));
        assertSame(cache.json(), cache.json());
        //视图为实时视图，后续写入可立即读到
        cache.put("k2", value);
        assertEquals("名称", cache.json().getJSONObject("k2").getString("mc"));
        //通过视图写入同样作用于缓存
        cache.json().put("k3", value);
        assertEquals("名称", cache.getJSONObject("k3").getString("mc"));
    }

    @Test
    public void jsonConvenienceAfterMissTest() {
        Cache cache = new CaffeineCache(conf("t4b", 0, 0));
        // 先读取一次不存在的key，再写入，验证后续读取能看到新值
        assertNull(cache.getJSONObject("k"));
        JSONObject value = new JSONObject();
        value.put("mc", "名称");
        cache.put("k", value);
        assertEquals("名称", cache.getJSONObject("k").getString("mc"));
    }

    @Test
    public void loaderOnlyLoadOnceTest() throws Exception {
        Cache cache = new CaffeineCache(conf("t5", 0, 0));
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
    public void perKeyTtlTest() throws Exception {
        Cache cache = new CaffeineCache(conf("t7", 0, 0));
        cache.put("k", "v", 80);
        assertEquals("v", cache.get("k"));
        Thread.sleep(200);
        assertNull(cache.get("k"));
    }

    @Test
    public void touchExtendsTtlTest() {
        AtomicLong now = new AtomicLong();
        Ticker ticker = now::get;
        Cache cache = new CaffeineCache(conf("t8", 0, 0), ticker);
        cache.put("k", "v", 150);
        now.addAndGet(TimeUnit.MILLISECONDS.toNanos(100));
        cache.touch("k", 300);
        now.addAndGet(TimeUnit.MILLISECONDS.toNanos(120));
        assertEquals("v", cache.get("k"));
    }

    @Test
    public void unwrapTest() {
        CaffeineCache cache = new CaffeineCache(conf("t6", 0, 0));
        assertNotNull(cache.unwrap(com.github.benmanes.caffeine.cache.Cache.class));
        try {
            cache.unwrap(String.class);
            fail("应当抛出异常");
        } catch (Exception e) {
            assertTrue(e.getMessage().contains("不支持"));
        }
    }
}
