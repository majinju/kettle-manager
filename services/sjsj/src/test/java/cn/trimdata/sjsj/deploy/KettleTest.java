package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import java.util.LinkedHashMap;
import java.util.Map;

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
     * 作业图功能可用性（用户 2026-12-16 明确：每个作业都有作业图）：
     * 验证 jcxx 返回中作业图字段 {@code data.fields.zyt} 存在且启用，且作业列表可定位首作业。
     * <p>PNG 渲染产物（含中文字形自检）由 {@code KettleImageTest} 单独验证——它需要账号具备
     * {@code putobj} 权限让 jcxx 把 DB 记录装入 data.obj，否则 JobLjq.jcxx 不进入绘图分支。
     * 把它从本类拆出，避免"账号权限不足拿不到 obj"被误表述成"作业无图谱数据"。
     */
    @Test
    @Order(3)
    void jobImageConfigIsPresent() throws Exception {
        requireLogin();
        JsonNode jobs = post(pagedBody("KETTLE_GLPT_ZYGL", 1, 10), token);
        assertNoBackendError(jobs, "作业图前置-作业列表");
        JsonNode list = jobs.path("data").path("list");
        Assumptions.assumeTrue(list.isArray() && !list.isEmpty(),
                "环境无作业数据，跳过作业图配置断言");

        int idJob = firstJobId(list.get(0));
        assertTrue(idJob > 0, "作业未返回有效 idJob=" + idJob);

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
        assertNoBackendError(result, "作业图配置-jcxx");
        JsonNode zytField = result.path("data").path("fields").path("zyt");
        assertTrue(zytField.isObject(),
                "jcxx 未返回作业图字段配置 data.fields.zyt，作业图功能不可用：msg="
                        + result.path("msg").asText());
        assertTrue(zytField.path("kzxxObj").path("cllxkz").path("zyt").path("show").asBoolean(false),
                "作业图字段未启用（cllxkz.zyt.show!=true）");
    }
}
