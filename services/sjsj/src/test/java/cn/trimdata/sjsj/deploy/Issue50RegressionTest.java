package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.net.http.HttpResponse;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #50 回归用例（部署后真实环境测试，继承 BaseSmokeTest 共享登录/HTTP/断言）。
 *
 * <p>工单登记的 403「没有操作权限」对象，其实是前端菜单权限码（authCode，如
 * {@code KFZFW_PTGL_SJDX} / {@code QTQX_QXXX}）对应的数据对象（{@code SYS_*} / {@code KETTLE_*}）。
 * 根因是 #47 修复前 ys 误连通用 3306 库，该库 sys 账号未授权这些权限码；纠正为配套独立库
 * （3316 / sjds-ys-mysql）后权限完整，这些对象按设计已授权，访问真实 200，403 不复现。</p>
 *
 * <p>本用例固化工单列举对象在 ys 配套库「按设计已授权、真实 PASS 非 SKIP、无 403」，
 * 防止回退到通用库或误删授权导致回归。覆盖两种真实请求形态：</p>
 * <ol>
 *   <li>I50-01：前端菜单形态 —— dxdm + authCode(权限码) + cllx=select；</li>
 *   <li>I50-02：MetaDataTest 形态 —— 仅 dxdm + cllx=select。</li>
 * </ol>
 *
 * <p>断言精确：HTTP 严格 200、业务 status=true、响应无「没有操作权限」字样、无后端异常关键字、
 * 有 data.list。禁止把 403 当通过，禁止放宽断言。</p>
 *
 * <p>运行参数（继承基类）：-Dsjsj.test.base-url / -Dsjsj.test.user / -Dsjsj.test.password。</p>
 */
@DisplayName("工单#50 403授权对象在ys配套库真实PASS")
class Issue50RegressionTest extends BaseSmokeTest {

    @ParameterizedTest(name = "I50-01 {0}（authCode={1}）前端菜单形态无403")
    @CsvSource({
            "SYS_SJGL_SJDX,KFZFW_PTGL_SJDX",
            "SYS_SJGL_SJZD,KFZFW_PTGL_SJZD",
            "SYS_SJGL_TYZD,QTQX_ZDGL",
            "KETTLE_GLPT_ZYGL,SJDS_KETTLE_ZYGL",
            "KETTLE_GLPT_ZHGL,SJDS_KETTLE_ZHGL",
            "SYS_QX_YHXX,KFZFW_QXGL_YHXX",
            "SYS_QX_QXXX,QTQX_QXXX",
            "SYS_LOG_SJSCCW,QTQX_SJSCCW"
    })
    @DisplayName("I50-01 带权限码查询：HTTP200 + status + 无403 + 无后端错误 + 有list")
    void I50_01_queryWithAuthCode(String dxdm, String authCode) throws Exception {
        requireLogin();
        Map<String, Object> b = pagedBody(dxdm, 1, 10);
        b.put("sys", Map.of("cllx", "select", "authCode", authCode));
        assertAccessible(b, dxdm + "(authCode=" + authCode + ")");
    }

    @ParameterizedTest(name = "I50-02 {0} MetaDataTest形态无403")
    @CsvSource({
            "SYS_SJGL_SJDX,KFZFW_PTGL_SJDX",
            "SYS_SJGL_SJZD,KFZFW_PTGL_SJZD",
            "SYS_SJGL_TYZD,QTQX_ZDGL",
            "KETTLE_GLPT_ZYGL,SJDS_KETTLE_ZYGL",
            "KETTLE_GLPT_ZHGL,SJDS_KETTLE_ZHGL",
            "SYS_QX_YHXX,KFZFW_QXGL_YHXX",
            "SYS_QX_QXXX,QTQX_QXXX",
            "SYS_LOG_SJSCCW,QTQX_SJSCCW"
    })
    @DisplayName("I50-02 仅dxdm查询：HTTP200 + status + 无403 + 无后端错误 + 有list")
    void I50_02_queryByDxdm(String dxdm, String authCode) throws Exception {
        requireLogin();
        assertAccessible(pagedBody(dxdm, 1, 10), dxdm);
    }

    /** 精确断言：HTTP 200、业务成功、无 403 字样、无后端异常关键字、返回 list */
    private static void assertAccessible(Map<String, Object> body, String scene) throws Exception {
        HttpResponse<String> r = rawPost(body, token);
        assertEquals(200, r.statusCode(), scene + " HTTP 非 200：" + r.statusCode() + " body=" + r.body());
        String raw = r.body();
        // 403 的精确判定：HTTP 200（拒绝 403）+ 无「没有操作权限」业务字样 + status=true。
        // 不用 raw.contains("403")——业务数据（SQL模板颜色值、分享码等）含 403 子串属正常噪音。
        assertFalse(raw.contains("没有操作权限"), scene + " 仍报没有操作权限：" + raw);
        JsonNode j = MAPPER.readTree(raw);
        assertNotNull(j, scene + " 空响应");
        ok(j, scene);
        assertTrue(j.path("data").has("list"), scene + " 无 list");
        assertTrue(totalOf(j) >= 0, scene + " 无 totalRow");
    }
}
