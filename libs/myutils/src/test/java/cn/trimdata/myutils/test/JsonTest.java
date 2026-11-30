/**
* Project Name:myutils
* Date:2019年5月13日
* Copyright (c) 2019, jingma All Rights Reserved.
*/

package cn.trimdata.myutils.test;

import cn.trimdata.domain.SysSjglSjdx;
import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.DateUtil;
import cn.trimdata.json.JsonUtil;
import cn.trimdata.myutils.XmlUtil;
import com.alibaba.druid.util.Utils;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.junit.Test;

import java.io.IOException;

/**
 * json测试 <br/>
 * date: 2019年5月13日 <br/>
 * @author jingma
 * @version
 */
public class JsonTest {
    @Test
    public void xmlToJson() throws IOException {
        String xml = Utils.readFromResource("logback.xml");
        System.out.println(xml);
        System.out.println(XmlUtil.xmlToJson(xml));
    }
    @Test
    public void resultTest(){
        JSONObject o =new JSONObject();
        o.put("status",true);
        System.out.println(Result.parse(o));
        System.out.println(Result.parse(o.toJSONString()));
    }
    @Test
    public void jsonPaserTest() throws IOException {
        //待注释的json文件
        String jsonStr = Utils.readFromResource("test.json");
        System.out.println(JSON.parseObject(jsonStr));
    }

    /**
     * 验证JSONArray中的实体类转为JSONObject
     */
    @Test
    public void listCToJO(){
        JSONArray list = new JSONArray();
        SysSjglSjdx obj = new SysSjglSjdx();
        obj.setId(DateUtil.getGabDate());
        list.add(obj);
        obj = new SysSjglSjdx();
        obj.setId(DateUtil.getGabDate());
        list.add(obj);
        JSONObject[] list1 = list.stream().map(JSONObject::from).toArray(JSONObject[]::new);
        System.out.println(JSON.toJSON(list1));
        System.out.println(JsonUtil.clone(obj));
    }
}
