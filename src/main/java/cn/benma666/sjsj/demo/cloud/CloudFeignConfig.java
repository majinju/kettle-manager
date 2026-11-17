package cn.benma666.sjsj.demo.cloud;

import org.springframework.cloud.openfeign.EnableFeignClients;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/**
 * 仅 cloud profile 启用 Feign 客户端扫描，独立运行模式不加载。
 */
@Configuration
@Profile("cloud")
// 扫描范围要覆盖所有 @FeignClient 所在包：
// 之前只写了 cn.benma666.sjsj.cloud，导致 demo.cloud 下的 GatewayFeignClient 不注册，
// 启动时报 No qualifying bean of type 'GatewayFeignClient'
@EnableFeignClients(basePackages = "cn.benma666.sjsj")
public class CloudFeignConfig {
}
