package cn.trimdata.sjzt;

import cn.trimdata.iframe.BasicObject;
import lombok.Getter;
import lombok.Setter;

import static cn.trimdata.myutils.FileUtil.getFilePath;

@Setter
@Getter
public abstract class BasicFile extends BasicObject implements IFile{
    /**
     * 相对载体的父路径
     */
    private String parent;
    /**
     * 工作目录
     */
    private String gzml;
    /**
     * 数据载体
     */
    protected BasicSjzt sjzt;
    /**
     * 文件大小
     */
    protected long size;

    public BasicFile(String parent, BasicSjzt sjzt) {
        setParent(parent);
        this.sjzt = sjzt;
    }

    public void setParent(String parent) {
        this.parent = getFilePath(parent);
    }

    public void setGzml(String gzml) {
        this.gzml = getFilePath(gzml);
    }
}
