package cn.trimdata.sjsj.demo.seata;

import io.seata.spring.annotation.GlobalTransactional;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.annotation.PostConstruct;
import jakarta.annotation.Resource;
import javax.sql.DataSource;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Seata AT 模式演示（单数据源也能看到全局事务 / 分支事务），cloud profile 生效：
 * 1) GET /sjsj-ht/demo/seata/accounts                    查看账户余额
 * 2) GET /sjsj-ht/demo/seata/transfer?fail=false        正常转账：A-10、B+10，全局提交
 * 3) GET /sjsj-ht/demo/seata/transfer?fail=true         模拟异常：全局回滚，两条 update 都撤销
 * 4) GET /sjsj-ht/demo/seata/hold?seconds=40            持有一个长事务，用于在 Seata 控制台观察
 *
 * 观察点：
 * - Seata 控制台 http://192.168.1.25:7091 （seata/seata）可看到全局事务与分支事务
 * - 业务库 undo_log 表在事务执行期间有前后镜像
 */
@RestController
@RequestMapping("/demo/seata")
@Profile("cloud")
public class SeataDemoController {

    @Resource
    private DataSource dataSource;

    private JdbcTemplate jdbcTemplate;

    /** 启动时创建演示表并准备两个账户，保证开箱即用 */
    @PostConstruct
    public void init() {
        jdbcTemplate = new JdbcTemplate(dataSource);
        jdbcTemplate.execute("CREATE TABLE IF NOT EXISTS demo_account ("
                + "id BIGINT PRIMARY KEY, "
                + "name VARCHAR(32) NOT NULL, "
                + "balance DECIMAL(12,2) NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
        // 只在不存在时插入，避免重复启动把余额重置
        jdbcTemplate.update("INSERT IGNORE INTO demo_account(id, name, balance) VALUES (1, '账户A', 1000.00)");
        jdbcTemplate.update("INSERT IGNORE INTO demo_account(id, name, balance) VALUES (2, '账户B', 1000.00)");
    }

    @GetMapping("/accounts")
    public List<Map<String, Object>> accounts() {
        return jdbcTemplate.queryForList("SELECT id, name, balance FROM demo_account ORDER BY id");
    }

    /**
     * 保持一个全局事务 N 秒不提交：用于在 Seata 控制台/数据库里观察「进行中的事务」。
     */
    @GlobalTransactional(name = "demo-hold", rollbackFor = Exception.class)
    @GetMapping("/hold")
    public Map<String, Object> hold(@RequestParam(defaultValue = "30") int seconds) throws InterruptedException {
        jdbcTemplate.update("UPDATE demo_account SET balance = balance - 1 WHERE id = 1");
        Thread.sleep(Math.max(1, Math.min(seconds, 120)) * 1000L);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "事务已提交（观察窗口 " + seconds + " 秒）");
        result.put("accounts", accounts());
        return result;
    }

    /**
     * 全局事务：rollbackFor 必须显式写 Exception，否则受检异常不会触发回滚。
     *
     * 关于 name：
     * - 它只是「事务名称」标签，用于日志、Seata 控制台、监控指标展示，方便人看懂这次事务在干什么；
     * - 它不参与事务判定，name 相同的两次调用是两个彼此独立的全局事务；
     * - 真正的身份是运行时生成的 XID（如 192.168.1.24:8091:123456789），
     *   一个 XID 对应一次全局事务，分支事务（branch_id）挂在 XID 下；
     * - 如果不写 name，默认值是「类名.方法名」。
     */
    @GlobalTransactional(name = "demo-transfer", rollbackFor = Exception.class)
    @GetMapping("/transfer")
    public Map<String, Object> transfer(@RequestParam(defaultValue = "false") boolean fail) {
        jdbcTemplate.update("UPDATE demo_account SET balance = balance - 10 WHERE id = 1");
        if (fail) {
            // 抛出异常：Seata 会根据 undo_log 把上面那条 update 回滚
            throw new IllegalStateException("演示异常：A 已扣款，接下来回滚");
        }
        jdbcTemplate.update("UPDATE demo_account SET balance = balance + 10 WHERE id = 2");

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "全局事务提交：A -10，B +10");
        result.put("xidTip", "本次事务的 XID 可在 Seata 控制台 / 应用日志中查到");
        result.put("accounts", accounts());
        return result;
    }

    /**
     * 演示异常转结构化响应：异常从 @GlobalTransactional 方法抛出后，Seata 已完成回滚，
     * 这里把 HTTP 500 转成 200 + 可读 JSON，前端 raw 模式才能展示"回滚成功"的业务提示；
     * 否则 axios 只能拿到网络层错误（Cannot read properties of undefined (reading 'content-type')）。
     * 仅在本 controller 内生效，不影响其他接口。
     */
    @org.springframework.web.bind.annotation.ExceptionHandler(IllegalStateException.class)
    @org.springframework.web.bind.annotation.ResponseStatus(org.springframework.http.HttpStatus.OK)
    public Map<String, Object> handleDemoRollback(IllegalStateException e) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("result", "演示异常触发全局回滚：A 的扣款已撤销");
        result.put("error", e.getMessage());
        result.put("rolledBack", true);
        result.put("xidTip", "本次事务的 XID 可在 Seata 控制台 / 应用日志中查到");
        result.put("accounts", accounts());
        return result;
    }
}
