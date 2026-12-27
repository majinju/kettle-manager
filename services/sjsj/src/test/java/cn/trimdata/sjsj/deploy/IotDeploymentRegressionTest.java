package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #28 回归用例（部署后真实环境测试）：物联网管理系统在目标环境是否完整部署。
 *
 * <p>背景：物联网管理（WLWGL）的表与配置最初只落在开发库 sjsj2_dev，线上 my 业务库
 * sjsj2_zs 既缺 zhxf_* 表也缺 WLWGL 菜单/数据对象配置，导致"其他系统"列表无入口、
 * 相关页面全部不可用。本用例从用户可见入口逐层验证：系统入口 → 菜单树 → 8 个业务页面查询。</p>
 *
 * <p>运行参数（继承基类）：-Dsjsj.test.base-url / -Dsjsj.test.user / -Dsjsj.test.password。</p>
 */
@DisplayName("工单#28 物联网管理系统部署完整性")
class IotDeploymentRegressionTest extends BaseSmokeTest {

    /** 递归收集菜单树中所有 dm */
    private static void collectDms(JsonNode node, List<String> out) {
        if (node == null || node.isNull()) return;
        if (node.isArray()) {
            for (JsonNode child : node) collectDms(child, out);
            return;
        }
        if (node.isObject()) {
            String dm = node.path("dm").asText("");
            if (!dm.isBlank()) out.add(dm);
            JsonNode children = node.get("children");
            if (children != null) collectDms(children, out);
        }
    }

    @Test
    @DisplayName("I28-01 其他系统列表包含物联网管理入口")
    void I28_01_iotSystemListed() throws Exception {
        requireLogin();
        Map<String, Object> b = body("SYS_QX_QTQX", "getTreeCN");
        b.put("yobj", Map.of("treeModel", "cds"));
        JsonNode j = postStrict(b, token);
        ok(j, "系统列表 getTreeCN");
        boolean found = false;
        for (JsonNode item : j.path("data").path("list")) {
            if ("WLWGL".equals(item.path("dm").asText())) {
                found = true;
                assertEquals("物联网管理", item.path("mc").asText(), "物联网管理系统名称不对");
            }
        }
        assertTrue(found, "my 环境系统列表缺少 WLWGL（物联网管理）入口，物联网管理系统未部署：" + j);
    }

    @Test
    @DisplayName("I28-02 物联网管理菜单树完整（3 个二级菜单 + 8 个业务菜单）")
    void I28_02_iotMenuTreeLoaded() throws Exception {
        requireLogin();
        Map<String, Object> b = new LinkedHashMap<>();
        b.put("sys", Map.of("authCode", "QTQX_QXXX", "cllx", "cds"));
        b.put("yobj", Map.of("treeModel", "cds", "treeRoot", "WLWGL"));
        JsonNode j = postStrict(b, token);
        ok(j, "物联网菜单树 cds");
        JsonNode data = j.path("data");
        List<String> dms = new ArrayList<>();
        collectDms(data, dms);
        assertFalse(dms.isEmpty(), "物联网管理菜单树为空，treeRoot=WLWGL 未加载到任何菜单：" + j);
        for (String expected : new String[]{
                "WLWGL_WLW", "WLWGL_XTGL", "WLWGL_SJJR",
                "WLWGL_WGGL", "WLWGL_YCSB", "WLWGL_CJCJ",
                "WLWGL_XQGL", "WLWGL_ZCZXH", "WLWGL_SBYSXX", "WLWGL_BUILDINGS"}) {
            assertTrue(dms.contains(expected), "菜单树缺少节点 [" + expected + "]，实际=" + dms);
        }
    }

    @ParameterizedTest(name = "I28-03 页面[{2}]查询可用")
    @CsvSource({
            "WLWGL_WGGL,WLWGL_WGGL,网关管理",
            "WLWGL_YCSB,WLWGL_YCSB,用传上报",
            "WLWGL_CJCJ,WLWGL_CJCJ,数据采集",
            "WLWGL_XQGL,WLWGL_XQGL,小区管理",
            "WLWGL_ZCZXH,WLWGL_ZCZXH,支持型号",
            "WLWGL_SBYSXX,WLWGL_SBYSXX,设备原始信息",
            "WLWGL_BUILDINGS,WLWGL_BUILDINGS,总队建筑",
            "WLWGL_XHAJ,WLWGL_XHAJ,型号按键"
    })
    @DisplayName("I28-03 8 个物联网业务页面查询")
    void I28_03_iotPagesQueryable(String dxdm, String authCode, String mc) throws Exception {
        requireLogin();
        Map<String, Object> b = pagedBody(dxdm, 1, 10);
        b.put("sys", Map.of("cllx", "select", "authCode", authCode));
        b.put("yobj", Map.of("zyk", "kettle_default"));
        JsonNode j = postStrict(b, token);
        ok(j, "物联网页面查询 " + mc + "(" + dxdm + ")");
        JsonNode data = j.path("data");
        assertTrue(data.has("list"), mc + " 查询未返回 list：" + j);
        long total = totalOf(j);
        assertTrue(total > 0, mc + " 页面无可用数据（totalRow=" + total + "），物联网业务表未初始化：" + j);
    }
}
