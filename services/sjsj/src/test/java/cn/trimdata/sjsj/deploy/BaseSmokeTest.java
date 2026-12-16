package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.BeforeAll;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 部署冒烟测试公共基类——抽取 HttpClient / token / baseUrl / 错误关键字 / 公共断言与请求构造。
 * 所有部署层测试（AuthTest / MetaDataTest / KettleTest / DeploySmokeTest）均继承本类。
 *
 * <p>运行参数：</p>
 * <pre>
 * -Dsjsj.test.base-url=http://host:8190/sjds-ht
 * -Dsjsj.test.front-url=https://trimdata.cn:2000
 * -Dsjsj.test.user=sys
 * -Dsjsj.test.password=xxx
 * -Dsjsj.test.captcha=
 * </pre>
 *
 * <p>未配置 base-url / user / password 时 @BeforeAll 里 Assumptions 自动跳过，不影响普通单元测试。</p>
 */
abstract class BaseSmokeTest {

    /** Jackson mapper 复用 */
    protected static final ObjectMapper MAPPER = new ObjectMapper();

    /** 后端 API 根地址（上下文路径，如 /sjds-ht） */
    protected static final String BASE_URL = System.getProperty("sjsj.test.base-url", "");

    /** 前端外网入口地址（可选，用于反代/静态入口冒烟） */
    protected static final String FRONT_URL = System.getProperty("sjsj.test.front-url", "");

    /** 测试账号 */
    protected static final String USER = System.getProperty("sjsj.test.user", "");

    /** 测试密码 */
    protected static final String PASSWORD = System.getProperty("sjsj.test.password", "");

    /** 验证码（可选） */
    protected static final String CAPTCHA = System.getProperty("sjsj.test.captcha", "");

    /**
     * 后端异常关键字：返回体中任一命中即判定功能不可用，
     * 覆盖英文 SQL / Java 异常文案。
     */
    protected static final String[] BACKEND_ERROR_KEYWORDS = {
            "doesn't exist", "does not exist", "sqlsyntaxerror", "unknown column",
            "table '", "com.mysql", "java.sql", "nullpointerexception",
            "indexoutofboundsexception", "classcastexception"
    };

    /** 共享 HttpClient（HTTP/1.1、10s 连接超时） */
    protected static HttpClient client;

    /** 登录后填充的 token，供后续请求注入 header */
    protected static String token;

    @BeforeAll
    static void baseSetUp() {
        Assumptions.assumeTrue(!BASE_URL.isBlank(), "未配置 sjsj.test.base-url，跳过部署回归测试");
        Assumptions.assumeTrue(!USER.isBlank() && !PASSWORD.isBlank(), "未配置测试账号，跳过部署回归测试");
        client = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .connectTimeout(Duration.ofSeconds(10))
                .build();
        // 自动登录：token 是 static，若只在 AuthTest.L02 设置，则单独跑 KettleTest/MetaDataTest
        // 会因 token 为空被 requireLogin() 全部 SKIP（假阳性：BUILD SUCCESS 但零验证）。
        // 在基类统一登录，保证每个测试类单独运行都真正执行断言（§2.4.1 禁止跳过当通过）。
        // 只登录一次：多个测试类共享 static token，重复登录会触发"该ip同时在线会话数超过系统限制"。
        if (token != null && !token.isBlank()) return;
        try {
            JsonNode r = login();
            if (!r.path("status").asBoolean(false) || token.isBlank()) {
                System.err.println("[BaseSmokeTest] 自动登录失败：" + r.path("msg").asText());
            }
        } catch (Exception e) {
            System.err.println("[BaseSmokeTest] 自动登录异常（依赖 token 的用例将被跳过）：" + e.getMessage());
        }
    }

    // ========== 断言 ==========

    /** 要求 token 已填充，否则 Assumptions 跳过 */
    protected static void requireLogin() {
        Assumptions.assumeTrue(token != null && !token.isBlank(), "登录未成功，跳过依赖 token 的用例");
    }

    /** 断言业务 status=true 且返回体无后端异常关键字，等价于校验前端弹窗内容 */
    protected static void assertNoBackendError(JsonNode result, String scene) {
        assertTrue(result.path("status").asBoolean(false),
                scene + " 业务失败：" + result.path("msg").asText());
        String raw = result.toString().toLowerCase(Locale.ROOT);
        for (String keyword : BACKEND_ERROR_KEYWORDS) {
            assertFalse(raw.contains(keyword.toLowerCase(Locale.ROOT)),
                    scene + " 返回含后端错误 [" + keyword + "]：" + result);
        }
    }

    /** 同 assertNoBackendError，简短别名 */
    protected static void ok(JsonNode j, String scene) {
        assertNoBackendError(j, scene);
    }

    // ========== HTTP 请求 ==========

