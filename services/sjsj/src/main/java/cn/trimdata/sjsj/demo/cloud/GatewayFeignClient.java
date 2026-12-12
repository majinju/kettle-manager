package cn.trimdata.sjsj.demo.cloud;

import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * 通过 nacos 服务发现调用网关，验证 OpenFeign 链路。
 */
@FeignClient(name = "sjsj-gateway", path = "/gw")
public interface GatewayFeignClient {

    @GetMapping("/ping")
    String ping();
}
