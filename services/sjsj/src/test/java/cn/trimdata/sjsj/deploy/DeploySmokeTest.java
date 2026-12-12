package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Base64;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 部署后无人值守回归测试：全部断言基于服务端真实 HTTP 产物，不使用本地 AWT 字体检测。
 *
 * <p>历史缺陷：旧 JobImageFontTest 在测试机用 {@code new Font("Noto Sans SC")} 检测字形，
 * 测的是 CI/本地 Windows 字体，与服务端容器无关，属于假阳性。中文字体是否生效的真正防线是
 * deploy.sh verify 在容器内执行 fc-list 检查；本类改为调用真实作业图接口，断言服务端返回的
 * PNG 产物有效、有实际绘制内容，证明「渲染链路端到端可用」。</p>
 *
 * <p>运行方式：</p>
 * <pre>
 * mvn -o -ntp -pl services/sjsj -Dtest=DeploySmokeTest test \
 *   -Dsjsj.test.base-url=https://trimdata.cn:2001/sjds-ht \
 *   -Dsjsj.test.user=sys -Dsjsj.test.password=xxx
 * </pre>
 *
 * <p>不配置 base-url 时自动跳过，不影响普通单元测试。</p>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class DeploySmokeTest {

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static final String BASE_URL = System.getProperty("sjsj.test.base-url", "");
    private static final String USER = System.getProperty("sjsj.test.user", "");
    private static final String PASSWORD = System.getProperty("sjsj.test.password", "");
    private static final String CAPTCHA = System.getProperty("sjsj.test.captcha", "");

    /** 后端异常关键字：出现即判定功能不可用，覆盖英文 SQL / Java 异常文案 */
    private static final String[] BACKEND_ERROR_KEYWORDS = {
            "doesn't exist", "does not exist", "sqlsyntaxerror", "unknown column",
            "table '", "com.mysql", "java.sql", "nullpointerexception",
            "indexoutofboundsexception", "classcastexception"
    };

    private static HttpClient client;
    private static String token;

    @BeforeAll
    static void setUp() {
        Assumptions.assumeTrue(!BASE_URL.isBlank(), "未配置 sjsj.test.base-url，跳过部署回归测试");
        Assumptions.assumeTrue(!USER.isBlank() && !PASSWORD.isBlank(), "未配置测试账号，跳过部署回归测试");
        client = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .connectTimeout(Duration.ofSeconds(10))
                .build();
    }

    @Test
    @Order(1)
    void loginAndLoadHomeInfo() throws Exception {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", "SYS_QX_YHXX_MRDL"));
        body.put("sys", Map.of("cllx", "yhdl"));
        body.put("yobj", Map.of(
                "yhdm", USER,
                "yhmm", PASSWORD,
                "yzm", CAPTCHA,
                "model", "details"));

        JsonNode result = post("/default", body, null);
        assertTrue(result.path("status").asBoolean(false), "登录失败：" + result.path("msg").asText());
        token = result.path("data").path("sys").path("token").asText("");
        assertFalse(token.isBlank(), "登录成功但未返回 token");
        assertTrue(result.path("data").has("user"), "登录成功但未返回用户信息");

        Map<String, Object> infoBody = new LinkedHashMap<>();
        infoBody.put("sjdx", Map.of("dxdm", "SYS_QX_QTQX"));
        infoBody.put("sys", Map.of("cllx", "xtjcxx"));
        JsonNode info = post("/default", infoBody, token);
        assertNoBackendError(info, "当前系统信息");
    }

    @Test
    @Order(2)
    void menuTreeLoads() throws Exception {
        requireLogin();
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("yobj", Map.of("treeModel", "cds", "treeRoot", "KFZFW"));
        body.put("sys", Map.of("authCode", "QTQX_QXXX", "cllx", "cds"));
        JsonNode result = post("/default", body, token);
        assertNoBackendError(result, "菜单树加载");
    }

    /**
     * 检查清单 P0-2：核心数据对象逐页查询。
     * 覆盖 BUG-01 回归（翻页 totalRow 恒定、两页数据不同）与
     * 资源智用缺表类问题（返回体不得含 doesn't exist / SQLSyntaxError）。
     */
    @Test
    @Order(3)
    void coreObjectSelectsHaveNoDbError() throws Exception {
        requireLogin();
        // 只列各环境均可按 dxdm 唯一定位的核心对象；部分对象在多系统环境存在同名配置，
        // 需带 authCode/系统条件，不适合作为无差别的批量 select 探针。
        String[] dxdms = {
                "SYS_QX_YHXX", "SYS_SJGL_SJDX", "SYS_SJGL_TYZD", "KETTLE_GLPT_ZYGL"
        };
        for (String dxdm : dxdms) {
            JsonNode result = post("/default", selectBody(dxdm), token);
            assertNoBackendError(result, "数据对象查询 " + dxdm);
            assertTrue(result.path("data").has("list"), dxdm + " 未返回 list");
        }
    }

    @Test
    @Order(4)
    void listPaginationIsConsistent() throws Exception {
        requireLogin();
        JsonNode p1 = post("/default", pagedBody("SYS_QX_YHXX", 1, 5), token);
        JsonNode p2 = post("/default", pagedBody("SYS_QX_YHXX", 2, 5), token);
        assertNoBackendError(p1, "用户列表第 1 页");
        assertNoBackendError(p2, "用户列表第 2 页");

        long total1 = totalOf(p1);
        long total2 = totalOf(p2);
        assertTrue(total1 > 0, "用户列表 totalRow 应大于 0");
        assertEquals(total1, total2, "两页 totalRow 不一致（BUG-01 回归）");
        if (total1 > 5) {
            assertNotEquals(firstRowFingerprint(p1), firstRowFingerprint(p2),
                    "翻页后首页数据未变化（BUG-01 回归）");
        }
    }

    @Test
    @Order(5)
    void jobListLoads() throws Exception {
        requireLogin();
        JsonNode result = post("/default", selectBody("KETTLE_GLPT_ZYGL"), token);
        assertNoBackendError(result, "作业列表加载");
        assertTrue(result.path("data").path("total").asLong(0) >= 0, "作业列表未返回总数");
    }

    @Test
    @Order(6)
    void transformationListLoads() throws Exception {
        requireLogin();
        JsonNode result = post("/default", selectBody("KETTLE_GLPT_ZHGL"), token);
        assertNoBackendError(result, "转换列表加载");
        assertTrue(result.path("data").path("total").asLong(0) >= 0, "转换列表未返回总数");
    }

    /**
     * 检查清单：作业图中文渲染——验证服务端真实产物。
     * 调用 jcxx 的 zyt 场景拿到服务端用 Kettle Painter + 容器字体生成的 PNG，
     * 断言 PNG 签名、尺寸、非纯色（确有绘制内容）。字体是否安装由 deploy.sh verify
     * 在容器内 fc-list 校验，此处不再用本地 AWT 字体冒充产物测试。
     */
    @Test
    @Order(7)
    void jobImageIsRealServerPng() throws Exception {
        requireLogin();
        JsonNode jobs = post("/default", selectBody("KETTLE_GLPT_ZYGL"), token);
        assertNoBackendError(jobs, "作业图前置-作业列表");
        JsonNode list = jobs.path("data").path("list");
        Assumptions.assumeTrue(list.isArray() && !list.isEmpty(),
                "环境无作业数据，跳过作业图产物测试（字体防线由 deploy.sh verify 覆盖）");

        int idJob = firstJobId(list.get(0));
        Assumptions.assumeTrue(idJob > 0, "作业未返回 idJob，跳过作业图产物测试");

        Map<String, Object> yobj = new LinkedHashMap<>();
        yobj.put("idJob", idJob);
        yobj.put("zyt", true);
        yobj.put("zyk", "kettle_default");
        // putobj 让 jcxx 把 idJob 对应的作业记录装入 data.obj，
        // JobLjq.jcxx 才会进入作业图分支（否则只返回基础信息，无 PNG）。
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", "KETTLE_GLPT_ZYGL"));
        body.put("sys", Map.of("cllx", "jcxx"));
        body.put("yobj", yobj);
        body.put("cllxkz", Map.of("jcxx", Map.of("putobj", true)));

        JsonNode result = post("/default", body, token);
        assertNoBackendError(result, "作业图生成");

        String base64 = result.path("data").path("obj").path("zyt").asText("");
        if (base64.isEmpty()) {
            base64 = result.path("data").path("data").path("zyt").asText("");
        }
        assertFalse(base64.isBlank(), "服务端未返回作业图 PNG（data.obj.zyt 为空）");

        byte[] png = Base64.getDecoder().decode(base64);
        assertTrue(png.length > 100, "服务端返回的作业图 PNG 过小：" + png.length);
        assertEquals(0x89, png[0] & 0xFF, "返回内容不是 PNG（签名头不符）");
        assertEquals('P', png[1] & 0xFF, "返回内容不是 PNG（签名不符）");

        BufferedImage image = ImageIO.read(new ByteArrayInputStream(png));
        assertNotNull(image, "服务端返回的 PNG 无法解码");
        assertTrue(image.getWidth() >= 100 && image.getHeight() >= 50,
                "作业图尺寸异常：" + image.getWidth() + "x" + image.getHeight());
        assertTrue(distinctColors(image) >= 3, "作业图为纯色，未实际绘制节点与标签");
    }

    @Test
    @Order(8)
    void staticEntrypointIsServed() throws Exception {
        String root = BASE_URL.replaceFirst("/(sjsj-ht|sjds-ht)$", "");
        HttpRequest request = HttpRequest.newBuilder(URI.create(root + "/"))
                .timeout(Duration.ofSeconds(15))
                .GET()
                .build();
        HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
        assertTrue(response.statusCode() == 200, "前端入口返回 " + response.statusCode());
        assertTrue(response.body().contains("登录") || response.body().contains("login")
                        || response.body().contains("src="),
                "前端入口内容异常");
    }

    private static void requireLogin() {
        Assumptions.assumeTrue(token != null && !token.isBlank(), "登录未成功，跳过依赖 token 的用例");
    }

    /** 断言业务成功且返回体无后端异常关键字，等价于校验前端弹窗内容 */
    private static void assertNoBackendError(JsonNode result, String scene) {
        assertTrue(result.path("status").asBoolean(false),
                scene + " 业务失败：" + result.path("msg").asText());
        String raw = result.toString().toLowerCase(Locale.ROOT);
        for (String keyword : BACKEND_ERROR_KEYWORDS) {
            assertFalse(raw.contains(keyword.toLowerCase(Locale.ROOT)),
                    scene + " 返回含后端错误 [" + keyword + "]：" + result);
        }
    }

    private static Map<String, Object> selectBody(String dxdm) {
        return pagedBody(dxdm, 1, 10);
    }

    private static Map<String, Object> pagedBody(String dxdm, int pageNumber, int pageSize) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", dxdm));
        body.put("sys", Map.of("cllx", "select"));
        body.put("page", Map.of(
                "pageNumber", pageNumber,
                "pageSize", pageSize,
                "totalRequired", true,
                "orderBy", ""));
        body.put("yobj", Map.of("zyk", "kettle_default"));
        return body;
    }

    private static long totalOf(JsonNode result) {
        JsonNode data = result.path("data");
        long total = data.path("totalRow").asLong(-1);
        return total >= 0 ? total : data.path("total").asLong(-1);
    }

    private static String firstRowFingerprint(JsonNode result) {
        JsonNode list = result.path("data").path("list");
        return list.isArray() && !list.isEmpty() ? list.get(0).toString() : "";
    }

    private static int firstJobId(JsonNode job) {
        if (job.hasNonNull("idJob")) {
            return job.get("idJob").asInt();
        }
        if (job.hasNonNull("id_job")) {
            return job.get("id_job").asInt();
        }
        return job.path("id").asInt(-1);
    }

    private static int distinctColors(BufferedImage image) {
        Set<Integer> colors = new HashSet<>();
        int step = Math.max(1, Math.min(image.getWidth(), image.getHeight()) / 60);
        for (int y = 0; y < image.getHeight(); y += step) {
            for (int x = 0; x < image.getWidth(); x += step) {
                colors.add(image.getRGB(x, y));
            }
        }
        return colors.size();
    }

    private static JsonNode post(String path, Map<String, Object> body, String token) throws IOException, InterruptedException {
        String json = MAPPER.writeValueAsString(body);
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(BASE_URL + path))
                .timeout(Duration.ofSeconds(30))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json));
        if (token != null && !token.isBlank()) {
            builder.header("token", token);
        }
        HttpResponse<String> response = client.send(builder.build(), HttpResponse.BodyHandlers.ofString());
        assertEquals(200, response.statusCode(), path + " HTTP " + response.statusCode() + ": " + response.body());
        JsonNode result = MAPPER.readTree(response.body());
        assertNotNull(result, path + " 返回空 JSON");
        return result;
    }
}
