package cn.trimdata.excel;


import cn.trimdata.constants.UtilConst;
import cn.trimdata.domain.SysSjglFile;
import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.Conf;
import cn.trimdata.myutils.FileUtil;
import cn.trimdata.myutils.HttpUtil;
import cn.trimdata.myutils.PicUtils;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjzt.Db;
import com.alibaba.druid.util.Utils;
import org.apache.fesod.sheet.converters.Converter;
import org.apache.fesod.sheet.enums.CellDataTypeEnum;
import org.apache.fesod.sheet.metadata.GlobalConfiguration;
import org.apache.fesod.sheet.metadata.data.ImageData;
import org.apache.fesod.sheet.metadata.data.WriteCellData;
import org.apache.fesod.sheet.metadata.property.ExcelContentProperty;
import org.apache.fesod.common.util.ListUtils;
import com.alibaba.fastjson2.JSONObject;
import lombok.extern.slf4j.Slf4j;
import org.apache.http.client.methods.HttpGet;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;

/**
 * @Description 图片处理
 **/
@Slf4j
public class ImageConverter implements Converter<ImageConverterKey> {

    @Override
    public Class<?> supportJavaTypeKey() {
        return String.class;
    }

    @Override
    public WriteCellData<?> convertToExcelData(ImageConverterKey value, ExcelContentProperty contentProperty,
                                               GlobalConfiguration globalConfiguration) throws IOException {
        List<ImageData> data = ListUtils.newArrayList();
        if(value.getIn()!=null){
            //输入流
            try {
                ImageData imageData = new ImageData();
                imageData.setImage(PicUtils.compressPicForScale(
                        Utils.readByteArray(value.getIn()),200));
                imageData.setTop(1);
                imageData.setRight(1);
                imageData.setBottom(1);
                imageData.setLeft(1);
                data.add(imageData);
            }finally {
                FileUtil.closeStream(value.getIn());
            }
        }else if(StringUtil.isNotBlank(value.getLj())){
            HttpUtil hu = HttpUtil.builder().addRp(HttpUtil.REQUEST_METHOD,
                    HttpGet.METHOD_NAME).build();
            int i=0;
            String[] urls = value.getLj().split(",");
            for (String url : urls) {
                InputStream inputStream = null;
                try {
                    if(url.startsWith("http")){
                        inputStream = hu.getInputStream(url);
                    }else if(url.length()==32&&!url.contains(".")){
                        //非完整连接，长度为32，则认为是文件id
                        SysSjglFile sysSjglFile = Db.use().lambdaQuery(SysSjglFile.class).andEq(SysSjglFile::getId, url).singleSimple();
                        if(sysSjglFile==null){
                            throw new MyException("文件没有找到："+url);
                        }
                        inputStream = sysSjglFile.getInputStream();
                    }else {
                        inputStream = hu.getInputStream(Conf.getUtilConfig().getService().getTydlzd() +url);
                    }
                    byte[] bytes = PicUtils.compressPicForScale(
                            Utils.readByteArray(inputStream),200);
                    ImageData imageData = new ImageData();
                    imageData.setImage(bytes);
                    //多张图片依次错位一点
                    imageData.setTop(10*i+1);
                    imageData.setBottom(10*(urls.length-i-1)+1);
                    imageData.setRight(10*(urls.length-i-1)+1);
                    imageData.setLeft(10*i+1);
                    data.add(imageData);
                    i++;
                } catch (Exception e) {
                    //图片异常展示的图片
                    log.error("图片获取异常：{}",url,e);
                } finally {
                    FileUtil.closeStream(inputStream);
                }
            }
        }else {
            return new WriteCellData<>("暂无图片");
        }
        WriteCellData cellData = new WriteCellData();
        cellData.setType(CellDataTypeEnum.EMPTY);
        cellData.setImageDataList(data);
        return cellData;
    }
}
