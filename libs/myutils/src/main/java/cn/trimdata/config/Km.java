package cn.trimdata.config;

import lombok.Getter;
import lombok.Setter;

/**
 * kettle-manager 配置
 */
@Setter
@Getter
public class Km {
    /**
     * kettle管理系统-应用初始化启动，默认false
     */
    private boolean appInitStart;
    /**
     * kettle管理系统-是否单独为每个作业写日志文件，默认true
     */
    private Boolean writeLogFile=true;
    /**
     * kettle管理系统-志文件最大大小，达到该大小进行切换，单位MB，默认20
     */
    private Integer logFileSize=20;
    /**
     * kettle管理系统-日志预警匹配的正则，默认(Exception|Error)
     */
    private String logWarningPattern;
}
