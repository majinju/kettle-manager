package cn.trimdata.json;

import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;

/**
 * 实体转 JSON 容器的宽松语义测试（对齐 fastjson 1.x 的 {@code getJSONObject}）。
 * <p>
 * 回归背景：fastjson2 的 {@code TypeUtils.cast(bean, JSONObject.class)} 直接抛
 * {@code can not cast to com.alibaba.fastjson2.JSONObject, from class X}；
 * 平台会把数据对象实体直接放进参数（如作业管理的 {@code myParams.obj()} 里是 VJob），
 * 切到官方 fastjson2 后「编辑」「定时设置」等页面报
 * {@code dxjcxx方法执行失败->can not cast to com.alibaba.fastjson2.JSONObject}。
 * </p>
 *
 * @author jingma
 */
class MyJSONObjectBeanCastTest {

    /**
     * 模拟平台里的数据对象实体（BasicBean 系）
     */
    public static class DemoBean {
        private String dm;
        private Integer idJob;
        private String mc;

        public String getDm() {
            return dm;
        }

        public void setDm(String dm) {
            this.dm = dm;
        }

        public Integer getIdJob() {
            return idJob;
        }

        public void setIdJob(Integer idJob) {
            this.idJob = idJob;
        }

        public String getMc() {
            return mc;
        }

        public void setMc(String mc) {
            this.mc = mc;
        }
    }

    private static DemoBean bean() {
        DemoBean bean = new DemoBean();
        bean.setDm("kettle");
        bean.setIdJob(12);
        bean.setMc("作业");
        return bean;
    }

    @Test
    @DisplayName("getJSONObject：实体、Map、JSON 字符串、null 都能处理")
    void getJSONObjectFromBean() {
        MyJSONObject params = new MyJSONObject();
        params.put("obj", bean());
        params.put("str", "{\"a\":1}");
        params.put("nil", null);

        JSONObject obj = params.getJSONObject("obj");
        assertNotNull(obj);
        assertEquals("kettle", obj.getString("dm"));
        assertEquals("作业", obj.getString("mc"));
        assertEquals(12, obj.getIntValue("idJob"));

        assertEquals(1, params.getJSONObject("str").getIntValue("a"));
        assertNull(params.getJSONObject("nil"));
    }

    @Test
    @DisplayName("getObject(key, JSONObject.class)：实体可转，MyParams 的 obj() 依赖该行为")
    void getObjectWithJSONObjectClass() {
        MyJSONObject params = new MyJSONObject();
        params.put("obj", bean());

        JSONObject obj = params.getObject("obj", JSONObject.class);
        assertNotNull(obj);
        assertEquals("kettle", obj.getString("dm"));
    }

    @Test
    @DisplayName("getJSONArray：实体列表转数组，元素为 JSONObject")
    void getJSONArrayFromBeanList() {
        MyJSONObject params = new MyJSONObject();
        List<DemoBean> list = Arrays.asList(bean(), bean());
        params.put("list", list);

        JSONArray array = params.getJSONArray("list");
        assertNotNull(array);
        assertEquals(2, array.size());
        assertInstanceOf(JSONObject.class, array.get(0));
        assertEquals("kettle", array.getJSONObject(0).getString("dm"));
    }

    @Test
    @DisplayName("JsonUtil 的 JSON 转换：不支持的类型返回 null 而不是抛异常")
    void JsonUtilTolerance() {
        assertEquals("kettle", JsonUtil.castToJSONObject(bean()).getString("dm"));
        assertNull(JsonUtil.castToJSONObject(123));
        assertNull(JsonUtil.castToJSONArray(123));
    }
}
