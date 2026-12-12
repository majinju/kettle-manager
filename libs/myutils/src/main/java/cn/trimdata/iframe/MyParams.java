package cn.trimdata.iframe;

import cn.trimdata.domain.SysQxYhxx;
import cn.trimdata.domain.SysSjglSjdx;
import cn.trimdata.domain.SysSjglSjzd;
import cn.trimdata.exception.BusinessException;
import cn.trimdata.json.MyJSONObject;
import cn.trimdata.params.Other;
import cn.trimdata.params.Sql;
import cn.trimdata.params.Sys;
import cn.trimdata.params.Znjh;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.JSONReader;
import lombok.Getter;
import lombok.Setter;
import lombok.extern.slf4j.Slf4j;

import java.util.Map;

/**
 * 我的参数对象
 */
@Setter
@Getter
@Slf4j
public class MyParams extends MyJSONObject {

    public MyParams(){
    }

    public MyParams(Map<String, Object> map) {
        super(map);
    }

    public MyParams(boolean ordered) {
        super(ordered);
    }

    public MyParams(int initialCapacity) {
        super(initialCapacity);
    }

    public MyParams(int initialCapacity, boolean ordered) {
        super(initialCapacity, ordered);
    }

    public static MyParams parseObject(String text) {
        return parseObject(text, new JSONReader.Feature[0]);
    }
    /**
     * 解析字符串为JSON对象
     */
    public static MyParams parseObject(String text, JSONReader.Feature... features) {
        JSONObject obj;
        try{
            obj = JSON.parseObject(text, features);
            if(obj==null){
                return new MyParams();
            }else {
                //fastjson2 的 JSONObject 自身就是 Map，直接传入即可
                return new MyParams(obj);
            }
        }catch (Throwable e){
            throw new BusinessException("解析json参数失败，请检查参数格式："+text,e);
        }
    }

    /**
     * 获取yobj参数的对象
     * <p>
     * 返回 {@link MyJSONObject} 而非普通 JSONObject，这样 {@code yobj().set("$.a.b", v)} 与
     * {@code yobj().getString("$.a.b")} 仍具备 JSONPath 能力（迁移 fastjson2 后的替代方案）。
     * </p>
     */
    public MyJSONObject yobj(){
        return object(KEY_YOBJ, MyJSONObject.class);
    }
    /**
     * 获取yobj参数的对象
     */
    public MyJSONObject obj(){
        return object(KEY_OBJ, MyJSONObject.class);
    }
    /**
     * 处理类型扩展
     */
    public MyJSONObject cllxkz(){
        return object("cllxkz", MyJSONObject.class);
    }
    /**
     * 获取yobj参数的对象
     */
    public <T> T yobj(Class<T> t){
        return object(KEY_YOBJ,t);
    }
    /**
     * 获取yobj参数的对象
     */
    public <T> T obj(Class<T> t){
        return object(KEY_OBJ,t);
    }
    /**
     * 获取用户对象
     */
    public SysQxYhxx user(){
        return getObject(KEY_USER,SysQxYhxx.class);
    }
    /**
     * @return 分页参数的对象
     */
    public PageInfo page(){
        return object(KEY_PAGE, PageInfo.class);
    }
    /**
     * 数据对象
     */
    public SysSjglSjdx sjdx(){
        return object(KEY_SJDX, SysSjglSjdx.class);
    }
    /**
     * 智能交换参数
     */
    public Znjh znjh(){
        return object(KEY_ZNJH, Znjh.class);
    }
    /**
     * sql查询相关参数
     */
    public Sql sql(){
        return object(KEY_SQL, Sql.class);
    }
    /**
     * 系统参数
     */
    public Sys sys(){
       return object(KEY_SYS, Sys.class);
    }
    /**
     * 系统参数
     */
    public Other other(){
        return object(KEY_OTHEROBJ, Other.class);
    }
    /**
     * 全部字段信息
     */
    public Map<String, SysSjglSjzd> fields(){
        Map map = object(KEY_FIELDS, Map.class);
        map.forEach((k,v)->{
            if(v instanceof JSONObject){
                //把json对象转为字段实体
                map.put(k,((JSONObject) v).toJavaObject(SysSjglSjzd.class));
            }
        });
        return map;
    }

    /**
     * 获取对象实体，获取的实体会设置回参数对象，便于实体修改在参数对象中生效。
     * @param key 键
     * @param t 对象类
     * @param <O> 泛型
     * @return 实体对象
     */
    public <O> O object(String key, Class<O> t){
        O entity;
        Object raw = get(key);
        if (t.isInstance(raw)) {
            //已经是目标类型则直接返回，例如 sendResult 直接 put 进来的 Result。
            //不能一律转成 MyJSONObject，否则 yobj(Result.class) 会抛 ClassCastException。
            entity = t.cast(raw);
        } else if (t == JSONObject.class || t == MyJSONObject.class) {
            //只有通用 JSON 容器才包装成 MyJSONObject，保证 $.a.b 路径读写能力可用；
            //Result 等 JSONObject 的子类必须保留自身类型，交给 fastjson2 转换。
            JSONObject json = super.getObject(key, JSONObject.class);
            entity = (O) (json == null ? new MyJSONObject()
                    : json instanceof MyJSONObject ? json : new MyJSONObject(json));
        }else {
            entity = super.getObject(key, t);
        }
        if(entity==null){
            try {
                entity = t.getConstructor().newInstance();
            }catch (Throwable t1){
                log.debug("{}无参构造失败",t,t1);
            }
        }
        //将配置对象设置回参数对象，外部可以对该对象进行修改，修改对参数对象生效。
        this.set(key,entity);
        return entity;
    }
}
