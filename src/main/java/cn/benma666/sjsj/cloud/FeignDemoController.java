package cn.benma666.sjsj.cloud;

import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;

/**
 * Feign 调用示例，仅 cloud profile 生效。
 */
@RestController
@RequestMapping("/custom/feign")
@Profile("cloud")
public class FeignDemoController {

    @Resource
    private GatewayFeignClient gatewayFeignClient;

    @GetMapping("/ping")
    public String ping() {
        return gatewayFeignClient.ping();
    }
}
