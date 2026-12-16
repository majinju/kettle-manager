package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import java.net.URI;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 登录/登出/错误密码/验证码专项测试。
 *
 * <h2>用例清单</h2>
 * <ul>
 * <li>L01_captchaEndpoint — 验证码端点可达（200/401 任一可接受，200 时 body 需有尺寸）。</li>
 * <li>L02_loginSuccess — 正确账密登录，断言 status=true、token 非空。</li>
 * <li>L03_wrongPasswordRejected — 错误密码登录，断言 status=false、token 为空。</li>
 * <li>L04_logout — 退出登录（需先成功登录）。</li>
 * </ul>
 *
 * <p>继承 BaseSmokeTest，共享 HttpClient/token/post/ok/body 等基础设施。</p>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class AuthTest extends BaseSmokeTest {

    @Test
    @Order(1)
    void L01_captchaEndpoint() throws Exception {
        HttpRequest req = HttpRequest.newBuilder(
                URI.create(BASE_URL + "/default/SYS_QX_YHXX_MRDL/scyzm?t=" + System.currentTimeMillis()))
                .timeout(Duration.ofSeconds(15))
                .GET()
                .build();
        HttpResponse<byte[]> r = client.send(req, HttpResponse.BodyHandlers.ofByteArray());
        assertTrue(r.statusCode() == 200 || r.statusCode() == 401,
                "验证码端点 HTTP " + r.statusCode());
        if (r.statusCode() == 200) {
            assertTrue(r.body().length > 100, "验证码图片过小：" + r.body().length);
        }
    }

    @Test
    @Order(2)
    void L02_loginSuccess() throws Exception {
        // 基类 baseSetUp 已登录（token 非空）时直接复用，避免重复登录触发会话数限制
        if (token == null || token.isBlank()) login();
        assertFalse(token.isBlank(), "登录未返回 token");
    }

    @Test
    @Order(3)
    void L03_wrongPasswordRejected() throws Exception {
        Map<String, Object> b = new LinkedHashMap<>();
        b.put("sjdx", Map.of("dxdm", "SYS_QX_YHXX_MRDL"));
        b.put("sys", Map.of("cllx", "yhdl"));
        b.put("yobj", Map.of(
                "yhdm", USER,
                "yhmm", "wrong-password-xyz",
                "yzm", CAPTCHA,
                "model", "details"));
        JsonNode j = post(b, null);
        assertFalse(j.path("status").asBoolean(false), "错误密码竟然登录成功");
        assertTrue(j.path("data").path("sys").path("token").asText("").isBlank(),
                "错误密码返回了 token");
    }

    @Test
    @Order(4)
    void L04_logout() throws Exception {
        requireLogin();
        JsonNode j = post(body("SYS_QX_YHXX_MRDL", "yhtc"), token);
        ok(j, "退出登录");
        assertTrue(j.path("status").asBoolean(false), "退出登录未返回 status=true");
    }
}
