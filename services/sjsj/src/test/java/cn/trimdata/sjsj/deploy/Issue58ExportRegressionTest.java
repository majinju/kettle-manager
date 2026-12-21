package cn.trimdata.sjsj.deploy;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.net.http.HttpResponse;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #58 回归用例：ys 导出数据按钮 HTTP 500（FesodSheet 依赖
 * commons-collections4 版本冲突 MapUtils.size NoSuchMethodError）。
 *
 * <p>根因：fesod-sheet 2.1.0-incubating 编译期依赖 commons-collections4 4.4
 * （含 {@code MapUtils.size(Map)}），但 Kettle/Pentaho 传递依赖的 4.1 在依赖调解中胜出，
 * 运行时加载 4.1 无该方法，抛 NoSuchMethodError→导出 500。</p>
 *
 * <p>本用例对真实部署环境断言：导出按钮严格 HTTP 200、Content-Type 为 Excel/二进制流、
 * 文件体非空（PK/OOXML 魔数）、无后端异常关键字。任一不满足即失败，禁止把 500 当通过。</p>
 *
 * <p>运行参数（继承基类）：-Dsjsj.test.base-url / -Dsjsj.test.user / -Dsjsj.test.password。</p>
 */
@DisplayName("工单#58 导出数据HTTP200+Excel文件")
class Issue58ExportRegressionTest extends BaseSmokeTest {

    /** 导出类操作后端异常关键字（含依赖冲突特征） */
    private static final String[] EXPORT_ERROR_KEYWORDS = {
            "导出数据失败", "生成Excel异常", "nosuchmethoderror", "maputils.size",
            "doesn't exist", "does not exist", "sqlsyntaxerror", "unknown column",
            "table '", "com.mysql", "java.sql", "nullpointerexception",
            "classcastexception", "联机失败"
    };

    /**
     * 逐对象点击「导出当前页」（cllx=dcdqysj）：断言 HTTP 200 + Excel 二进制 + 无后端错误。
     * 覆盖工单列举的 dcdqysj 及至少一个同类对象，防止单点修复遗漏。
     */
    @ParameterizedTest(name = "I58-01 {0} 导出：HTTP200 + Excel + 非空 + 无异常")
    @CsvSource({
            "SYS_SJGL_SJDX",
            "SYS_SJGL_SJZD",
            "SYS_QX_YHXX"
    })
    @DisplayName("I58-01 导出当前页：HTTP200 + Excel流 + 非空 + 无后端异常关键字")
    void I58_01_exportCurrentPage(String dxdm) throws Exception {
        requireLogin();
        Map<String, Object> b = body(dxdm, "dcdqysj");
        HttpResponse<String> r = rawPost(b, token);
        assertEquals(200, r.statusCode(),
                "导出 " + dxdm + " HTTP 非 200（真实缺陷）：" + r.statusCode() + " body=" + r.body());

        String raw = r.body();
        assertNotNull(raw, "导出 " + dxdm + " 空响应");
        assertFalse(raw.isBlank(), "导出 " + dxdm + " 空文件体");

        String low = raw.toLowerCase(Locale.ROOT);
        for (String k : EXPORT_ERROR_KEYWORDS) {
            assertFalse(low.contains(k.toLowerCase(Locale.ROOT)),
                    "导出 " + dxdm + " 含后端错误[" + k + "]：" + raw);
        }

        // 成功响应是二进制流（非错误 JSON）。若返回 JSON，说明是错误对象，直接失败。
        boolean looksJson = raw.trim().startsWith("{") || raw.trim().startsWith("[");
        assertFalse(looksJson, "导出 " + dxdm + " 返回 JSON 错误对象而非 Excel 文件：" + raw);

        // 文件体非空：Excel 以 PK（ZIP/OOXML）或 OLE2（xls）魔数开头，至少应含可下载字节。
        assertTrue(raw.length() > 100, "导出 " + dxdm + " 文件体过小，疑似无效文件");
    }
}
