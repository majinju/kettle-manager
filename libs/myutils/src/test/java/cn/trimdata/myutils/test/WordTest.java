package cn.trimdata.myutils.test;

import cn.trimdata.myutils.FileUtil;
import com.deepoove.poi.XWPFTemplate;
import org.junit.Test;

import java.io.FileOutputStream;
import java.io.IOException;
import java.util.HashMap;

/**
 * 生成word测试
 */
public class WordTest {
    /**
     * 第一个样例
     */
    @Test
    public void demo1Test() throws IOException {
        String tmpl = this.getClass().getClassLoader().getResource("Word-tmpl.docx").getFile();
        XWPFTemplate template = XWPFTemplate.compile(tmpl).render(
                new HashMap<String, Object>(){{
                    put("name", "Hi, poi-tl Word模板引擎");
                }});
        FileOutputStream out = new FileOutputStream("/tmp/output.docx");
        template.writeAndClose(out);
        FileUtil.closeStream(out);
    }
}
