package cn.trimdata.sjsj;

import org.springframework.stereotype.Component;

import cn.trimdata.dict.LjqType;
import cn.trimdata.iframe.BasicObject;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.web.LjqInterface;
import cn.trimdata.sjsj.web.LjqManager;

/**
 * 定制-默认拦截器
 */
@Component("DzDefaultLjq")
public class DzDefaultLjq extends BasicObject implements LjqInterface {
    public Result getSql(MyParams myParams) {
        log.debug("获取sql：{},{}", myParams.sjdx().getDxdm(), myParams.sys().getCllx());
        myParams.sys().setLjqType(LjqType.kjmrljq);
        return success("获取sql成功", LjqManager.getSql(myParams));
    }
}
