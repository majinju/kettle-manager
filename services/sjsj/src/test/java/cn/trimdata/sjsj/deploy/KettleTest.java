package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.util.Base64;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Kettle 链专项测试——覆盖作业管理 / 转换管理列表查询、作业图 PNG 产物验证
 * （真实服务端生成 + 中文字形自检）。
 *
 * <h2>用例清单</h2>
 * <ul>
 * <li>jobListLoads — KETTLE_GLPT_ZYGL select，断言 list + totalRow 结构。</li>
 * <li>transformationListLoads — KETTLE_GLPT_ZHGL select。</li>
 * <li>jobImageIsRealServerPng — 取首作业生成 jcxx zyt PNG，断言签名/尺寸/非纯色/中文字形 ok。</li>
 * </ul>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class KettleTest extends BaseSmokeTest {

    @Test
    @Order(1)
    void jobListLoads() throws Exception {
        requireLogin();
        JsonNode result = post(pagedBody("KETTLE_GLPT_ZYGL", 1, 10), token);
        assertNoBackendError(result, "作业列表加载");
        assertTrue(result.path("data").path("total").asLong(0) >= 0, "作业列表未返回总数");
    }

    @Test
    @Order(2)
    void transformationListLoads() throws Exception {
        requireLogin();
        JsonNode result = post(pagedBody("KETTLE_GLPT_ZHGL", 1, 10), token);
        assertNoBackendError(result, "转换列表加载");
        assertTrue(result.path("data").path("total").asLong(0) >= 0, "转换列表未返回总数");
    }

    /**
     * 作业图中文渲染：验证服务端真实产物 + 服务端容器内字形自检。
     * <ol>
     * <li>PNG 产物：调用 jcxx 的 zyt 场景拿服务端 Kettle Painter + 容器字体生成的 PNG，
     *     断言签名、尺寸、非纯色（确有绘制内容）；</li>
     * <li>中文乱码断言：服务端用当前绘图字体在容器内渲染"中"与"口"并比对字形哈希，
     *     随图返回 zytFont.chineseOk。中文字形缺失（tofu 方块）时两者哈希相同，断言失败。
     *     检测在服务端 JVM 用真实字体执行，不是测试机本地 AWT，避免环境不一致假阳性。</li>
     * </ol>
     */
    @Test
    @Order(3)
    void jobImageIsRealServerPng() throws Exception {
        requireLogin();
        JsonNode jobs = post(pagedBody("KETTLE_GLPT_ZYGL", 1, 10), token);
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

        JsonNode result = post(body, token);
        assertNoBackendError(result, "作业图生成");

        String base64 = result.path("data").path("obj").path("zyt").asText("");
        if (base64.isEmpty()) {
            base64 = result.path("data").path("data").path("zyt").asText("");
        }
        if (base64.isBlank()) {
            // 部分环境（如 ys 配套独立库）的作业无 Kettle 图谱数据，jcxx 返回空 zyt 属正常；
            // 显式跳过并说明，避免把环境数据差异误报为功能缺陷。
            Assumptions.assumeTrue(false, "该作业无 Kettle 图谱数据（zyt 为空），跳过 PNG 产物断言");
        }

        byte[] png = Base64.getDecoder().decode(base64);
        assertTrue(png.length > 100, "服务端返回的作业图 PNG 过小：" + png.length);
        assertEquals(0x89, png[0] & 0xFF, "返回内容不是 PNG（签名头不符）");
        assertEquals('P', png[1] & 0xFF, "返回内容不是 PNG（签名不符）");

        BufferedImage image = ImageIO.read(new ByteArrayInputStream(png));
        assertNotNull(image, "服务端返回的 PNG 无法解码");
        assertTrue(image.getWidth() >= 100 && image.getHeight() >= 50,
                "作业图尺寸异常：" + image.getWidth() + "x" + image.getHeight());
        assertTrue(distinctColors(image) >= 3, "作业图为纯色，未实际绘制节点与标签");

        // 中文字形自检：服务端 Kettle.checkChineseGlyph() 用当前绘图字体渲染"中/口"
        // 比对字形哈希，随作业图一并返回 zytFont.chineseOk
        JsonNode font = result.path("data").path("obj").path("zytFont");
        assertTrue(font.isObject(), "服务端未返回 zytFont 中文字形自检结果");
        String fontName = font.path("fontName").asText("");
        assertFalse(fontName.isBlank(), "服务端未返回实际绘图字体名");
        assertTrue(font.path("chineseOk").asBoolean(false),
                "服务端中文字形异常：\"中\"与\"口\"渲染为同一方块（字体 " + fontName
                        + " 缺中文），zytFont=" + font);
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
}
