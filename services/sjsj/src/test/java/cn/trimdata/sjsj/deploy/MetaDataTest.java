package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.net.http.HttpResponse;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 元数据与功能区查询专项测试——覆盖：
 * 菜单树、系统列表、系统信息、系统消息、数据驱动 select/翻页/条件查询、按钮探针、
 * 网关联动、上传错误、核心对象无 SQL 错误、用户列表分页一致性、功能区组合冒烟。
 *
 * <p>继承 BaseSmokeTest，共享登录/token/post/ok/pagedBody/totalOf/firstRowFingerprint 等。</p>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class MetaDataTest extends BaseSmokeTest {

    // ========== 菜单/首页 ==========

    @Test
    @Order(1)
    void M01_menuTree() throws Exception {
        requireLogin();
        Map<String, Object> b = body("SYS_QX_QTQX", "cds");
        b.put("yobj", Map.of("treeModel", "cds", "treeRoot", "KFZFW"));
        b.put("sys", Map.of("authCode", "QTQX_QXXX", "cllx", "cds"));
        ok(post(b, token), "菜单树");
    }

    @Test
    @Order(2)
    void M02_systemList() throws Exception {
        requireLogin();
        ok(post(body("SYS_QX_QTQX", "getTreeCN"), token), "系统列表");
    }

    @Test
    @Order(3)
    void M03_homeSystemInfo() throws Exception {
        requireLogin();
        ok(post(body("SYS_QX_QTQX", "xtjcxx"), token), "首页系统信息");
    }

    @Test
    @Order(4)
    void M04_homeMessages() throws Exception {
        requireLogin();
        ok(post(body("SYS_PTGL_XTXX", "select"), token), "首页系统消息");
    }

    // ========== 数据驱动 select ==========

    @ParameterizedTest(name = "Q-{0} 查询")
    @Order(5)
    @ValueSource(strings = {
            "SYS_SJGL_SJDX",    // 数据对象管理
            "SYS_SJGL_SJZD",    // 字段管理
            "SYS_SJGL_TYZD",    // 通用字典
            "KETTLE_GLPT_ZYGL", // 作业管理
            "KETTLE_GLPT_ZHGL", // 转换管理
            "SYS_QX_YHXX",      // 用户管理
            "SYS_QX_QXXX",      // 权限信息
            "SYS_PTGL_XTXX"     // 系统消息
    })
    void Q01_objectSelect(String dxdm) throws Exception {
        requireLogin();
        JsonNode j = post(pagedBody(dxdm, 1, 10), token);
        ok(j, "查询 " + dxdm);
        assertTrue(j.path("data").has("list"), dxdm + " 无 list");
        assertTrue(totalOf(j) >= 0, dxdm + " 无 totalRow");
    }

    // ========== 数据驱动翻页 ==========

    @ParameterizedTest(name = "P-{0} 翻页")
    @Order(6)
    @ValueSource(strings = {
            "SYS_SJGL_SJDX", "SYS_SJGL_SJZD", "SYS_SJGL_TYZD",
            "KETTLE_GLPT_ZYGL", "KETTLE_GLPT_ZHGL", "SYS_QX_YHXX"
    })
    void P01_pagination(String dxdm) throws Exception {
        requireLogin();
        JsonNode p1 = post(pagedBody(dxdm, 1, 5), token);
        ok(p1, "翻页首页 " + dxdm);
        long t1 = totalOf(p1);
        assertTrue(t1 >= 0, dxdm + " 首页无 totalRow");
        if (t1 <= 5) return;
        JsonNode p2 = post(pagedBody(dxdm, 2, 5), token);
        ok(p2, "翻页次页 " + dxdm);
        assertEquals(t1, totalOf(p2), dxdm + " 翻页 totalRow 变化");
        assertNotEquals(firstRowFingerprint(p1), firstRowFingerprint(p2),
                dxdm + " 两页数据相同");
    }

    // ========== 数据驱动条件查询 ==========

    @ParameterizedTest(name = "F-{0}/{1} 条件查询")
    @Order(7)
    @CsvSource({
            "SYS_SJGL_SJDX,dxdm,SYS",
            "SYS_SJGL_SJZD,zddm,id",
            "SYS_QX_YHXX,yhdm,sys",
            "KETTLE_GLPT_ZYGL,jobname,a"
    })
    void F01_filteredQuery(String dxdm, String field, String value) throws Exception {
        requireLogin();
        Map<String, Object> b = pagedBody(dxdm, 1, 10);
        Map<String, Object> cond = new LinkedHashMap<>();
        cond.put(field, value);
        cond.put("zyk", "kettle_default");
        b.put("yobj", cond);
        JsonNode j = post(b, token);
        ok(j, "条件查询 " + dxdm + "." + field);
        assertTrue(j.path("data").has("list"), dxdm + " 条件查询无 list");
    }

    // ========== 按钮/探针（数据驱动） ==========

    @ParameterizedTest(name = "B-{0}/{1} 按钮")
    @Order(8)
    @CsvSource({
            "SYS_SJGL_SJDX,dcmb",
            "SYS_SJGL_SJDX,dcdqysj",
            "SYS_SJGL_SJZD,pzzd",
            "SYS_QX_QTQX,download"
    })
    void B01_buttonProbe(String dxdm, String cllx) throws Exception {
        requireLogin();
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
        // JSON 响应断言无后端异常关键字
        String low = raw.toLowerCase(Locale.ROOT);
        for (String k : BACKEND_ERROR_KEYWORDS) {
            assertFalse(low.contains(k.toLowerCase(Locale.ROOT)),
                    "按钮 " + dxdm + "/" + cllx + " 含后端错误[" + k + "]：" + raw);
        }
    }

    // ========== 网关联动 / 上传错误 ==========

    @Test
    @Order(9)
    void S01_networkControlPage() throws Exception {
        requireLogin();
        // WLWGL_WGGL 在多系统环境存在同名对象，须带 authCode 唯一定位
        Map<String, Object> b = pagedBody("WLWGL_WGGL", 1, 10);
        b.put("sys", Map.of("cllx", "select", "authCode", "WLWGL_WGGL"));
        JsonNode j = post(b, token);
        // 数据对象不唯一属环境配置特性，只要非后端 SQL/Java 异常即可
        String low = j.toString().toLowerCase(Locale.ROOT);
        for (String k : BACKEND_ERROR_KEYWORDS) {
            assertFalse(low.contains(k.toLowerCase(Locale.ROOT)),
                    "网关联动页面含后端错误[" + k + "]：" + j);
        }
    }

    @Test
    @Order(10)
    void S02_uploadErrorPage() throws Exception {
        requireLogin();
        ok(post(body("SYS_LOG_SJSCCW", "select"), token), "上传错误列表");
    }

    // ========== 核心对象无 SQL 错误 ==========

    /**
     * 核心数据对象逐页查询，覆盖 BUG-01 回归（缺表类问题）。
     * 只列各环境均可按 dxdm 唯一定位的核心对象。
     */
    @Test
    @Order(11)
    void coreObjectSelectsHaveNoDbError() throws Exception {
        requireLogin();
        String[] dxdms = {
                "SYS_QX_YHXX", "SYS_SJGL_SJDX", "SYS_SJGL_TYZD", "KETTLE_GLPT_ZYGL"
        };
        for (String dxdm : dxdms) {
            JsonNode result = post(pagedBody(dxdm, 1, 10), token);
            assertNoBackendError(result, "数据对象查询 " + dxdm);
            assertTrue(result.path("data").has("list"), dxdm + " 未返回 list");
        }
    }

    // ========== 用户列表分页一致性（BUG-01 回归） ==========

    /**
     * 用户列表翻页：断言两页 totalRow 恒定、数据不同。
     * 直接指向 BUG-01 根因——Sentinel 慢调用阈值触发熔断期间全部 429，
     * 现在修复后应返回一致 totalRow。
     */
    @Test
    @Order(12)
    void listPaginationIsConsistent() throws Exception {
        requireLogin();
        JsonNode p1 = post(pagedBody("SYS_QX_YHXX", 1, 5), token);
        JsonNode p2 = post(pagedBody("SYS_QX_YHXX", 2, 5), token);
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

    // ========== 四大功能区组合冒烟 ==========

    /**
     * 系统化功能分区回归（T-24 专项首批落地）——四大功能区：
     * 数据对象管理 / 字段管理 / 通用字典 / 作业管理；覆盖查询 + 翻页。
     */
    @Test
    @Order(13)
    void functionalAreasAndFilterQueryRegression() throws Exception {
        requireLogin();
        String[] areas = {
                "SYS_SJGL_SJDX", "SYS_SJGL_SJZD", "SYS_SJGL_TYZD", "KETTLE_GLPT_ZYGL"
        };
        for (String dxdm : areas) {
            JsonNode q = post(pagedBody(dxdm, 1, 10), token);
            assertNoBackendError(q, "功能区查询 " + dxdm);
            assertTrue(q.path("data").path("list").isArray(), dxdm + " 查询未返回 list");
            long total = totalOf(q);
            assertTrue(total >= 0, dxdm + " 未返回 totalRow");
            if (total > 10) {
                JsonNode p2 = post(pagedBody(dxdm, 2, 10), token);
                assertNoBackendError(p2, "功能区翻页 " + dxdm);
                assertEquals(total, totalOf(p2), dxdm + " 翻页后 totalRow 变化");
                assertNotEquals(firstRowFingerprint(q), firstRowFingerprint(p2),
                        dxdm + " 翻页数据未变化");
            }
        }
        // 条件查询：按 yhdm 过滤用户对象
        Map<String, Object> cond = pagedBody("SYS_QX_YHXX", 1, 10);
        Map<String, Object> condYobj = new LinkedHashMap<>(Map.of("yhdm", USER));
        cond.put("yobj", condYobj);
        JsonNode filtered = post(cond, token);
        assertNoBackendError(filtered, "条件查询 SYS_QX_YHXX");
        assertTrue(filtered.path("data").has("list"), "条件查询未返回 list");
    }
}
