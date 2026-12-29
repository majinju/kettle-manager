package cn.trimdata.sjsj.deploy;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 工单 #36 回归用例（部署后真实环境测试，继承 BaseSmokeTest 共享登录/HTTP/断言）。
 *
 * <p>覆盖 Bug#2：虚拟对象载体视图 v_xndx 缺失。</p>
 * <ul>
 *   <li>现象：xndx 虚拟对象（dxlx='xndx'）的 select 分页查询报
 *       {@code Table 'sjsj2_zs.v_xndx' doesn't exist}（ys 为 sjsj2_dev.v_xndx），
 *       业务 status=false、code=500。</li>
 *   <li>根因：xndx 对象未配置专属拦截器（ljq 为空）时回退 DefaultLjq，
 *       其按 {@code myParams.sql().setFrom(sjdx.getJtdx())} 把 FROM 指向载体视图
 *       v_xndx；而该视图 DDL 从未纳入仓库初始化（Oracle 源 SJSJ2_DEV.sql 有
 *       {@code CREATE OR REPLACE VIEW V_XNDX}，MySQL 移植缺失），my/ys 库均无定义。</li>
 *   <li>修法：在 04_patch.sql 幂等补建 v_xndx 占位视图（仅 id/repeat 两列，供
 *       count 分页与元数据加载使用），并应用到 ys/my 服务器库。</li>
 * </ul>
 *
 * <p>运行参数（继承基类）：-Dsjsj.test.base-url / -Dsjsj.test.user / -Dsjsj.test.password。</p>
 * <p>源码断言用 -Dsjsj.test.repo-root 指定仓库根，默认当前工作目录。</p>
 */
@DisplayName("工单#36 虚拟对象载体视图 v_xndx 缺失回归")
class Issue36RegressionTest extends BaseSmokeTest {

    /** 触发 v_xndx 的 xndx 虚拟对象：ljq 为空回退 DefaultLjq，FROM 指向 v_xndx。 */
    private static final String[] XNDX_VIEWS = {
            "SYS_COMMON_XNDX", "SYS_COMMON_XTQTZD", "SYS_FZGJ_JJM", "SYS_TYGJ_SQLZX"
    };

    /** 04_patch.sql 中补建 v_xndx 的权威语句特征（用于源码固化断言）。 */
    private static final String PATCH_MARKER = "CREATE OR REPLACE VIEW";

    /**
     * 解析仓库根：优先用 -Dsjsj.test.repo-root；未指定时从当前工作目录向上查找
     * 含 docs/deploy/mysql/db/04_patch.sql 的目录（surefire 工作目录是模块目录
     * services/sjsj，直接 resolve 会落到模块内，故需向上定位仓库根）。
     */
    private static Path repoRoot() {
        String prop = System.getProperty("sjsj.test.repo-root");
        if (prop != null && !prop.isBlank()) {
            return Path.of(prop);
        }
        Path dir = Path.of(".").toAbsolutePath();
        while (dir != null) {
            if (Files.exists(dir.resolve("docs/deploy/mysql/db/04_patch.sql"))) {
                return dir;
            }
            dir = dir.getParent();
        }
        throw new IllegalStateException("未能定位仓库根（docs/deploy/mysql/db/04_patch.sql 不存在）");
    }

    @ParameterizedTest(name = "I36-01 虚拟对象[{0}] select 无后端错误")
    @ValueSource(strings = {"SYS_COMMON_XNDX", "SYS_COMMON_XTQTZD", "SYS_FZGJ_JJM", "SYS_TYGJ_SQLZX"})
    @DisplayName("I36-01 xndx 虚拟对象 select 不再报 v_xndx 缺失")
    void I36_01_xndxSelectNoBackendError(String dxdm) throws Exception {
        requireLogin();
        Map<String, Object> b = selectBody(dxdm);
        JsonNode j = post(b, token);
        // 修复前：status=false、msg 含 "Table 'xxx.v_xndx' doesn't exist"（命中 doesn't exist 关键字）。
        // 修复后：业务成功且无后端错误关键字。
        ok(j, "虚拟对象 select " + dxdm);
    }

    @Test
    @DisplayName("I36-02 v_xndx 补建补丁已固化进 04_patch.sql（幂等可重放）")
    void I36_02_patchFixedInView() throws Exception {
        String patch = Files.readString(repoRoot().resolve("docs/deploy/mysql/db/04_patch.sql"));
        assertTrue(patch.contains(PATCH_MARKER),
                "04_patch.sql 缺少 CREATE OR REPLACE VIEW 补建语句（v_xndx 修复未固化）");
        assertTrue(patch.toLowerCase().contains("v_xndx"),
                "04_patch.sql 未包含 v_xndx 视图补建（Bug#2 修复缺失）");
    }
}