/**
* Project Name:myutils
* Date:2018年12月4日
* Copyright (c) 2018, jingma All Rights Reserved.
*/

package cn.trimdata.exception;

import cn.trimdata.dict.XtZtm;

/**
 * 找不到用户异常，正常情况下这种异常不需要人工干预 <br/>
 * @author jingma
 * @version 0.2
 */
public class NotFindUserException extends BusinessException{

    /**
    *
    */
    private static final long serialVersionUID = 1463806345429361813L;
    /**
     * Creates a new instance of ExcelReadException.
     */
    public NotFindUserException() {
    }

    /**
    * Creates a new instance of ExcelReadException.
    * @param message 异常消息
    */
    public NotFindUserException(String message) {
        this(message, XtZtm.NOT_FIND_USER.getCode());
    }
    /**
    * Creates a new instance of QxException.
    * @param message 异常消息
    * @param code 异常代码
    */
    public NotFindUserException(String message, int code) {
        super(message);
        setCode(code);
    }

    /**
    * Creates a new instance of ExcelReadException.
    * @param message 异常消息
    * @param cause 原异常
    */
    public NotFindUserException(String message, Throwable cause) {
        super(message, cause);
    }
    public NotFindUserException(String message, Throwable cause, String nbxx) {
        super(message, cause, nbxx);
    }
}
