package cn.trimdata.iframe;

import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.Layout;
import ch.qos.logback.core.UnsynchronizedAppenderBase;
import ch.qos.logback.core.encoder.Encoder;
import ch.qos.logback.core.encoder.LayoutWrappingEncoder;
import ch.qos.logback.core.status.ErrorStatus;
import cn.trimdata.constants.UtilConst;
import cn.trimdata.exception.MyException;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjzt.Db;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;

/**
 * 我的logback日志记录器，主要用于将错误日志记录到数据库中
 * @param <E>
 */
public class MyLogBackAppender<E extends ILoggingEvent> extends UnsynchronizedAppenderBase<E> {
    /**
     * 递归熔断：写日志表失败时 Druid 会打印 ERROR，该 ERROR 又会被本 appender 捕获再次写表，
     * 形成「写表失败 → 打 ERROR → 再写表」的死循环，且新消息会嵌入上一条完整 SQL，体积指数膨胀，
     * 曾导致单日产生 52G 日志。用线程标记隔离：当前线程正在写表期间产生的新日志直接丢弃。
     */
    private static final ThreadLocal<Boolean> WRITING = ThreadLocal.withInitial(() -> false);
    /**
     * 连续失败熔断：写表持续失败（如表不存在/库不可达）时，跳过后续写库，避免刷屏。
     * 协程池中的线程不固定，单靠 ThreadLocal 挡不住多线程递归，因此再加一个全局熔断计数。
     * 该熔断会吞掉后续写库失败日志，可能掩盖真实问题，因此默认关闭、由配置显式开启。
     */
    private static final java.util.concurrent.atomic.AtomicInteger FAIL_STREAK =
            new java.util.concurrent.atomic.AtomicInteger(0);
    private static final int MAX_FAIL_STREAK = 3;
    /**
     * 全局连续失败熔断开关，默认关闭。
     * 关闭（测试环境推荐）：每次写库失败都照常尝试并只向 System.err 精简输出，真实错误不被隐藏；
     * 开启（生产环境可选）：连续失败达到阈值后暂停入库，防止写库持续失败刷屏/递归膨胀。
     */
    private boolean failStreakEnabled = false;

    public void setFailStreakEnabled(boolean failStreakEnabled) {
        this.failStreakEnabled = failStreakEnabled;
    }
    /**
     * 线程池
     */
    private static InterfaceThreadPool tp;
    /**
     * 日志编码器
     */
    protected Encoder<E> encoder;
    /**
     * 消息编码器
     */
    protected Encoder<E> msgEncoder;
    /**
     * 数据库名称
     */
    private String dbName = UtilConst.DEFAULT;
    /**
     * 日志插入sql
     */
    private String insertSql;

    public void setDbName(String dbName) {
        this.dbName = dbName;
    }

    public void setInsertSql(String insertSql) {
        this.insertSql = insertSql;
    }
    public Encoder<E> getEncoder() {
        return this.encoder;
    }

    public void setEncoder(Encoder<E> encoder) {
        this.encoder = encoder;
    }

    public void start() {
        int errors = 0;
        if (this.encoder == null) {
            this.addStatus(new ErrorStatus("No encoder set for the appender named \"" + this.name + "\".", this));
            ++errors;
        }

        if (errors == 0) {
            super.start();
        }

    }

    public void setLayout(Layout<E> layout) {
        LayoutWrappingEncoder<E> lwe = new LayoutWrappingEncoder();
        lwe.setLayout(layout);
        lwe.setContext(this.context);
        this.encoder = lwe;
    }

    public void setMsgLayout(Layout<E> layout) {
        LayoutWrappingEncoder<E> lwe = new LayoutWrappingEncoder();
        lwe.setLayout(layout);
        lwe.setContext(this.context);
        this.msgEncoder = lwe;
    }

    @Override
    protected void append(E e) {
        if(tp!=null){
            //进行线程隔离，避免业务层面开启的事务导致后台日志表被锁
            tp.run(()->clrz(e));
        }else {
            clrz(e);
        }
    }

    /**
     * 处理日志
     * @param e 日志对象
     */
    public void clrz(E e){
        //递归标记（常开，与配置无关）：写表过程中本线程新产生的日志（典型为 Druid 的 execute error）
        //直接丢弃，避免「写表失败→打 ERROR→再写表」的同线程死循环。
        if (WRITING.get()) {
            return;
        }
        //全局熔断（可选，默认关闭）：仅在显式开启时才因连续失败跳过入库。
        if (failStreakEnabled && FAIL_STREAK.get() >= MAX_FAIL_STREAK) {
            return;
        }
        WRITING.set(true);
        try {
            String msg = new String(msgEncoder.encode(e));
            for(String hl:DictManager.zdMap("SYS_LOG_HTRZ_HL").keySet()){
                if(msg.contains(hl)){
                    //采用正则匹配，满足忽略条件的就进行忽略，不计入后台日志表
                    return;
                }
            }
            String[] msgs = new String(encoder.encode(e)).split("#!#");
            JSONObject p = JSON.parseObject(msgs[0]);
            p.put("message",StringUtil.substrByByte(msg,4000));
            p.put("id", StringUtil.getUUIDUpperStr());
            p.put("ssxm",Conf.getAppdm());
            Db.use(dbName).update(insertSql,p);
            //成功后清零连续失败计数（仅熔断开启时有意义）
            if (failStreakEnabled) {
                FAIL_STREAK.set(0);
            }
        }catch (MyException ex){
            //可控错误
        }catch (Exception ex){
            //失败时只向 System.err 输出精简提示（不经过 logback，避免再次触发本 appender），
            //消息截短防止嵌套 SQL 指数膨胀。
            //熔断关闭：每次都打印，真实错误不被隐藏；熔断开启：达到阈值后停止打印并熔断。
            if (failStreakEnabled) {
                int failures = FAIL_STREAK.incrementAndGet();
                if (failures <= MAX_FAIL_STREAK) {
                    System.err.println("MyLogBackAppender 写日志表失败(" + failures + "/" + MAX_FAIL_STREAK
                            + ")，已跳过该日志入库: " + brief(ex));
                    if (failures == MAX_FAIL_STREAK) {
                        System.err.println("MyLogBackAppender 连续写表失败，熔断中，后续错误日志不再尝试入库。");
                    }
                }
            } else {
                System.err.println("MyLogBackAppender 写日志表失败(熔断关闭)，已跳过该日志入库: " + brief(ex));
            }
        }finally {
            WRITING.set(false);
        }
    }

    /** 精简异常信息，防止嵌套 SQL 指数膨胀 */
    private static String brief(Throwable ex) {
        String cause = ex.getMessage() == null ? ex.getClass().getSimpleName() : ex.getMessage();
        return StringUtil.substrByByte(cause, 200);
    }

    public static InterfaceThreadPool getTp() {
        return tp;
    }

    public static void setTp(InterfaceThreadPool tp) {
        MyLogBackAppender.tp = tp;
    }
}
