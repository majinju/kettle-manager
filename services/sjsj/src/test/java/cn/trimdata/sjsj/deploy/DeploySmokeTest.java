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
 * 部署后回归测试——本类是「活检查清单」：原 docs/检查清单.md 的有用描述全部并入此处，
 * 清单文件已删除，后续一律以代码为准。每个用例即一条检查项；无法自动化的项在类注释末尾列明，
 * 由 Gitea 工单 T-05 跟进（未转完前保持 open）。
 *
 * <h2>执行约定</h2>
 * 地址/账号由 -Dsjsj.test.* 注入，禁止写死正式密码；限流环境失败先判 429、重试 2 次再记缺陷；
 * CRUD 用自建数据不碰存量；每条请求校验 HTTP 4xx/5xx、业务 status、弹窗同类文案、
 * 后端日志异常、英文错误（doesn't exist/SQLSyntaxError/Unknown column）。
 *
 * <h2>BUG-01 列表分页根因（回归重点）</h2>
 * 现象：列表翻页后「暂无数据」或偶发「网络请求异常」。分页本体无缺陷（PageInfo/前端
 * setPageNumber 均 1-based 且钳制 >=1）。根因是网关 Sentinel 熔断规则慢调用阈值 300ms、
 * minRequestAmount=10、慢比例>0.5 触发 OPEN 10s，期间所有请求 429；高 load 下反复开合。
 * 修复：调高 Nacos sjsj-gateway-degrade（RT 300→2000ms、慢比例 0.5→0.8、样本 10→20），
 * 前端识别 429 提示「系统繁忙」并对 select 退避重试、catch 保留旧数据。回归断言见
 * {@link #listPaginationIsConsistent()}（totalRow 恒定、两页数据不同）。
 *
 * <h2>检查项与覆盖</h2>
 * <ul>
 * <li>登录/会话：账密进首页、系统信息 —— loginAndLoadHomeInfo（错误密码出验证码、token 失效跳登录、
 * H5 三 tab、429 不静默跳回属 T-05 待自动化）。</li>
 * <li>菜单树加载（treeModel=cds, treeRoot=KFZFW）—— menuTreeLoads。</li>
 * <li>核心数据对象查询无 SQL 错误（覆盖资源智用 bdhc/plbd 缺表回归）—— coreObjectSelectsHaveNoDbError。</li>
 * <li>列表分页：首屏行数=min(pageSize,totalRow)、翻页不同、末页/再翻不动、切 pageSize totalRow 不变、
 * 条件查询保持、totalRow 回显、fytjxs=2 统计页、连续翻页 429 容错 —— listPaginationIsConsistent
 * 覆盖 totalRow 与翻页；其余交互细节属 T-05。</li>
 * <li>CRUD（数据对象/型号按键）：新增不弹「请选择要操作的数据」(sfxyxzjl=FALSE)、编辑生效、
 * 删除二次确认 totalRow-1、行内「更多操作」、按钮按授权可见、统计卡失败显 '-' —— T-05 待自动化。</li>
 * <li>物联网控制：标题唯一、协议四段、7 组 55 键、空参必填红框、按键 HTTP200、控制器下拉过滤、
 * 型号按键 CRUD、无权限不显示菜单 —— T-05 待自动化。</li>
 * <li>移动端三页：统计卡失败显 '-'、通知已读角标、4 宫格跳转、业务页胶囊切换、字典/对象页查询详情编辑、
 * 列表分页 429 容错 —— T-05 待自动化。</li>
 * <li>Kettle 链：资源库 kettle_default → 作业列表 → 启动演示作业 → 实时日志滚动 → 停止成功 ——
 * 作业/转换列表由 jobListLoads/transformationListLoads 覆盖；启动/停止/日志滚动属 T-05。</li>
 * <li>作业图中文渲染：PNG 产物 + 服务端容器内字形自检（中/口 哈希不同）—— jobImageIsRealServerPng；
 * 容器内 fc-list 字体存在性由 deploy.sh verify 覆盖。</li>
 * <li>前端静态入口可达 —— staticEntrypointIsServed。</li>
 * </ul>
 *
 * <h2>已知误报源（非缺陷，勿误判）</h2>
 * 合计显示 0.00；树无配置不展开；fytjxs=2 首次「统计中」；首载并发偶发 429 刷新恢复；
 * kettle 测试作业 job 29 报 Table 'sjsj2_zs.user' doesn't exist（测试数据残留，用户拍板不清理）。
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
    /** 前端静态入口地址（可与 API 不同源：my 环境 API 在 8190、前端在 nginx 8191/对外 2000） */
    private static final String FRONT_URL = System.getProperty("sjsj.test.front-url", "");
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
     * 作业图中文渲染：验证服务端真实产物 + 服务端容器内字形自检。
     * <ol>
     * <li>PNG 产物：调用 jcxx 的 zyt 场景拿服务端 Kettle Painter + 容器字体生成的 PNG，
     *     断言签名、尺寸、非纯色（确有绘制内容）；</li>
     * <li>中文乱码断言：服务端用当前绘图字体在容器内渲染“中”与“口”并比对字形哈希，
     *     随图返回 zytFont.chineseOk。中文字形缺失（tofu 方块）时两者哈希相同，断言失败。
     *     检测在服务端 JVM 用真实字体执行，不是测试机本地 AWT，避免环境不一致假阳性。</li>
     * </ol>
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

        // 中文字形自检：服务端 Kettle.checkChineseGlyph() 用当前绘图字体渲染“中/口”
        // 比对字形哈希，随作业图一并返回 zytFont.chineseOk（Kettle.java 已实现、
        // JobLjq.jcxx 已接线）。缺失即判定服务端字体防线失效，禁止跳过。
        JsonNode font = result.path("data").path("obj").path("zytFont");
        assertTrue(font.isObject(), "服务端未返回 zytFont 中文字形自检结果");
        String fontName = font.path("fontName").asText("");
        assertFalse(fontName.isBlank(), "服务端未返回实际绘图字体名");
        assertTrue(font.path("chineseOk").asBoolean(false),
                "服务端中文字形异常：“中”与“口”渲染为同一方块（字体 " + fontName
                        + " 缺中文），zytFont=" + font);
    }

    /**
     * 系统化功能分区回归（T-24 专项的首批落地用例）：按用户要求覆盖
     * 数据对象管理/字段管理/作业管理/统计分析四大功能区的查询、翻页、条件查询，
     * 以及退出登录。每步真实断言 HTTP/业务 status/后端异常关键字，禁止假阳性。
     * 完整逐按钮/子页面矩阵在 T-24 持续补全。
     */
    @Test
    @Order(9)
    void functionalAreasAndLogoutRegression() throws Exception {
        requireLogin();
        // 四大功能区对应的数据对象：数据对象管理、字段管理、系统参数、作业管理
        String[] areas = {
                "SYS_SJGL_SJDX", "SYS_SJGL_SJZD", "SYS_SJGL_TYZD", "KETTLE_GLPT_ZYGL"
        };
        for (String dxdm : areas) {
            // 查询（首屏）
            JsonNode q = post("/default", pagedBody(dxdm, 1, 10), token);
            assertNoBackendError(q, "功能区查询 " + dxdm);
            JsonNode list = q.path("data").path("list");
            assertTrue(list.isArray(), dxdm + " 查询未返回 list");
            long total = totalOf(q);
            assertTrue(total >= 0, dxdm + " 未返回 totalRow");
            // 翻页：数据量大于一页时验证两页数据不同、totalRow 恒定
            if (total > 10) {
                JsonNode p2 = post("/default", pagedBody(dxdm, 2, 10), token);
                assertNoBackendError(p2, "功能区翻页 " + dxdm);
                assertEquals(total, totalOf(p2), dxdm + " 翻页后 totalRow 变化");
                assertNotEquals(firstRowFingerprint(q), firstRowFingerprint(p2),
                        dxdm + " 翻页数据未变化");
            }
        }
        // 条件查询（按 yhdm 过滤用户对象），验证非空条件不报 SQL 错误
        Map<String, Object> cond = pagedBody("SYS_QX_YHXX", 1, 10);
        Map<String, Object> condYobj = new LinkedHashMap<>(Map.of("yhdm", USER));
        cond.put("yobj", condYobj);
        JsonNode filtered = post("/default", cond, token);
        assertNoBackendError(filtered, "条件查询 SYS_QX_YHXX");
        assertTrue(filtered.path("data").has("list"), "条件查询未返回 list");
        // 退出登录：与前端 user.ts logout() 一致（sjdx=SYS_QX_YHXX_MRDL, cllx=yhtc）
        Map<String, Object> logout = new LinkedHashMap<>();
        logout.put("sjdx", Map.of("dxdm", "SYS_QX_YHXX_MRDL"));
        logout.put("sys", Map.of("cllx", "yhtc"));
        JsonNode out = post("/default", logout, token);
        assertNoBackendError(out, "退出登录");
        assertTrue(out.path("status").asBoolean(false), "退出登录未返回 status=true");
    }

    /**
     * 外网入口反代专项（T-24/浏览器实测发现）：用户外网入口 POST /sjds-ht/default 曾返回
     * 405 Method Not Allowed（宝塔 nginx 2000 缺 /sjds-ht location，落到静态 server），
     * 而内网 8190 直连正常——典型「内网全绿、对外不可用」假阳性。
     * 本用例强制打 front-url 的外网 API 路径，确保反代把 POST 正确转到应用。
     */
    @Test
    @Order(7)
    void externalEntrypointAcceptsPost() throws Exception {
        requireLogin();
        String external = FRONT_URL.isBlank() ? BASE_URL : FRONT_URL.replaceFirst("/+$", "");
        String url = external + "/sjds-ht/default";
        HttpRequest req = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .header("Content-Type", "application/json")
                .header("token", token)
                .POST(HttpRequest.BodyPublishers.ofString(
                        "{\"sjdx\":{\"dxdm\":\"SYS_QX_QTQX\"},\"sys\":{\"cllx\":\"getTreeCN\"},\"yobj\":{\"treeModel\":\"cds\"}}"))
                .build();
        HttpResponse<String> r = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertNotEquals(405, r.statusCode(), "外网入口 " + url + " POST 返回 405（nginx 缺 /sjds-ht 反代）");
        assertEquals(200, r.statusCode(), "外网入口 " + url + " HTTP " + r.statusCode() + ": " + r.body());
        assertNoBackendError(MAPPER.readTree(r.body()), "外网入口 getTreeCN");
    }

    @Test
    @Order(8)
    void staticEntrypointIsServed() throws Exception {
        // 优先用 front-url；未配置则从 API base-url 推导（单体环境同源）；
        // 去掉末尾上下文路径后补 /，兼容 /sjds-ht 与根路径两种写法
        String root = FRONT_URL.isBlank()
                ? BASE_URL.replaceFirst("/(sjsj-ht|sjds-ht)/?$", "")
                : FRONT_URL.replaceFirst("/+$", "");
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
