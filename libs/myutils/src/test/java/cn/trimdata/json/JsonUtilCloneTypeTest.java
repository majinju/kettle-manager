package cn.trimdata.json;

import cn.trimdata.domain.SysQxYhxx;
import cn.trimdata.iframe.MyParams;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONReader;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNotSame;
import static org.junit.jupiter.api.Assertions.assertNull;

/**
 * {@link JsonUtil#clone(Object)} 深克隆保留嵌套对象类型的回归测试。
 * <p>
 * 回归背景：fastjson 1.x → 2.x 迁移时，{@code objToStr} 去掉了
 * {@code SerializerFeature.WriteClassName}（JSON 输出契约要求不写 @type），
 * 而 {@code clone} 复用了 objToStr，导致嵌套 POJO 被降级为 JSONObject。
 * 典型故障：BeetlSQL 模板 {@code um.hasAuth(user,"KFZFW_GLY")} 中 user 由
 * SysQxYhxx 变成 JSONObject，找不到方法重载，Kettle 作业管理列表 500。
 * </p>
 *
 * @author jingma
 */
class JsonUtilCloneTypeTest {

    /** 模拟 MyParams 中的 SysQxYhxx：无外部配置依赖的普通 POJO。 */
    public static class NestedUser {
        private String yhdm;
        private String yhxm;
        public NestedUser() {}
        public NestedUser(String yhdm, String yhxm) {
            this.yhdm = yhdm;
            this.yhxm = yhxm;
        }
        public String getYhdm() { return yhdm; }
        public void setYhdm(String yhdm) { this.yhdm = yhdm; }
        public String getYhxm() { return yhxm; }
        public void setYhxm(String yhxm) { this.yhxm = yhxm; }
    }

    @Test
    @DisplayName("克隆保留嵌套 POJO 运行时类型（Kettle um.hasAuth 回归）")
    void cloneKeepsNestedUserType() {
        MyParams params = new MyParams();
        params.put("user", new NestedUser("sys", "系统管理员"));

        MyParams copy = JsonUtil.clone(params);

        assertNotSame(params, copy, "必须是新对象");
        Object copiedUser = copy.get("user");
        assertInstanceOf(NestedUser.class, copiedUser,
                "嵌套 user 必须保留原类型，否则模板 um.hasAuth(user,...) 匹配不到重载");
        assertEquals("sys", ((NestedUser) copiedUser).getYhdm());
        assertEquals("系统管理员", ((NestedUser) copiedUser).getYhxm());
    }

    @Test
    @DisplayName("真实 SysQxYhxx 类型：Object.class + autoType 还原（um.hasAuth 精确场景）")
    void autoTypeRestoresRealSysQxYhxx() {
        // clone 内部正是用 Object.class + SupportAutoType 反序列化带 @type 的 JSON。
        // 直接构造带 @type 的字符串，绕开 SysQxYhxx getter 对 Conf 的运行时依赖。
        String typed = "{\"@type\":\"cn.trimdata.iframe.MyParams\",\"user\":{"
                + "\"@type\":\"cn.trimdata.domain.SysQxYhxx\",\"yhdm\":\"sys\",\"yhxm\":\"管理员\"}}";
        MyParams copy = (MyParams) JSON.parseObject(typed, Object.class,
                JSONReader.Feature.SupportAutoType);
        Object user = copy.get("user");
        assertInstanceOf(SysQxYhxx.class, user,
                "SysQxYhxx 必须还原为原类型，否则 um.hasAuth(user,...) 匹配不到重载");
        assertEquals("sys", ((SysQxYhxx) user).getYhdm());
    }

    @Test
    @DisplayName("修改克隆体不影响原对象的嵌套 POJO")
    void cloneIsDeepForNestedPojo() {
        MyParams params = new MyParams();
        NestedUser user = new NestedUser("sys", "系统管理员");
        params.put("user", user);

        MyParams copy = JsonUtil.clone(params);
        ((NestedUser) copy.get("user")).setYhdm("changed");

        assertEquals("sys", user.getYhdm(), "修改副本不得影响原对象");
    }

    @Test
    @DisplayName("普通 JSONObject 克隆行为不变，且不改变 objToStr 无 @type 契约")
    void plainJsonCloneUnchanged() {
        MyParams params = MyParams.parseObject("{\"sys\":{\"token\":\"t1\"}}");
        String text = JsonUtil.objToStr(params);
        assertEquals(false, text.contains("@type"), "objToStr 不得写入类型信息");

        MyParams copy = JsonUtil.clone(params);
        assertInstanceOf(MyParams.class, copy);
        assertEquals("t1", copy.getString("$.sys.token"));
    }

    @Test
    @DisplayName("null 输入返回 null")
    void cloneNull() {
        assertNull(JsonUtil.clone(null));
    }
}
