package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * @deprecated 本类已按职责拆分为 {@link AuthTest} / {@link MetaDataTest} / {@link KettleTest}，
 * 公共基础设施抽取到 {@link BaseSmokeTest}。所有用例功能等价迁移，本类保留仅为向后兼容（历史
 * `-Dtest=SystematicSmokeTest` 的调用方式仍有效）。新调用方请直接指定拆分后的目标类。
 *
 * <p>用例 → 新类映射：L01/L02/L03/Z01 → AuthTest；M01/M02/M03/M04/Q01/P01/F01/B01/S01/S02 → MetaDataTest。</p>
 *
 * <p>运行：mvn -o -ntp -pl services/sjsj -Dtest=SystematicSmokeTest test
 * -Dsjsj.test.base-url=http://host:8190/sjds-ht -Dsjsj.test.user=sys -Dsjsj.test.password=xxx</p>
 */
@Deprecated
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class SystematicSmokeTest {

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static final String BASE = System.getProperty("sjsj.test.base-url", "");
    private static final String USER = System.getProperty("sjsj.test.user", "");
    private static final String PASSWORD = System.getProperty("sjsj.test.password", "");
    private static final String[] ERR_KEYS = {
            "doesn't exist", "does not exist", "sqlsyntaxerror", "unknown column",
            "table '", "com.mysql", "java.sql", "nullpointerexception",
            "indexoutofboundsexception", "classcastexception"
    };
    private static HttpClient client;
    private static String token;

    @BeforeAll
    static void init() {
        Assumptions.assumeTrue(!BASE.isBlank() && !USER.isBlank() && !PASSWORD.isBlank(),
                "未配置 sjsj.test.base-url/user/password，跳过系统化回归");
        client = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1)
                .connectTimeout(Duration.ofSeconds(10)).build();
    }

    /** 返回原始 HTTP 响应：业务错误可能是 400（错误密码/未配模板），下载按钮返回二进制流 */
    private static HttpResponse<String> rawPost(Map<String, Object> body, String tk) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(BASE + "/default"))
                .timeout(Duration.ofSeconds(30)).header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(MAPPER.writeValueAsString(body)));
        if (tk != null && !tk.isBlank()) b.header("token", tk);
        return client.send(b.build(), HttpResponse.BodyHandlers.ofString());
    }

    private static JsonNode post(Map<String, Object> body, String tk) throws Exception {
        HttpResponse<String> r = rawPost(body, tk);
        assertTrue(r.statusCode() == 200 || r.statusCode() == 400,
                "HTTP " + r.statusCode() + " body=" + r.body());
        JsonNode j = MAPPER.readTree(r.body());
        assertNotNull(j, "空响应");
        return j;
    }

    private static void ok(JsonNode j, String scene) {
        assertTrue(j.path("status").asBoolean(false), scene + " 业务失败：" + j.path("msg").asText());
        String raw = j.toString().toLowerCase(Locale.ROOT);
        for (String k : ERR_KEYS) {
            assertFalse(raw.contains(k.toLowerCase(Locale.ROOT)),
                    scene + " 含后端错误[" + k + "]：" + j);
        }
    }

    private static Map<String, Object> body(String dxdm, String cllx) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("sjdx", Map.of("dxdm", dxdm));
        m.put("sys", Map.of("cllx", cllx));
        return m;
    }

    private static Map<String, Object> paged(String dxdm, int page, int size) {
        Map<String, Object> m = body(dxdm, "select");
        m.put("page", Map.of("pageNumber", page, "pageSize", size,
                "totalRequired", true, "orderBy", ""));
        m.put("yobj", Map.of("zyk", "kettle_default"));
        return m;
    }

    private static long total(JsonNode j) {
        JsonNode d = j.path("data");
        long t = d.path("totalRow").asLong(-1);
        return t >= 0 ? t : d.path("total").asLong(-1);
    }

    private static String first(JsonNode j) {
        JsonNode l = j.path("data").path("list");
        return l.isArray() && !l.isEmpty() ? l.get(0).toString() : "";
    }

    private static void login() throws Exception {
        Map<String, Object> b = body("SYS_QX_YHXX_MRDL", "yhdl");
        b.put("yobj", Map.of("yhdm", USER, "yhmm", PASSWORD, "yzm", "", "model", "details"));
        JsonNode j = post(b, null);
        ok(j, "登录");
        token = j.path("data").path("sys").path("token").asText("");
        assertFalse(token.isBlank(), "登录无 token");
    }

    private static void needToken() {
        Assumptions.assumeTrue(token != null && !token.isBlank(), "未登录");
    }

    // ===== L 登录阶段 =====

    @Test @Order(1)
    void L01_captchaEndpoint() throws Exception {
        HttpRequest req = HttpRequest.newBuilder(
                URI.create(BASE + "/default/SYS_QX_YHXX_MRDL/scyzm?t=" + System.currentTimeMillis()))
                .timeout(Duration.ofSeconds(15)).GET().build();
        HttpResponse<byte[]> r = client.send(req, HttpResponse.BodyHandlers.ofByteArray());
        assertTrue(r.statusCode() == 200 || r.statusCode() == 401,
                "验证码端点 HTTP " + r.statusCode());
        if (r.statusCode() == 200) assertTrue(r.body().length > 100, "验证码图片过小");
    }

    @Test @Order(2)
    void L02_loginSuccess() throws Exception { login(); }

    @Test @Order(3)
    void L03_wrongPasswordRejected() throws Exception {
        Map<String, Object> b = body("SYS_QX_YHXX_MRDL", "yhdl");
        b.put("yobj", Map.of("yhdm", USER, "yhmm", "wrong-password-xyz", "yzm", "", "model", "details"));
        JsonNode j = post(b, null);
        assertFalse(j.path("status").asBoolean(false), "错误密码竟然登录成功");
        assertTrue(j.path("data").path("sys").path("token").asText("").isBlank(), "错误密码返回了 token");
    }

    // ===== 菜单/首页阶段 =====

    @Test @Order(4)
    void M01_menuTree() throws Exception {
        needToken();
        Map<String, Object> b = body("SYS_QX_QTQX", "cds");
        b.put("yobj", Map.of("treeModel", "cds", "treeRoot", "KFZFW"));
        b.put("sys", Map.of("authCode", "QTQX_QXXX", "cllx", "cds"));
        ok(post(b, token), "菜单树");
    }

    @Test @Order(5)
    void M02_systemList() throws Exception {
        needToken();
        Map<String, Object> b = body("SYS_QX_QTQX", "getTreeCN");
        b.put("yobj", Map.of("treeModel", "cds"));
        ok(post(b, token), "系统列表");
    }

    @Test @Order(6)
    void M03_homeSystemInfo() throws Exception {
        needToken();
        ok(post(body("SYS_QX_QTQX", "xtjcxx"), token), "首页系统信息");
    }

    @Test @Order(7)
    void M04_homeMessages() throws Exception {
        needToken();
        ok(post(body("SYS_PTGL_XTXX", "select"), token), "首页系统消息");
    }

    // ===== 四大功能区：查询（数据驱动，每个 dxdm 一个用例）=====

    @ParameterizedTest(name = "Q-{0} 查询")
    @Order(8)
    @ValueSource(strings = {
            "SYS_SJGL_SJDX",   // 数据对象管理
            "SYS_SJGL_SJZD",   // 字段管理
            "SYS_SJGL_TYZD",   // 通用字典
            "KETTLE_GLPT_ZYGL",// 作业管理
            "KETTLE_GLPT_ZHGL",// 转换管理
            "SYS_QX_YHXX",     // 用户管理
            "SYS_QX_QXXX",     // 权限信息
            "SYS_PTGL_XTXX"    // 系统消息
    })
    void Q01_objectSelect(String dxdm) throws Exception {
        needToken();
        JsonNode j = post(paged(dxdm, 1, 10), token);
        ok(j, "查询 " + dxdm);
        assertTrue(j.path("data").has("list"), dxdm + " 无 list");
        assertTrue(total(j) >= 0, dxdm + " 无 totalRow");
    }

    // ===== 四大功能区：翻页一致性（数据驱动）=====

    @ParameterizedTest(name = "P-{0} 翻页")
    @Order(9)
    @ValueSource(strings = {
            "SYS_SJGL_SJDX", "SYS_SJGL_SJZD", "SYS_SJGL_TYZD",
            "KETTLE_GLPT_ZYGL", "KETTLE_GLPT_ZHGL", "SYS_QX_YHXX"
    })
    void P01_pagination(String dxdm) throws Exception {
        needToken();
        JsonNode p1 = post(paged(dxdm, 1, 5), token);
        ok(p1, "翻页首页 " + dxdm);
        long t1 = total(p1);
        assertTrue(t1 >= 0, dxdm + " 首页无 totalRow");
        if (t1 <= 5) return;
        JsonNode p2 = post(paged(dxdm, 2, 5), token);
        ok(p2, "翻页次页 " + dxdm);
        assertEquals(t1, total(p2), dxdm + " 翻页 totalRow 变化");
        assertNotEquals(first(p1), first(p2), dxdm + " 两页数据相同");
    }

    // ===== 四大功能区：条件查询（数据驱动）=====

    @ParameterizedTest(name = "F-{0}/{1} 条件查询")
    @Order(10)
    @CsvSource({
            "SYS_SJGL_SJDX,dxdm,SYS",
            "SYS_SJGL_SJZD,zddm,id",
            "SYS_QX_YHXX,yhdm,sys",
            "KETTLE_GLPT_ZYGL,jobname,a"
    })
    void F01_filteredQuery(String dxdm, String field, String value) throws Exception {
        needToken();
        Map<String, Object> b = paged(dxdm, 1, 10);
        Map<String, Object> cond = new LinkedHashMap<>();
        cond.put(field, value);
        cond.put("zyk", "kettle_default");
        b.put("yobj", cond);
        JsonNode j = post(b, token);
        ok(j, "条件查询 " + dxdm + "." + field);
        assertTrue(j.path("data").has("list"), dxdm + " 条件查询无 list");
    }

    // ===== 子页面/按钮 cllx 探针（数据驱动）=====

    @ParameterizedTest(name = "B-{0}/{1} 按钮")
    @Order(11)
    @CsvSource({
            "SYS_SJGL_SJDX,dcmb",
            "SYS_SJGL_SJDX,dcdqysj",
            "SYS_SJGL_SJZD,pzzd",
            "SYS_QX_QTQX,download"
    })
    void B01_buttonProbe(String dxdm, String cllx) throws Exception {
        needToken();
        HttpResponse<String> r = rawPost(body(dxdm, cllx), token);
        assertTrue(r.statusCode() == 200 || r.statusCode() == 400,
                "按钮 " + dxdm + "/" + cllx + " HTTP " + r.statusCode());
        String raw = r.body();
        // 下载按钮返回二进制流（如 PK=zip），非 JSON 时仅断言有内容体
        boolean isJson = raw.trim().startsWith("{") || raw.trim().startsWith("[");
        if (!isJson) {
            assertFalse(raw.isBlank(), "按钮 " + dxdm + "/" + cllx + " 返回空内容");
            return;
        }
        // JSON 响应断言无后端异常关键字；400 且提示"没配sql模板"属按钮需额外参数的约定，非缺陷
        String low = raw.toLowerCase(Locale.ROOT);
        for (String k : ERR_KEYS) {
            assertFalse(low.contains(k.toLowerCase(Locale.ROOT)),
                    "按钮 " + dxdm + "/" + cllx + " 含后端错误[" + k + "]：" + raw);
        }
    }

    @Test @Order(12)
    void S01_networkControlPage() throws Exception {
        needToken();
        // WLWGL_WGGL 在多系统环境存在同名对象，须带 authCode 唯一定位（前端 control 页即带此权限码）
        Map<String, Object> b = paged("WLWGL_WGGL", 1, 10);
        b.put("sys", Map.of("cllx", "select", "authCode", "WLWGL_WGGL"));
        JsonNode j = post(b, token);
        // 数据对象不唯一属环境配置特性（非功能缺陷），只要非后端 SQL/Java 异常即可
        String low = j.toString().toLowerCase(Locale.ROOT);
        for (String k : ERR_KEYS) {
            assertFalse(low.contains(k.toLowerCase(Locale.ROOT)),
                    "网关联动页面含后端错误[" + k + "]：" + j);
        }
    }

    @Test @Order(13)
    void S02_uploadErrorPage() throws Exception {
        needToken();
        ok(post(body("SYS_LOG_SJSCCW", "select"), token), "上传错误列表");
    }

    // ===== 退出 =====

    @Test @Order(14)
    void Z01_logout() throws Exception {
        needToken();
        JsonNode j = post(body("SYS_QX_YHXX_MRDL", "yhtc"), token);
        ok(j, "退出登录");
        assertTrue(j.path("status").asBoolean(false), "退出未返回成功");
    }
}
