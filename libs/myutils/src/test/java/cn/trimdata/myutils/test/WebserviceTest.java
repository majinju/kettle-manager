/**
* Project Name:myutils
* Date:2019年6月18日
* Copyright (c) 2019, jingma All Rights Reserved.
*/

package cn.trimdata.myutils.test;

import cn.trimdata.myutils.WebserviceUtil;
import org.apache.axis.wsdl.symbolTable.Parameter;
import org.apache.axis.wsdl.symbolTable.Parameters;
import org.junit.Ignore;
import org.junit.Test;

import java.security.MessageDigest;
import java.text.SimpleDateFormat;
import java.util.*;

/**
 * webservice测试 <br/>
 * date: 2019年6月18日 <br/>
 * @author jingma
 * @version
 */
@Ignore
public class WebserviceTest {
    @SuppressWarnings({ "rawtypes", "unchecked" })
    @Test
    public void wsTest(){
        String wsdlUrl = "http://127.0.0.1:88/myservice/services/HelloServiceImpl?wsdl";
        int times = 1;
        try {
            //初始化工具
            WebserviceUtil invoker = new WebserviceUtil(wsdlUrl);
            System.out.println(getPassword());
            //获取service
            Vector v = invoker.enumServiceNames();
            Object[] ss = v.toArray();
            Arrays.sort(ss);
            int len = ss.length;
            for (int i = 0; i < len; i++) {
                System.out.println(ss[i]);
            }
            String serviceName = (String) ss[0];

            //获取port
            v = invoker.enumPortNames(serviceName);
            String portName = (String) v.elementAt(0);

            //获取操作方法
            v = invoker.enumOperationNames(serviceName,portName);
            ss = v.toArray();
            Arrays.sort(ss);
            len = ss.length;
            for (int i = 0; i < len; i++) {
                System.out.println(ss[i]);
            }
            String operationName = (String) ss[0];

            //获取参数列表
            Parameters parameters = invoker.enumParameters(serviceName, portName,
                    operationName);
            if (parameters == null) {
                return;
            }
            v = parameters.list;
            int size = v.size();
            for(int i=0;i<size;i++){
                Parameter para = (Parameter) v.elementAt(i);
                System.out.println(para.getQName().getLocalPart()+"->"+para.getType().getQName().getLocalPart());
            }

            //生成参数
            Vector parameterValues = new Vector();
            v = parameters.list;
            int paraNumbers = v.size();
            for (int i = 0; i < paraNumbers; i++) {
                String value = "das";
                parameterValues.addElement(value);
            }
            try {
                Map outputs = null;
                long begin = Calendar.getInstance().getTime().getTime();
                for (int i = 0; i < times; i++) {
                    outputs = invoker.invoke(serviceName, portName,
                            operationName, parameterValues,0);
                }
                long end = Calendar.getInstance().getTime().getTime();
                long span = end - begin;
                System.out.println("RESULT:"+outputs+",耗时："+span);
            } catch (Exception ex) {
                ex.printStackTrace();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

    }
    public static String getPassword() {
        SimpleDateFormat df = new SimpleDateFormat("yyyyMMdd");
        String nowDate = df.format(new Date());
        return getSha("SHA1STRING" + nowDate);
    }

    public static String getSha(String str) {
        if(str == null || str.length() == 0) {
            return null;
        }
        char hexDigits[] = {'0','1','2','3','4','5','6','7','8','9','a','b','c','d','e','f'};
        try{
            MessageDigest mdTemp = MessageDigest.getInstance("SHA1");
            mdTemp.update(str.getBytes("UTF-8"));
            byte[] md = mdTemp.digest();
            int j = md.length;
            char buf[] = new char[j*2];
            int k = 0;
            for(int i=0; i<j; i++) {
                byte byte0 = md[i];
                buf[k++] = hexDigits[byte0 >>> 4 & 0xf];
                buf[k++] = hexDigits[byte0 & 0xf];
            }
            return new String(buf);
        } catch(Exception e) {
            return null;
        }
    }
}
