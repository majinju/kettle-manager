package cn.trimdata.sjsj.deploy;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #54 回归用例（部署后真实环境测试 + 源码/SQL 补丁静态断言）。
 *
 * <p>覆盖两处修复：</p>
 * <ol>
 *   <li>ys 演示环境通知公告正文里的图片用相对路径 {@code ../sjds-ht/...}，
 *       在 /sjds/ 子路径下解析为 /sjds-ht/... 返回 HTTP 400 破图。
 *       修复：把正文下载 URL 统一为 {@code ##urlRoot##} 占位符（前端替换为绝对 baseURL，不受子路径影响）。</li>
 *   <li>my 正式环境作业管理(KETTLE_GLPT_ZYGL)操作列无 width/minWidth，
 *       被 MySelectGrid 默认 maxWidth:200px 压缩，按钮挤成一行。
 *       修复：给 myLbcz.kzxxObj.kjkz 配 fixed/width/minWidth（参照网关管理）。</li>
 * </ol>
 *
 * <p>静态用例无需环境参数；下载可达性用例用 -Dsjsj.test.front-url 注入外网前端入口。</p>
 */
@DisplayName("工单#54 通知公告资源与作业管理操作列")
class Issue54RegressionTest {

    private static final String DOC_ID = "46C58B01399E4A0AB1D319351D66141C";
    private static final String BAD_REL = "../sjds-ht/";

    private static String repoFile(String rel) throws Exception {
        Path root = Path.of(System.getProperty("sjsj.test.repo-root", "."));
        return Files.readString(root.resolve(rel));
    }

    @Test
    @DisplayName("I54-01 增量补丁含通知公告URL规范化修复（幂等WHERE，避开#53保留的补丁20编号）")
    void I54_01_patchHasDocUrlFix() throws Exception {
        String patch = repoFile("docs/deploy/mysql/db/04_patch.sql");
        assertTrue(patch.contains("补丁 21"), "04_patch.sql 缺少补丁21（通知公告URL规范化）");
        assertTrue(patch.contains(DOC_ID), "补丁21未按公告ID精确限定范围");
        assertTrue(patch.contains(BAD_REL), "补丁21缺少脏相对路径匹配串 " + BAD_REL);
        assertTrue(patch.contains("##urlRoot##default?sjdx.dxdm=SYS_QX_QTQX"),
                "补丁21未把下载URL规范为 ##urlRoot## 占位符格式");
    }

    @Test
    @DisplayName("I54-02 增量补丁含作业管理操作列宽修复")
    void I54_02_patchHasOpColumnFix() throws Exception {
        String patch = repoFile("docs/deploy/mysql/db/04_patch.sql");
        assertTrue(patch.contains("补丁 22"), "04_patch.sql 缺少补丁22（作业管理操作列宽）");
        assertTrue(patch.contains("KETTLE_GLPT_ZYGL.kzxx"), "补丁22未限定作业管理数据对象");
        assertTrue(patch.contains("$.fields.myLbcz.kzxxObj.kjkz.width"), "补丁22未设置操作列 width");
        assertTrue(patch.contains("$.fields.myLbcz.kzxxObj.kjkz.minWidth"), "补丁22未设置操作列 minWidth");
        assertTrue(patch.contains("$.fields.myLbcz.kzxxObj.kjkz.fixed"), "补丁22未设置操作列 fixed");
        // KETTLE 的 mc 含 // 行注释（非严格 JSON），不先去注释直接 JSON_SET 会报 Invalid JSON text
        // 导致整条 UPDATE 不生效——必须 REGEXP_REPLACE 去注释（探查已证实 JSON_SET(mc,...) 失效）。
        assertTrue(patch.contains("REGEXP_REPLACE(mc, '//[^\\\\r\\\\n]*', '')"),
                "补丁22未先去掉 mc 的 // 行注释就 JSON_SET，会因非法JSON执行失败");
        assertTrue(patch.contains("AND mc NOT LIKE '%\"fixed\":\"right\"%'"),
                "补丁22缺少幂等条件");
    }

    @Test
    @DisplayName("I54-03 基线SQL公告正文不再使用脏相对路径")
    void I54_03_baselineHasNoBadRelPath() throws Exception {
        String base = repoFile("docs/deploy/mysql/db/01_schema_base.sql");
        assertFalse(base.contains(BAD_REL), "基线SQL仍含脏相对路径 " + BAD_REL + "（全新部署会重现破图）");
    }

    @ParameterizedTest(name = "I54-04 外网入口 {0} 的图片下载URL返回200 image")
    @ValueSource(strings = {"https://trimdata.cn:2001", "https://trimdata.cn:2000"})
    @DisplayName("I54-04 两环境图片下载URL真实可达（公开无需登录）")
    void I54_04_downloadReachable(String front) throws Exception {
        String url = front + "/sjsj-ht/default?sjdx.dxdm=SYS_QX_QTQX&sys.cllx=download&yobj.id=F7D3CCA2587D4FA696C331AD20F3E1F3";
        HttpClient client = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .connectTimeout(Duration.ofSeconds(10))
                .build();
        HttpRequest req = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(25))
                .GET()
                .build();
        HttpResponse<byte[]> resp = client.send(req, HttpResponse.BodyHandlers.ofByteArray());
        if (resp.statusCode() == 400) {
            // 已知环境噪音：同 IP 并发会话数超限时后端返回 400 JSON（非业务缺陷）。
            // 只在确认是该噪音时跳过；其它 400（如破图路径式 URL）必须判失败。
            String body = new String(resp.body(), java.nio.charset.StandardCharsets.UTF_8);
            org.junit.jupiter.api.Assumptions.assumeTrue(
                    !body.contains("会话数超过系统限制"),
                    "会话数超限环境噪音，跳过本次下载探测：" + body);
            fail("图片下载返回 HTTP 400 且非会话噪音（疑似脏URL破图）: " + body);
        }
        assertEquals(200, resp.statusCode(), "图片下载HTTP非200: " + url);
        String ct = resp.headers().firstValue("Content-Type").orElse("");
        assertTrue(ct.contains("image/"), "下载内容不是图片: " + ct);
        assertTrue(resp.body().length > 1000, "图片内容过小: " + resp.body().length);
    }
}
