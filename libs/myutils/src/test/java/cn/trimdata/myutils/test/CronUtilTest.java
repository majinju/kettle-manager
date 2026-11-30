/**
* Project Name:myutils
* Date:2019年10月13日
* Copyright (c) 2019, jingma All Rights Reserved.
*/

package cn.trimdata.myutils.test;

import cn.trimdata.myutils.CronUtil;
import org.junit.Test;

import java.text.ParseException;

/**
 *  <br/>
 * date: 2019年10月13日 <br/>
 * @author jingma
 * @version
 */
public class CronUtilTest {
    @Test
    public void getNextTriggerTimeTest() throws ParseException{
        System.out.println(CronUtil.getNextTriggerTime("0 0/5 * * * ?")-System.currentTimeMillis());
    }
}
