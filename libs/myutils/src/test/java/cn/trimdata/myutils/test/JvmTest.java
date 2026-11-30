package cn.trimdata.myutils.test;

import cn.trimdata.myutils.JVMUtil;
import org.junit.Test;

public class JvmTest {
    @Test
    public void getOsName(){
        System.out.println(JVMUtil.getOsName());
    }
}
