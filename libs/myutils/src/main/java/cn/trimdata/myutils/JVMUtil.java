/**
* Project Name:myutils
* Date:2017年7月8日
* Copyright (c) 2017, jingma All Rights Reserved.
*/

package cn.trimdata.myutils;

import com.alibaba.fastjson2.JSONObject;
import com.sun.tools.attach.VirtualMachine;
import com.sun.tools.attach.VirtualMachineDescriptor;

import java.lang.management.ManagementFactory;

/**
 * JVM工具类 <br/>
 * date: 2017年7月8日 <br/>
 * @author jingma
 * @version
 */
public class JVMUtil {

    /**
    * 获取java进程列表 <br/>
    * @author jingma
    * @return
    */
    public static JSONObject getProcessList(){
        JSONObject result = new JSONObject();
        try {
            // 遍历本地所有活动的虚拟机，输出PID和进程名
            for(VirtualMachineDescriptor vmd : VirtualMachine.list()) {
                result.put(vmd.id(), vmd.displayName());
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return result;
    }

    /**
    * 获取进程id <br/>
    * @author jingma
    * @return
    */
    public static String getProcessId(){
        String name = ManagementFactory.getRuntimeMXBean().getName();
        return name.split("@")[0];
    }

    /**
    * 获取系统名称 <br/>
    * @author jingma
    * @return
    */
    public static String getOsName(){
        return System.getProperty("os.name");
    }

    /**
     * @return 是否Windows
     */
    public static boolean isWindow(){
        return getOsName().contains("Windows");
    }

    /**
     * @return 系统编码
     */
    public static String getSysEncoding(){
        return isWindow()?"GBK":"UTF-8";
    }

    /**
    * 获取JAVA_HOME <br/>
    * @author jingma
    * @return
    */
    public static String getJavaHome(){
        return System.getProperty("java.home");
    }

    /**
    * 获取java版本 <br/>
    * @author jingma
    * @return
    */
    public static String getJavaVersion(){
        return System.getProperty("java.version");
    }
}
