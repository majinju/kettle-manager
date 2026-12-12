package cn.trimdata.myutils.test;

import org.apache.fesod.sheet.FesodSheet;
import org.apache.fesod.sheet.read.listener.PageReadListener;
import org.junit.Test;

import java.util.LinkedHashMap;

public class ExcelTest {
    @Test
    public void readExcel(){
        FesodSheet.read(this.getClass().getClassLoader().getResourceAsStream("111.xls"),
                new PageReadListener<LinkedHashMap<Integer,String>>(dataList->{
                    for (LinkedHashMap<Integer,String> o:dataList){
                        System.out.println(o);
                    }
                })).sheet().doRead();

        FesodSheet.read(this.getClass().getClassLoader().getResourceAsStream("111.xlsx"),
                new PageReadListener<LinkedHashMap<Integer,String>>(dataList->{
                    for (LinkedHashMap<Integer,String> o:dataList){
                        System.out.println(o);
                    }
                })).sheet().doRead();

    }
}
