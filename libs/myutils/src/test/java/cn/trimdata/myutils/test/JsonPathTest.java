/**
* Project Name:myutils
* Date:2021年8月27日
* Copyright (c) 2021, jingma All Rights Reserved.
*/

package cn.trimdata.myutils.test;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.JSONPath;
import org.junit.Test;

/**
 *  <br/>
 * date: 2021年8月27日 <br/>
 * @author jingma
 * @version
 */
public class JsonPathTest {
    @Test
    public void jsonPathTest() {
        String jsonStr = "{\"马进举\":{\"哈哈\":{\"zddm\":\"dxmc\",\"zdms\":\"搜索主字段\"},\"pyjp\":{\"zdms\":\"拼音简拼\",\"zddm\":\"dxjp\"},\"pyqp\":{\"zdms\":\"拼音全拼\",\"zddm\":\"dxqp\"},\"sszdlb\":{\"zdms\":\"搜索字段列表\",\"zddm\":\"dxms||dxdm\"},\"cjrdm\":{\"zdms\":\"创建人代码\",\"zddm\":\"cjrdm\"},\"cjrxm\":{\"zdms\":\"创建人名称\",\"zddm\":\"cjrxm\"},\"cjrdwdm\":{\"zdms\":\"创建人单位代码\",\"zddm\":\"cjrdwdm\"},\"cjrdwmc\":{\"zdms\":\"创建人单位名称\",\"zddm\":\"cjrdwmc\"}},\"lbymkz\":{\"my-xjanmc\":\"导入对象\",\"my-cxanmc\":\"Query\",\"my-lbkbj\":0,\"my-istree\":false,\"pagePath\":\"syskz/sjdxList\",\"dcwjmc\":\"数据对象导出文件名称自定义\",\"my-help\":\"42F03A5FE3B9425E98E46B52298485A2\"},\"bjymkz\":{\"pagePath\":\"syskz/sjdxEdit\",\"my-help\":\"42F03A5FE3B9425E98E46B52298485A2\"}}";
        JSONObject json = JSON.parseObject(jsonStr);
        System.out.println(JSONPath.eval(json, "$['马进举']['哈哈']"));
    }
}
