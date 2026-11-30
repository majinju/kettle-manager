/**
* Project Name:myservice
* Date:2018年12月16日
* Copyright (c) 2018, jingma All Rights Reserved.
*/

package cn.trimdata.kettle.ljq;

import cn.trimdata.dict.LjqType;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.web.LjqManager;
import org.beetl.sql.core.SqlId;

/**
 * 作业预警拦截器 <br/>
 * date: 2018年12月16日 <br/>
 * @author jingma
 * @version 0.1
 */
public class ZyyjLjq extends KettleLjq {
    public Result getSql(MyParams myParams) {
        if("rzxz".equals(myParams.sys().getCllx())){
            return success("获取sql成功",new String[]{getSjdx().getDxzt(), getDb().getSourceSql(
                    SqlId.of("kee","getYjrzwj"),myParams)});
        }
        myParams.sys().setLjqType(LjqType.dzmrlqj);
        return success("获取sql成功",LjqManager.getSql(myParams));
    }
}
