package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;

import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 字典 zdList 拦截器回归测试（工单 #51）。
 *
 * <p>数据对象页 Query 会经统一入口发 sys.cllx=zdList 请求加载字典下拉。
 * 该操作不是 SQL 模板查询，而是字典对象 SYS_SJGL_TYZD 的自定义拦截器
 * {@code cn.trimdata.sjsj.ljq.sjgl.TyzdLjq#zdList}。若数据对象配置的 ljq 残留旧包名
 * {@code cn.benma666.*}，框架 Class.forName 失败后回退默认 Ljq 去找不存在的
 * "zdList" SQL 模板，弹窗报"没有配置对应的sql模板：zdList"。
 *
 * <p>本用例严格断言 HTTP 200 + 业务 status=true + 返回体无"sql模板"/后端异常关键字，
 * 可直接检出拦截器加载失败回归。继承 BaseSmokeTest 共享登录/token。</p>
 */
class DictZdListTest extends BaseSmokeTest {

    /** 数据对象页字典下拉实际使用的类别（sys_sjgl_tyzd.zdlb，两环境均存在的通用字典）。 */
    private static final String[] DICT_TYPES = {
            "SYS_BDHC_HCFS",   // 比对核查-核查方式
            "SYS_COMMON_JG"    // 通用-机构
    };

    @Test
    void zdListLoadsViaInterceptor() throws Exception {
        requireLogin();
        for (String zdlb : DICT_TYPES) {
            Map<String, Object> sys = new LinkedHashMap<>();
            sys.put("authCode", "QTQX_ZDGL");
            sys.put("cllx", "zdList");
            // 强制刷新数据对象基础信息缓存，确保断言的是数据库最新配置而非进程旧缓存
            sys.put("clearCache", true);
            Map<String, Object> req = new LinkedHashMap<>();
            req.put("sys", sys);
            req.put("yobj", Map.of("zdlb", zdlb));
            JsonNode result = postStrict(req, token);
            assertEquals(200, result.path("code").asInt(), "zdList(" + zdlb + ") 业务 code 非 200");
            assertTrue(result.path("status").asBoolean(false),
                    "zdList(" + zdlb + ") 业务失败：" + result.path("msg").asText());
            String raw = result.toString();
            assertFalse(raw.contains("没有配置对应的sql模板") || raw.contains("sql模板"),
                    "zdList(" + zdlb + ") 回退到 SQL 模板查找，拦截器未加载：" + raw);
            for (String keyword : BACKEND_ERROR_KEYWORDS) {
                assertFalse(raw.toLowerCase(java.util.Locale.ROOT).contains(keyword.toLowerCase(java.util.Locale.ROOT)),
                        "zdList(" + zdlb + ") 含后端错误[" + keyword + "]：" + raw);
            }
        }
    }
}
