/**
* Project Name:myutils
* Date:2017年5月29日
* Copyright (c) 2017, jingma All Rights Reserved.
*/

package cn.trimdata.myutils.test;

import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.BasicObject;
import cn.trimdata.myutils.JVMUtil;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.myutils.XmlUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONReader;
import com.github.stuxuhai.jpinyin.PinyinException;
import com.github.stuxuhai.jpinyin.PinyinFormat;
import com.github.stuxuhai.jpinyin.PinyinHelper;
import org.junit.Test;
import org.markdown4j.Markdown4jProcessor;

import java.io.IOException;
import java.util.Arrays;
import java.util.Date;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 其他测试 <br/>
 * date: 2017年5月29日 <br/>
 * @author jingma
 * @version
 */
public class OtherTest {
    @Test
    public void osNameTest(){
        System.out.println(System.getProperty("os.name"));
        System.out.println(System.getProperty("os.arch"));
        System.out.println(System.getProperty("os.version"));
    }
    @Test
    public void pinyinTest() throws PinyinException{
        String str="马进举在重庆";
        System.out.println(PinyinHelper.convertToPinyinString(str, "",PinyinFormat.WITHOUT_TONE));
        System.out.println(PinyinHelper.getShortPinyin(str));
    }
    @Test
    public void jvmTest(){
        System.out.println(JVMUtil.getProcessId());
        System.out.println(JVMUtil.getProcessList());
    }
    @Test
    public void zzcs(){
        String str = "12'423 534\"64565612423534645656124235346456561242353464565612423534645656\" '";
        System.out.println(str.replaceAll("(.{32}).*", "$1"));
        System.out.println(str.replaceAll("[ |'|\"]", ""));
        System.out.println(Arrays.toString(StringUtil.splitPreserveAllTokens("312312\n\n\n31232","\n")));
    }
    @Test
    public void basicObjectTest() {
        System.out.println(JSON.toJSON(new BasicObject()));
    }
    @Test
    public void markdownTest() throws IOException{
        System.out.println(JSON.parseObject(XmlUtil.xmlToJsonObject(new Markdown4jProcessor()
                .process("```json\n{dsd:222}\n```")).getString("code"), JSONReader.Feature.AllowUnQuotedFieldNames));
        System.out.println(new Markdown4jProcessor().process("xxxx"));
    }
    @Test
    public void strCom(){
        System.out.println("2022-07-01 02:01:01".compareTo("2022-07-01 01:01:01"));
        System.out.println("2022-06-01 02:01:01".compareTo("2022-07-01 01:01:01"));
        System.out.println("2022-7-01 02:01:01".compareTo("2022-11-01 01:01:01"));
        System.out.println(new Date());
    }
    @Test
    public void tfzh(){
        String str = "sss_ddd_ee1";
        String s = StringUtil.underlineTohump(str);
        System.out.println(s);
        System.out.println(StringUtil.humpToUnderline(s));
    }
    @Test
    public void ftpTest(){
        String ljc = "ftp://127.0.0.1:1";
        Pattern pat = Pattern.compile("^(ftp://){0,1}([^:]*)(:(\\d+)){0,1}$");
        Matcher m = pat.matcher(ljc);
        if(m.find()){
            System.out.println(m.group(2));
            System.out.println(m.group(4));
        }else{
            throw new MyException("ftp连接串解析出错");
        }
    }
}
