package cn.trimdata.sjsj;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest(properties = {
		// 本地 MOCK Web 环境没有 jakarta.websocket.server.ServerContainer，关闭 websocket 端点导出
		"benma666.web-socket-enabled=false"
})
class SjsjApplicationTests {

	@Test
	void contextLoads() {
	}

}
