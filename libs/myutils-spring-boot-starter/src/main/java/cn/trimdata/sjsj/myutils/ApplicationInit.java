package cn.trimdata.sjsj.myutils;

import cn.trimdata.constants.UtilConst;
import cn.trimdata.dict.Jmfs;
import cn.trimdata.domain.SysSjglSjzt;
import cn.trimdata.iframe.BasicObject;
import cn.trimdata.iframe.Conf;
import cn.trimdata.iframe.DictManager;
import cn.trimdata.iframe.MyLogBackAppender;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjzt.Db;
import cn.trimdata.sjzt.MyLambdaQuery;
import com.alibaba.fastjson2.JSON;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

/**
 * 应用初始化
 */
@Component
@Order(9999)
public class ApplicationInit extends BasicObject implements ApplicationRunner {
    @Autowired
    private UtilConfig utilConfig;
    @Override
    public void run(ApplicationArguments args) {
        //给日志管理设置线程池，用于写日志入库的线程隔离
        MyLogBackAppender.setTp(ThreadPool.use());
        //系统初始化加载自动设置系统属性
        for (String key: DictManager.zdMap("SYS_COMMON_XTSX").keySet()){
            System.setProperty(key,DictManager.zdMcByDm("SYS_COMMON_XTSX",key));
        }
        //根据配置文件修改default数据载体信息，便于系统中自动识别默认数据载体相关信息
        db().lambdaQuery(SysSjglSjzt.class).andEq(SysSjglSjzt::getDm,UtilConst.DEFAULT)
                .updateSelective(SysSjglSjzt.builder().ljc(Conf.getVal("spring.datasource.url"))
                        .yhm(Conf.getVal("spring.datasource.username"))
                        .mm(StringUtil.encodeing(Conf.getVal("spring.datasource.password"),
                                Jmfs.des,Db.getSjztEjmm(),null))
                        .lx(db().getDbType().name()).build());
        if(utilConfig.getDatasource()!=null){
            // 根据配置文件修改数据载体信息，便于系统中自动识别默认数据载体相关信息，
            // 从而支持所有数据载体采用配置文件进行配置，便于部署工作
            for(String dm: utilConfig.getDatasource().keySet()){
                SysSjglSjzt sjzt = utilConfig.getDatasource().get(dm);
                sjzt.setDm(dm);
                //加密密码更新到数据库
                sjzt.setMm(StringUtil.encodeing(sjzt.getMm(), Jmfs.des,Db.getSjztEjmm(),null));
                final MyLambdaQuery<SysSjglSjzt> sjztMyLambdaQuery = db().lambdaQuery(SysSjglSjzt.class);
                sjztMyLambdaQuery.andEq(SysSjglSjzt::getDm,dm);
                sjztMyLambdaQuery.updateSelectiveGeneral(sjzt);
                //解密密码备用
                sjzt.setMm(StringUtil.decodeing(sjzt.getMm(), Jmfs.des,Db.getSjztEjmm(),null));
            }
        }
        log.trace("系统属性：{}", JSON.toJSONString(System.getProperties()));
        log.info("启动成功,启动参数：{}", JSON.toJSONString(args));
    }
}
