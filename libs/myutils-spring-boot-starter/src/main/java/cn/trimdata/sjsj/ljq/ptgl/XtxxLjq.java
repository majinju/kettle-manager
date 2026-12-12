package cn.trimdata.sjsj.ljq.ptgl;

import cn.trimdata.domain.SysPtglXtxx;
import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.web.DefaultLjq;
import cn.trimdata.sjsj.web.XtxxWebSocket;
import org.springframework.context.annotation.Scope;
import org.springframework.stereotype.Component;

/**
 * 系统消息拦截器
 */
@Component("SYS_PTGL_XTXX")
@Scope("prototype")
public class XtxxLjq extends DefaultLjq {
    /**
     * 消息推送
     */
    public Result xxts(MyParams myParams) throws MyException {
        XtxxWebSocket.sendMsg(myParams.getObject(KEY_YOBJ,
                SysPtglXtxx.class),myParams.user());
        return success("消息推送成功");
    }
}
