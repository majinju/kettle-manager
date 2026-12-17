package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #53 回归用例（部署后真实环境测试，继承 BaseSmokeTest 共享登录/HTTP/断言）。
 *
 * <p>覆盖两处修复：</p>
 * <ol>
 *   <li>ys 演示环境"其他系统"只应含 数据世界(KFZFW)/数据大师(SJDS) 两个入口；
 *       修复前 getTreeCN 返回 SJDS-SJSJ/SHRMYY/ZYZY 三条多余入口，断言失败。</li>
 *   <li>自实现并发控制开关 benma666.login.bfkg 默认关闭且代码保留；
 *       修复前源码无 bfkg / postHandle 早退不释放许可，断言失败。</li>
 *   <li>演示环境系统清理属一次性工作，禁止进入共享增量补丁 04_patch.sql（防止合并到卖环境误删）。</li>
 * </ol>
 *
 * <p>运行参数（继承基类）：-Dsjsj.test.base-url / -Dsjsj.test.user / -Dsjsj.test.password。</p>
 * <p>源码断言用 -Dsjsj.test.repo-root 指定仓库根，默认当前工作目录。</p>
 */
@DisplayName("工单#53 演示环境还原与并发开关")
class Issue53RegressionTest extends BaseSmokeTest {

    /** 演示环境基线仅允许的系统代码 */
    private static final Set<String> ALLOWED = Set.of("KFZFW", "SJDS");

    /** 修复前混入的开发/正式环境系统代码，必须消失 */
    private static final Set<String> FORBIDDEN = Set.of("SJDS-SJSJ", "SHRMYY", "ZYZY");

    /** 从真实接口读取系统列表代码集合 */
    private static Set<String> systemDms() throws Exception {
        requireLogin();
        Map<String, Object> b = body("SYS_QX_QTQX", "getTreeCN");
        // 与前端 router.ts setRouter 的真实请求一致：treeModel=cds。
        // 不带该参数时 getTreeCN 返回含 QTQX 根节点的完整树，与"其他系统"下拉无关，
        // 会造成假阳性（误把根节点当成多余系统入口）。
        b.put("yobj", Map.of("treeModel", "cds"));
        JsonNode j = post(b, token);
        ok(j, "系统列表 getTreeCN");
        JsonNode list = j.path("data").path("list");
        assertTrue(list.isArray(), "系统列表 data.list 非数组：" + j);
        Set<String> dms = new LinkedHashSet<>();
        for (JsonNode item : list) {
            String dm = item.path("dm").asText("");
            assertFalse(dm.isBlank(), "系统列表存在空 dm：" + item);
            dms.add(dm);
        }
        return dms;
    }

    @Test
    @DisplayName("I53-01 系统列表只含数据世界/数据大师，无多余入口")
    void I53_01_onlyBaselineSystems() throws Exception {
        Set<String> dms = systemDms();
        for (String forbidden : FORBIDDEN) {
            assertFalse(dms.contains(forbidden),
                    "系统列表仍混入多余入口 [" + forbidden + "]，完整列表=" + dms);
        }
        for (String allowed : ALLOWED) {
            assertTrue(dms.contains(allowed),
                    "系统列表缺少基线系统 [" + allowed + "]，完整列表=" + dms);
        }
        assertEquals(ALLOWED, dms, "系统列表应精确等于基线两系统，实际=" + dms);
    }

    @ParameterizedTest(name = "I53-02 多余入口[{0}]已清除")
    @ValueSource(strings = {"SJDS-SJSJ", "SHRMYY", "ZYZY"})
    @DisplayName("I53-02 每条多余系统入口逐一确认清除")
    void I53_02_forbiddenSystemGone(String dm) throws Exception {
        assertFalse(systemDms().contains(dm), "多余系统入口 [" + dm + "] 仍存在");
    }

    @Test
    @DisplayName("I53-03 并发开关默认关闭且代码保留、演示环境清理不进增量补丁")
    void I53_03_concurrencySwitchAndPatch() throws Exception {
        Path root = Path.of(System.getProperty("sjsj.test.repo-root", "."));
        String yaml = Files.readString(root.resolve("services/sjsj/src/main/resources/application.yaml"));
        assertTrue(yaml.contains("bfkg: false"), "application.yaml 未默认关闭自实现并发控制(bfkg: false)");

        String interceptor = Files.readString(root.resolve(
                "libs/myutils-spring-boot-starter/src/main/java/cn/trimdata/sjsj/myutils/MyHandlerInterceptor.java"));
        assertTrue(interceptor.contains("boolean bfkg()"), "并发开关代码被删除，应保留不删除");
        assertTrue(interceptor.contains("if (bfkg())"), "preHandle 未按开关控制并发逻辑");

        // #53 清理仅针对演示环境的一次性工作，禁止进入共享增量补丁（否则合并到卖环境会误删需保留的系统）。
        // 用本补丁独有的完整删除语句作精确断言（04_patch.sql 中其他历史补丁也会删 sys_qx_qxxx，不能笼统匹配）。
        String patch = Files.readString(root.resolve("docs/deploy/mysql/db/04_patch.sql"));
        assertFalse(patch.contains("补丁 20"), "演示环境一次性清理不得作为共享补丁20进入增量脚本");
        assertFalse(patch.contains("WHERE dm LIKE '%SHRMYY%' OR dm LIKE '%ZYZY%'"),
                "演示环境系统清理语句不得写入共享增量补丁 04_patch.sql（会污染卖环境）");
    }

    @Test
    @DisplayName("I53-04 多余系统的数据对象已从接口消失")
    void I53_04_forbiddenDataObjectsGone() throws Exception {
        requireLogin();
        // 修复前 SHRMYY 共 10 个数据对象(含 V_ 视图对象)存在(total>=1)，修复后应为 0。
        for (String dxdm : new String[]{"SHRMYY_HLB_GPHSZS", "V_SHRMYY_HLB_HSRYXX_AKSTJ", "V_SHRMYY_HLB_ZLJC_KS_DBL"}) {
            Map<String, Object> b = body("SYS_SJGL_SJDX", "select");
            b.put("page", Map.of("pageNumber", 1, "pageSize", 5, "totalRequired", true, "orderBy", ""));
            b.put("yobj", Map.of("dxdm", dxdm));
            JsonNode j = post(b, token);
            ok(j, "数据对象查询 " + dxdm);
            assertEquals(0, totalOf(j), "多余系统数据对象仍存在：" + dxdm);
        }
    }
}
