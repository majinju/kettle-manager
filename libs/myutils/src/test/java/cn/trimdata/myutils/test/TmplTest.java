package cn.trimdata.myutils.test;

import cn.trimdata.myutils.MathUtil;
import cn.trimdata.myutils.TmplUtil;
import cn.trimdata.sjzt.Db;
import org.junit.Test;

public class TmplTest {
    @Test
    public void tempTest(){
        System.out.println(7.57d*0.19d);
        System.out.println(MathUtil.multiply(7.57d,0.19d));
        System.out.println(MathUtil.round(7.57d*0.19d,4));
//        System.out.println(TmplUtil.buildStr("${su.length(p1)<=p2?true:false}", Db.buildMap("sdsd11",4)));
    }
}
