package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #27 回归用例（源码静态断言 + 部署后真实环境测试）。
 *
 * <p>覆盖用户 #1376 反馈的通用性要求：撤销只兼容 pageSize 的定制写法，
 * 恢复 {@code cllxkz.select.pagekz} 整个对象在 selectReqData 构造之后深合并，
 * 并整体迁移历史根级 pagerConfig；同时验证 my 库验证码权限 fqx 与名称编码修复。</p>
 */
@DisplayName("工单#27 角色授权权限树与 pagekz 通用合并")
class Issue27RegressionTest extends BaseSmokeTest {

    private static String repoFile(String rel) throws Exception {
        Path root = Path.of(System.getProperty("sjsj.test.repo-root", "."));
        return Files.readString(root.resolve(rel));
    }

    @Test
    @DisplayName("I27-01 MySelectGrid 恢复 pagekz 整对象合并，无 pageSize 定制兼容")
    void I27_01_pagekzDeepMergeRestored() throws Exception {
        String grid = repoFile("web/sjsj-vue3-ts/src/components/MySelectGrid/index.tsx");
        assertFalse(grid.contains("configuredPageSize"), "仍保留只兼容 pageSize 的定制写法");
        int merge = grid.indexOf("myData = assignDeep(myData, selectPagekz)");
        int req = grid.indexOf("myData.selectReqData = {");
        assertTrue(merge > req && req > 0, "pagekz 深合并须在 selectReqData 重建之后（回归自 a5486cc）");
        assertTrue(grid.contains("pagerConfig: selectPagekz.pagerConfig"), "历史根级 pagerConfig 未整对象迁移");
    }

    @Test
    @DisplayName("I27-02 04_patch.sql 含补丁27/28 且幂等限定")
    void I27_02_patchHasIdempotentFixes() throws Exception {
        String patch = repoFile("docs/deploy/mysql/db/04_patch.sql");
        assertTrue(patch.contains("补丁 27") && patch.contains("c.fqx IS NULL"), "缺少补丁27或幂等条件");
        assertTrue(patch.contains("补丁 28") && patch.contains("c.mc LIKE 'ç%'"), "缺少补丁28或幂等条件");
    }

    @Test
    @DisplayName("I27-03 角色授权一次拉全量树，验证码节点层级与中文正确")
    void I27_03_roleAuthTreeFullAndCaptchaCorrect() throws Exception {
        requireLogin();
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sjdx", Map.of("dxdm", "SYS_QX_QXXX_JSSQ", "id", "11E3EB1BF4074852966B5872209D1A1C"));
        body.put("sys", Map.of("authCode", "KFZFW_QXGL_JSGL_jssq", "cllx", "select"));
        body.put("page", Map.of("pageNumber", 1, "pageSize", 50000, "totalRequired", true, "orderBy", ""));
        body.put("yobj", Map.of("yxx", "1", "sfsxjg", "0", "js", "798068066E8A4BD3A57F85A231A9F322"));
        JsonNode r = postStrict(body, token);
        ok(r, "角色授权 select");
        assertTrue(r.path("data").path("totalRow").asInt(0) >= 1442, "角色授权总数应 >=1442");
        JsonNode list = r.path("data").path("list");
        assertTrue(list.isArray() && list.size() >= 1442,
                "须一次返回全量权限用于组树，实际 " + (list.isArray() ? list.size() : -1));
        JsonNode captcha = null;
        for (JsonNode n : list) {
            if ("QTQX_MRDL_scyzm".equals(n.path("dm").asText())) {
                captcha = n;
                break;
            }
        }
        assertNotNull(captcha, "全量权限中缺少 QTQX_MRDL_scyzm");
        assertEquals("生成验证码", captcha.path("mc").asText(), "验证码菜单名称乱码或未修正");
        assertEquals("29DB855EDC804553ABD4B2EC056814FE", captcha.path("fqx").asText(),
                "验证码菜单父节点应为 QTQX_MRDL");
    }
}
