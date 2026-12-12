package cn.trimdata.myutils.test;

import cn.trimdata.constants.Charset;
import cn.trimdata.domain.SysSjglSjzt;
import cn.trimdata.iframe.Conf;
import cn.trimdata.sjzt.ftp.Ftp;
import cn.trimdata.json.MyJSONObject;
import org.apache.commons.net.ftp.FTPClientConfig;
import org.junit.Before;
import org.junit.Test;

import java.util.Collections;

public class FtpTest {
    Ftp ftp;
    // @Before
    public void before() throws Exception {
        Conf.defaultInit();
        SysSjglSjzt sjzt = new SysSjglSjzt("192.168.1.22",21,
                "ftpuser","ma123456");
        MyJSONObject kzxxObj = new MyJSONObject();
        sjzt.setKzxxObj(kzxxObj);
        kzxxObj.set("$.ftppz.FTPClient.setControlEncoding", Collections.singletonList(Charset.UTF_8.getCode()));
        kzxxObj.set("$.ftppz.FTPClient.enterLocalActiveMode", Collections.emptyList());
        kzxxObj.set("$.ftppz.FTPClientConfig.serverSystemKey",FTPClientConfig.SYST_UNIX);
        ftp = Ftp.use("test",sjzt);
//        ftp = new Ftp("test","192.168.1.21",21,"temp","temp");
//        ftp = new Ftp("test","192.168.1.22",21,"ftpuser","ma123456");
        ftp.printList("/temp");
    }
    // @Test
    public void down() {
        ftp.uploadPath("/test","/temp");
    }
}
