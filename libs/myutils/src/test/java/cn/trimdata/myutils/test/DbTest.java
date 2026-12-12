package cn.trimdata.myutils.test;

import cn.trimdata.myutils.TmplUtil;
import cn.trimdata.sjzt.Db;

public class DbTest {
    public static void main(String[] args) {
        System.out.println(TmplUtil.buildStr("${su.join(p1,p2)}", Db.buildMap(
                new String[]{"xx","xxx","aaa"},"','")));
        System.out.println(TmplUtil.buildStr("${su.join(p1,p2)}", Db.buildMap(
                new String[]{"xx","xxx","aaa"},"")));
    }
}
