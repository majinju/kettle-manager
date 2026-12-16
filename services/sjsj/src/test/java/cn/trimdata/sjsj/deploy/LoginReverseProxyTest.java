package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.net.URI;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 登录反向代理专项（#45 my 环境「无法登录」根因回归）。
 *
 * <h2>历史 bug</h2>
 * 宝塔 nginx 2000 的 location 把前端 {@code /sjsj-ht} 错误 rewrite 成 {@code /sjds-ht}，
 * 而后端 context-path 一直是 {@code /sjsj-ht}，导致登录初始化与验证码返回 404，弹「网络请求异常」。
 * 前端实际同时使用两个前缀：初始化用 {@code /sjsj-ht}、登录提交用 {@code /sjds-ht}，
 * 两者都必须经 nginx 正确转发到后端（{@code /sjds-ht} 需反向 rewrite 回 {@code /sjsj-ht}）。
 *
 * <h2>为何单列本类</h2>
 * {@link AuthTest#L01_captchaEndpoint} 与 {@link DeploySmokeTest#externalEntrypointAcceptsPost}
 * 曾放过 401/405，漏检了本次 404；本类对两个 context 一律严格断言 HTTP 200，
 * 并校验返回体无后端异常关键字（等价于检查弹窗内容）。
 *
 * <h2>用例清单</h2>
 * <ul>
 * <li>RP01_captchaEndpointStrict — 两个 context 前缀验证码端点均 200 且图片非空。</li>
 * <li>RP02_loginInitStrict — 两个 context 前缀 POST /default 均返回 200 且无后端异常关键字。</li>
 * <li>RP03_loginSuccessViaFrontEntrypoint — 经外网入口真实登录拿到 token。</li>
 * </ul>
 *
 * <p>运行参数：-Dsjsj.test.front-url=https://trimdata.cn:2000 -Dsjsj.test.user=sys -Dsjsj.test.password=xxx</p>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class LoginReverseProxyTest extends BaseSmokeTest {

    @ParameterizedTest(name = "验证码 context={0} 必须 200")
    @ValueSource(strings = {"/sjsj-ht", "/sjds-ht"})
    @Order(1)
    void RP01_captchaEndpointStrict(String context) throws Exception {
        Assumptions.assumeTrue(!FRONT_URL.isBlank(), "未配置 sjsj.test.front-url，跳过反代回归");
        String url = FRONT_URL.replaceFirst("/+$", "") + context
                + "/default/SYS_QX_YHXX_MRDL/scyzm?t=" + System.currentTimeMillis();
        HttpRequest req = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(15)).GET().build();
        HttpResponse<byte[]> r = client.send(req, HttpResponse.BodyHandlers.ofByteArray());
        assertEquals(200, r.statusCode(),
                "验证码端点 " + url + " HTTP " + r.statusCode() + "（404=nginx rewrite 方向错/缺反代）");
        assertTrue(r.body().length > 100, "验证码图片过小：" + r.body().length);
    }

    @ParameterizedTest(name = "登录初始化 context={0} 必须 200")
    @ValueSource(strings = {"/sjsj-ht", "/sjds-ht"})
    @Order(2)
    void RP02_loginInitStrict(String context) throws Exception {
        Assumptions.assumeTrue(!FRONT_URL.isBlank(), "未配置 sjsj.test.front-url，跳过反代回归");
        String url = FRONT_URL.replaceFirst("/+$", "") + context + "/default";
        Map<String, Object> b = new LinkedHashMap<>();
        b.put("sjdx", Map.of("dxdm", "SYS_QX_QTQX"));
        b.put("sys", Map.of("cllx", "getTreeCN"));
        b.put("yobj", Map.of("treeModel", "cds"));
        HttpRequest req = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(MAPPER.writeValueAsString(b)))
                .build();
        HttpResponse<String> r = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertEquals(200, r.statusCode(),
                "登录初始化 " + url + " HTTP " + r.statusCode() + " body=" + r.body());
        ok(MAPPER.readTree(r.body()), "登录初始化 " + context);
    }

    @Test
    @Order(3)
    void RP03_loginSuccessViaFrontEntrypoint() throws Exception {
        Assumptions.assumeTrue(!FRONT_URL.isBlank(), "未配置 sjsj.test.front-url，跳过反代回归");
        // 基类已登录则复用，避免多测试类重复登录触发"该ip同时在线会话数超过系统限制"
        if (token == null || token.isBlank()) {
            JsonNode result = login();
            assertTrue(result.path("status").asBoolean(false), "外网入口登录失败：" + result.path("msg").asText());
        }
        assertFalse(token.isBlank(), "外网入口登录未返回 token");
    }
}
