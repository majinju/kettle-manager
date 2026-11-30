package cn.trimdata.sjzt;

import cn.trimdata.domain.SysSjglZnjh;
import cn.trimdata.iframe.InterfaceLog;

/**
 * 智能交换接口
 */
public interface InterfaceZnjh {
    void znjh(SysSjglZnjh znjhConfig, InterfaceLog log, IFile file);
}
