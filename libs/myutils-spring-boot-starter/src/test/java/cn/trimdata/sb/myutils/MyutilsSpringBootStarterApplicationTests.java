package cn.trimdata.sb.myutils;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.SpringBootConfiguration;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;

import static org.junit.jupiter.api.Assertions.assertNotNull;

/**
 * Spring Boot 上下文冒烟测试。
 *
 * <p>本模块是 starter，自身不携带数据库、Redis 等运行环境，
 * 因此这里只加载 Spring Boot 基础自动配置，并排除需要外部数据源的自动配置，
 * 用于保证模块的 Spring 上下文能够正常启动。</p>
 */
@SpringBootTest(
        classes = MyutilsSpringBootStarterApplicationTests.TestApplication.class,
        webEnvironment = SpringBootTest.WebEnvironment.NONE,
        properties = {
                "spring.autoconfigure.exclude=cn.trimdata.sjsj.myutils.MyutilsAutoConfig,"
                        + "cn.trimdata.sjsj.myutils.WebConfigurer,"
                        + "org.springframework.boot.autoconfigure.jdbc.DataSourceAutoConfiguration,"
                        + "com.alibaba.druid.spring.boot.autoconfigure.DruidDataSourceAutoConfigure,"
                        + "io.seata.spring.boot.autoconfigure.SeataAutoConfiguration",
                "spring.main.banner-mode=off",
                // 本模块本地测试不接 Nacos / Seata 等外部中间件，关闭相关自动配置
                "spring.cloud.nacos.config.import-check.enabled=false",
                "spring.cloud.nacos.config.enabled=false",
                "spring.cloud.nacos.discovery.enabled=false",
                "spring.cloud.sentinel.enabled=false",
                "seata.enabled=false",
                "spring.boot.admin.client.enabled=false"
        })
class MyutilsSpringBootStarterApplicationTests {

    @SpringBootConfiguration
    @EnableAutoConfiguration
    static class TestApplication {
    }

    @Autowired
    private ApplicationContext applicationContext;

    @Test
    void contextLoads() {
        assertNotNull(applicationContext, "Spring 上下文应能正常启动");
    }
}
