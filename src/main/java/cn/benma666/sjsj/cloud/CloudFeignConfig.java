package cn.benma666.sjsj.cloud;

import org.springframework.cloud.openfeign.EnableFeignClients;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/**
 * 仅 cloud profile 启用 Feign 客户端扫描，独立运行模式不加载。
 */
@Configuration
@Profile("cloud")
@EnableFeignClients(basePackages = "cn.benma666.sjsj.cloud")
public class CloudFeignConfig {
}
