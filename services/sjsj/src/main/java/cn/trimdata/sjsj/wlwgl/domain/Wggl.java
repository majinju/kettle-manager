package cn.trimdata.sjsj.wlwgl.domain;

import com.alibaba.fastjson2.annotation.JSONField;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * 网关管理实体：一张 WLWGL_WGGL 表对应一个 bean，入参和 MQTT payload 共用。
 *
 * <p>标准 JavaBean：无参构造 + getXxx/setXxx，fastjson2 直接支持 yobj 反序列化；
 * 另用 {@code @Builder} 组装报文，省掉逐项 new + setter。
 * 默认不输出 null 字段，所以同一实体既能承接 yobj，也能作为报文序列化；
 * 关联字段和波特率原字段只用于查字典/生成报文，标 {@code serialize=false} 不出现在报文里。
 */
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Wggl {

    private String wgbh;
    private String sbydz;
    private String jxfs;
    private String kzfs;
    private Object btlCan1;
    private Object btl4851;
    private String dtpzcs;
    private String zl;
    private String zlzjh;
    private String zlhlh;
    private String zlsbh;
    private String bjlx;
    private String zlbjdz;
    private String zlkzfs;
    private String ajzl;
    @JSONField(serialize = false)
    private Object jiexiId;
    @JSONField(serialize = false)
    private Object kongzhiId;
    @JSONField(serialize = false)
    private Object canBtl;
    @JSONField(serialize = false)
    private Object btl_485_1;

    /** 同步网关报文：jxfs/kzfs 由关联字典 czdm 解析后覆盖原始 kzfs。 */
    public Wggl synPayload(String jxfs, String kzfs) {
        return builder()
                .wgbh(wgbh).sbydz(sbydz)
                .jxfs(jxfs).kzfs(kzfs)
                .btlCan1(canBtl).btl4851(btl_485_1)
                .dtpzcs(dtpzcs)
                .build();
    }

    /** 控制报文：协议模式 zlkzfs=1、zl=指令；按键模式 zlkzfs=2、ajzl=按键编码。 */
    public Wggl controlPayload() {
        boolean keyMode = "2".equals(kzfs);
        return builder()
                .wgbh(wgbh).sbydz(sbydz)
                .zl(keyMode ? "" : zl)
                .zlzjh(zlzjh).zlhlh(zlhlh).zlsbh(zlsbh)
                .bjlx(bjlx).zlbjdz(zlbjdz)
                .zlkzfs(keyMode ? "2" : "1")
                .ajzl(keyMode ? ajzl : "")
                .build();
    }
}
