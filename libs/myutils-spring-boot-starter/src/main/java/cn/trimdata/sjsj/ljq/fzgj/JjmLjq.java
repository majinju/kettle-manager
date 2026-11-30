package cn.trimdata.sjsj.ljq.fzgj;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.main.Mmjjm;
import cn.trimdata.sjsj.web.DefaultLjq;
import org.springframework.context.annotation.Scope;
import org.springframework.stereotype.Component;

/**
 * 加解密
 */
@Component("SYS_FZGJ_JJM")
@Scope("prototype")
public class JjmLjq extends DefaultLjq {
    @Override
    public Result insert(MyParams myParams) throws MyException {
        return Mmjjm.jjm(myParams);
    }
}
