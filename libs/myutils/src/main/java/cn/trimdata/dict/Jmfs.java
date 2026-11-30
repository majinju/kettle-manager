package cn.trimdata.dict;

import lombok.Getter;

/**
 * 加密方式
 */
public enum Jmfs {
    sm2,
    /**
     * sm2生成密钥
     */
    sm2Dcmy,
    sm3,
    sm4ecb,
    sm4cbc,
    fmsm1,
    fmsm4,
    md5,
    des
}
