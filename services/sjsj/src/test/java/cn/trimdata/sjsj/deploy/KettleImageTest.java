package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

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
 * 作业图 PNG 渲染产物专项（@Tag("image")，默认不随主套件运行）。
 *
 * <p>与 {@link KettleTest} 分开的原因（用户 2026-12-16 要求）：jcxx 生成 PNG 需要账号具备
 * {@code putobj} 权限让 JobLjq.jcxx 把 DB 记录装入 {@code data.obj}；权限不足时 jcxx 只返回
 * 基础信息（无 obj.zyt）。这不是"作业无图谱数据"（每个作业都有图），而是权限/调用链问题。
 * 主套件的 {@code KettleTest.jobImageConfigIsPresent} 验证作业图字段配置存在；本类在具备
 * putobj 权限的环境单独运行，严格验证 PNG 产物与中文字形：
 * <pre>
 * mvn -o -ntp -pl services/sjsj -Dtest=KettleImageTest -Dgroups=image test \
 *   -Dsjsj.test.base-url=... -Dsjsj.test.user=... -Dsjsj.test.password=...
 * </pre>
 */
@Tag("image")
class KettleImageTest extends BaseSmokeTest {

    @Test
    void jobImagePngAndChineseGlyph() throws Exception {
        requireLogin();
        JsonNode jobs = post(pagedBody("KETTLE_GLPT_ZYGL", 1, 10), token);
        assertNoBackendError(jobs, "作业图-作业列表");
        JsonNode list = jobs.path("data").path("list");
        Assumptions.assumeTrue(list.isArray() && !list.isEmpty(), "环境无作业数据");

        int idJob = firstJobId(list.get(0));
        Map<String, Object> yobj = new LinkedHashMap<>();
        yobj.put("idJob", idJob);
        yobj.put("zyt", true);
        yobj.put("zyk", "kettle_default");
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", "KETTLE_GLPT_ZYGL"));
        body.put("sys", Map.of("cllx", "jcxx"));
        body.put("yobj", yobj);
        body.put("cllxkz", Map.of("jcxx", Map.of("putobj", true)));
        JsonNode result = post(body, token);
        assertNoBackendError(result, "作业图生成");

        String base64 = result.path("data").path("obj").path("zyt").asText("");
        assertFalse(base64.isBlank(),
                "服务端未返回作业图 PNG（data.obj.zyt 为空）；请确认账号具备 putobj 权限、jcxx 已装入 obj：msg="
                        + result.path("msg").asText());
        byte[] png = Base64.getDecoder().decode(base64);
        assertTrue(png.length > 100, "PNG 过小：" + png.length);
        assertEquals(0x89, png[0] & 0xFF, "PNG 签名头不符");
        assertEquals('P', png[1] & 0xFF, "PNG 签名不符");
        BufferedImage image = ImageIO.read(new ByteArrayInputStream(png));
        assertNotNull(image, "PNG 无法解码");
        assertTrue(image.getWidth() >= 100 && image.getHeight() >= 50, "PNG 尺寸异常");
        assertTrue(distinctColors(image) >= 3, "作业图为纯色，未实际绘制节点与标签");

        JsonNode font = result.path("data").path("obj").path("zytFont");
        assertTrue(font.isObject(), "服务端未返回 zytFont 中文字形自检结果");
        String fontName = font.path("fontName").asText("");
        assertFalse(fontName.isBlank(), "服务端未返回实际绘图字体名");
        assertTrue(font.path("chineseOk").asBoolean(false),
                "中文字形异常：\"中\"与\"口\"渲染为同一方块（字体 " + fontName + "），zytFont=" + font);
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
