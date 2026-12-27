package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * T-57 专项——服务重启后运行态作业必须被真实拉起，禁止"数据库 Running、内存无实例"假象。
 *
 * <h2>活检查清单</h2>
 * <ul>
 * <li>[ ] runningJobHasLiveInstanceAfterStartup — 数据载体 KETTLE_GLPT_ZYGL 中 yxzt=Running
 * 的作业，重启后 getLog 必须返回实时日志而非"该作业当前未运行"。</li>
 * </ul>
 *
 * <p>失败含义：作业扩展表 yxzt 停留在 Running，但 KettleManager.JobMap 无该作业实例，
 * 即用户看到的"运行中但实际没有运行"。</p>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class KettleRestartTest extends BaseSmokeTest {

    @Test
    @Order(1)
    void runningJobHasLiveInstanceAfterStartup() throws Exception {
        requireLogin();
        JsonNode jobs = post(pagedBody("KETTLE_GLPT_ZYGL", 1, 50), token);
        ok(jobs, "T-57 作业列表");
        JsonNode list = jobs.path("data").path("list");
        Assumptions.assumeTrue(list.isArray() && !list.isEmpty(), "环境无作业数据，无法验证 T-57");

        String runningKey = null;
        int runningId = -1;
        for (JsonNode job : list) {
            if ("Running".equalsIgnoreCase(job.path("yxzt").asText(""))) {
                runningId = firstJobId(job);
                runningKey = "kettle_default&" + runningId;
                break;
            }
        }
        Assumptions.assumeTrue(runningKey != null, "环境无运行态作业，无法验证 T-57");

        Map<String, Object> yobj = new LinkedHashMap<>();
        yobj.put("zyk", "kettle_default");
        yobj.put("key", runningKey);
        yobj.put("line", 0);
        Map<String, Object> logBody = body("KETTLE_GLPT_ZYGL", "getLog");
        logBody.put("yobj", yobj);

        JsonNode log = postStrict(logBody, token);
        ok(log, "T-57 运行态作业实时日志");
        String msg = log.path("msg").asText("");
        assertTrue(msg.length() > 0, "T-57 运行态作业 getLog 返回空日志：" + log);
        assertFalse(msg.contains("该作业当前未运行"),
                "T-57 复现：作业 " + runningId + " 数据库状态 Running，但服务重启后未恢复运行实例，getLog=" + msg);
    }
}
