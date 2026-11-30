package cn.trimdata.sb.myutils;

import cn.trimdata.sjsj.myutils.ThreadPool;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 线程池测试。
 */
@DisplayName("线程池")
class ThreadPoolTest {

    @BeforeEach
    void setUp() {
        ThreadPool config = new ThreadPool();
        config.setCorePoolSize(1);
        config.setMaxPoolSize(2);
        config.setKeepAliveSeconds(1);
        config.setQueueCapacity(10);
        config.setThreadNamePrefix("test-pool");
    }

    @Test
    @DisplayName("创建线程池并执行任务")
    void runTask() throws InterruptedException {
        ThreadPool pool = ThreadPool.use("ut-pool");
        CountDownLatch latch = new CountDownLatch(1);
        AtomicReference<String> threadName = new AtomicReference<>();

        pool.run(() -> {
            threadName.set(Thread.currentThread().getName());
            latch.countDown();
        });

        assertTrue(latch.await(10, TimeUnit.SECONDS), "任务应在超时前执行完成");
        assertNotNull(threadName.get());
        assertTrue(threadName.get().startsWith("ut-pool-"), "线程名称应使用指定前缀");
        assertEquals(0, pool.getQueueSize());
    }
}