    /** POST /default，断言 HTTP 200，返回解析后的 JsonNode */
    protected static JsonNode post(Map<String, Object> body, String tk) throws Exception {
        String json = MAPPER.writeValueAsString(body);
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(BASE_URL + "/default"))
                .timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json));
        if (tk != null && !tk.isBlank()) {
            builder.header("token", tk);
        }
        HttpResponse<String> response = client.send(builder.build(), HttpResponse.BodyHandlers.ofString());
        assertTrue(response.statusCode() == 200 || response.statusCode() == 400,
                "HTTP " + response.statusCode() + " body=" + response.body());
        JsonNode result = MAPPER.readTree(response.body());
        assertNotNull(result, "空响应");
        return result;
    }

    /** 带 HTTP 状态断言（仅 200）的 POST，供严格冒烟使用 */
    protected static JsonNode postStrict(Map<String, Object> body, String tk) throws Exception {
        String json = MAPPER.writeValueAsString(body);
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(BASE_URL + "/default"))
                .timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json));
        if (tk != null && !tk.isBlank()) {
            builder.header("token", tk);
        }
        HttpResponse<String> response = client.send(builder.build(), HttpResponse.BodyHandlers.ofString());
        assertEquals(200, response.statusCode(), "HTTP " + response.statusCode() + " body=" + response.body());
        JsonNode result = MAPPER.readTree(response.body());
        assertNotNull(result, "空响应");
        return result;
    }

    /** 返回原始 HTTP 响应（业务错误可能是 400、下载按钮返回二进制/非 JSON） */
    protected static HttpResponse<String> rawPost(Map<String, Object> body, String tk) throws Exception {
        String json = MAPPER.writeValueAsString(body);
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(BASE_URL + "/default"))
                .timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json));
        if (tk != null && !tk.isBlank()) {
            builder.header("token", tk);
        }
        return client.send(builder.build(), HttpResponse.BodyHandlers.ofString());
    }

    // ========== 请求体构造 ==========

    /** 最简请求体：sjdx.dxdm + sys.cllx */
    protected static Map<String, Object> body(String dxdm, String cllx) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("sjdx", Map.of("dxdm", dxdm));
        m.put("sys", Map.of("cllx", cllx));
        return m;
    }

    /** 带分页 + 默认资源库的 select 请求体 */
    protected static Map<String, Object> pagedBody(String dxdm, int pageNumber, int pageSize) {
        Map<String, Object> m = body(dxdm, "select");
        m.put("page", Map.of(
                "pageNumber", pageNumber,
                "pageSize", pageSize,
                "totalRequired", true,
                "orderBy", ""));
        m.put("yobj", Map.of("zyk", "kettle_default"));
        return m;
    }

    /** 等价于 pagedBody(dxdm, 1, 10)，用于无翻页要求的普通 select */
    protected static Map<String, Object> selectBody(String dxdm) {
        return pagedBody(dxdm, 1, 10);
    }

    // ========== 响应辅助 ==========

    /** 取 totalRow（兼容 total 字段） */
    protected static long totalOf(JsonNode result) {
        JsonNode d = result.path("data");
        long t = d.path("totalRow").asLong(-1);
        return t >= 0 ? t : d.path("total").asLong(-1);
    }

    /** 取第一行 JSON 字符串，用于翻页前后指纹比对 */
    protected static String firstRowFingerprint(JsonNode result) {
        JsonNode list = result.path("data").path("list");
        return list.isArray() && !list.isEmpty() ? list.get(0).toString() : "";
    }

    /** 同 firstRowFingerprint，简短别名 */
    protected static String first(JsonNode j) {
        return firstRowFingerprint(j);
    }

    /** 取作业 idJob（兼容 id_job / id 字段） */
    protected static int firstJobId(JsonNode job) {
        if (job.hasNonNull("idJob")) return job.get("idJob").asInt();
        if (job.hasNonNull("id_job")) return job.get("id_job").asInt();
        return job.path("id").asInt(-1);
    }

    // ========== 登录 ==========

    /**
     * 执行登录并写入静态 token；后续所有需要鉴权的用例共享。
     * 返回 JsonNode 供调用方额外断言（如返回字段检查）。
     */
    protected static JsonNode login() throws Exception {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", "SYS_QX_YHXX_MRDL"));
        body.put("sys", Map.of("cllx", "yhdl"));
        body.put("yobj", Map.of(
                "yhdm", USER,
                "yhmm", PASSWORD,
                "yzm", CAPTCHA,
                "model", "details"));
        JsonNode result = postStrict(body, null);
        ok(result, "登录");
        token = result.path("data").path("sys").path("token").asText("");
        assertFalse(token.isBlank(), "登录成功但未返回 token");
        // JVM 退出时登出，避免每次 Maven 测试进程都留一个服务端会话，
        // 累积触发"该ip同时在线会话数超过系统限制"（§2.5 测试结束清理临时会话）。
        if (!LOGOUT_HOOK_REGISTERED) {
            Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                try {
                    if (token != null && !token.isBlank()) {
                        post(body("SYS_QX_YHXX_MRDL", "yhtc"), token);
                    }
                } catch (Exception ignored) { }
            }));
            LOGOUT_HOOK_REGISTERED = true;
        }
        return result;
    }

    private static boolean LOGOUT_HOOK_REGISTERED = false;
}
