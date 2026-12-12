package cn.trimdata.sjsj.myutils;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.Conf;
import cn.hutool.log.LogFactory;
import org.springframework.core.env.PropertySource;

/**
 * 我的配置源
 */
public class MyPropertySource extends PropertySource<Conf> {
    public MyPropertySource(String name, Conf source) {
        super(name, source);
    }

    public MyPropertySource(String name) {
        super(name);
    }

    @Override
    public Object getProperty(String name) {
        try {
            return Conf.getValByDict(name);
        }catch (MyException e){
            //忽略，数据库还未初始化
            LogFactory.get().trace("获取配置异常：{}",name,e);
            return null;
        }
    }
}
