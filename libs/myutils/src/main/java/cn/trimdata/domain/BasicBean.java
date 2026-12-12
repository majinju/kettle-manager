package cn.trimdata.domain;

import cn.trimdata.exception.MyException;
import cn.trimdata.myutils.ClassUtil;
import cn.trimdata.json.MyJSONObject;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjzt.Db;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONReader;
import lombok.Getter;
import lombok.Setter;
import org.beetl.sql.core.TailBean;

import org.beetl.sql.annotation.entity.Table;
import java.io.Serializable;
import java.util.Map;


/**
* 基础bean <br/>
* date: 2019年4月17日 <br/>
* @author jingma
* @version 0.2
*/
@Getter
@Setter
public class BasicBean extends TailBean implements Serializable{

    /**
    *
    */
    private static final long serialVersionUID = 1710639538662210517L;
    /**
     * 行样式
     */
    private String rowStyle;
    public BasicBean(){
    }

    @Override
    public Object get(String key) {
        Object val = tailsToJSONObject().get(key);
        if(val==null){
            return toJSONObject().get(key);
        }else {
            return val;
        }
    }
    public boolean containsKey(String key){
        return StringUtil.isNotBlank(get(key));
    }

    @Override
    public void set(String key, Object value) {
        //这里不需要采用类工具兼容注入属性和map两个场景，会导致死循环，需要兼容场景时直接使用类工具设置即可。
        super.set(key,value);
    }

    /**
     * 设置额外信息
     * @param tails 额外信息
     */
    public void setTails(Map tails){
        extMap = tails;
    }
    /**
     * 转为json对象
     */
    public MyJSONObject toJSONObject(){
        return MyJSONObject.parseObject(toString());
    }
    @Override
    public String toString() {
        return JSON.toJSONString(this);
    }

    @Override
    public Object clone() {
        return toJSONObject().toJavaObject(this.getClass());
    }

    /**
     * @return 扩展参数转换出的json对象
     */
    public MyJSONObject tailsToJSONObject(){
        return new MyJSONObject(super.getTails());
    }

    /**
     * 根据bean获取对象代码
     * @param t bean类
     * @param <T> 泛型
     * @return 对象代码
     */
    public static <T extends BasicBean> String beanToDxdm(Class<T> t) {
        Table table = t.getAnnotation(Table.class);
        if(table==null){
            throw new MyException("你设置的类没有配置表，无法自动转换获取对象代码："+ t.getName());
        }
        String dxdm = table.name().toUpperCase();
        long count = Db.use().lambdaQuery(SysSjglSjdx.class)
                .andEq(SysSjglSjdx::getDxdm, dxdm).count();
        if(count!=1){
            throw new MyException("你设置的类自动转换得到的对象代码找到对应的对象配置："+dxdm);
        }
        return dxdm;
    }

    @Override
    public Map<String, Object> getTails() {
        Map<String, Object> tails = super.getTails();
        if(tails==null||tails.size()==0){
            return null;
        }
        return tails;
    }
}
