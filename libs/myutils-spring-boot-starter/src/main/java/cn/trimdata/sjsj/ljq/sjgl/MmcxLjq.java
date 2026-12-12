package cn.trimdata.sjsj.ljq.sjgl;

import cn.trimdata.crypt.DesUtil;
import cn.trimdata.domain.SysSjglSjzd;
import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.Conf;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjsj.web.DefaultLjq;
import com.alibaba.fastjson2.JSONObject;

/**
 * 密码查看拦截器
 */
public class MmcxLjq extends DefaultLjq {
    public Result insert(MyParams myParams) {
        JSONObject yobj = myParams.getJSONObject(KEY_YOBJ);
        try {
            String val = yobj.getString("value");
            String dataPwd = Conf.getUtilConfig().getData().getPassword();
            SysSjglSjzd field = yobj.getObject("field", SysSjglSjzd.class);
            String pwd = field.getKzxxObj().getString("$.kjkz.mm");
            String jmsf = valByDef(field.getKzxxObj().getString("$.kjkz.jmsf"),"des");
            String ejmm;
            switch (jmsf){
                case "md5":
                    return failed("md5算法不支持解密");
                case "des":
                    ejmm = DesUtil.encrypt(pwd,dataPwd);
                    break;
                case "sm3":
                    //国产加密算法
                default:
                    throw new MyException("暂不支持的算法："+jmsf);
            }
            if((StringUtil.isNotBlank(yobj.getString("ejmm"))&&yobj.getString("ejmm")
                    .equals(ejmm))||dataPwd.equals(yobj.getString("yjmm"))){
                //输入的二级密码正确或一级密码正确
                return success(StringUtil.desDeByField(val,field));
            }else{
                return failed("密码不正确");
            }
        } catch (MyException e) {
            return failed("获取密码出错："+e.getMessage());
        } catch (Exception e) {
            log.error("获取密码失败",e);
            return failed("获取密码出错："+e.getMessage());
        }
    }
}
