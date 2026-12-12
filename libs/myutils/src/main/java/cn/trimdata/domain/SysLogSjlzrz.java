/**
* by jingma 2022-08-22
*/
package cn.trimdata.domain;

import cn.trimdata.dict.Yxzt;
import lombok.Getter;
import lombok.Setter;

import org.beetl.sql.annotation.entity.Column;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import java.math.BigDecimal;

/**
 * 系统-日志-数据流转日志
 */
@jakarta.persistence.Entity
@org.beetl.sql.annotation.entity.Table(name = "sys_log_sjlzrz")
@Getter
@Setter
public class SysLogSjlzrz extends BasicBean{

	/**
	 * 主键
	 */
	@Id
	@GeneratedValue(generator="idGenerator")
	@Column("ID")
	private String id;
	/**
	 * 创建时间
	 */
	@Column("CJSJ")
	private String cjsj;
	/**
	 * 更新时间
	 */
	@Column("GXSJ")
	private String gxsj;
	/**
	 * 有效性@SYS_COMMON_LJPD
	 */
	@Column("YXX")
	private String yxx;
	/**
	 * 数据对象
	 */
	@Column("SJDX")
	private String sjdx;
	/**
	 * 数据账单
	 */
	@Column("SJZD")
	private String sjzd;
	/**
	 * 作业
	 */
	@Column("ZY")
	private String zy;
	/**
	 * 作业名称
	 */
	@Column("ZYMC")
	private String zymc;
	/**
	 * 开始时间
	 */
	@Column("KSSJ")
	private String kssj;
	/**
	 * 结束时间
	 */
	@Column("JSSJ")
	private String jssj;
	/**
	 * 抽取标志
	 */
	@Column("ZLSJC")
	private String zlsjc;
	/**
	 * 结果
	 */
	@Column("JG")
	private Integer jg = Yxzt.UNKNOW.getCode();
	/**
	 * 读取量
	 */
	@Column("DQL")
	private BigDecimal dql = BigDecimal.ZERO;
	/**
	 * 新增量
	 */
	@Column("XZL")
	private BigDecimal xzl;
	/**
	 * 重复量
	 */
	@Column("CFL")
	private BigDecimal cfl;
	/**
	 * 无效量
	 */
	@Column("WXL")
	private BigDecimal wxl;
	/**
	 * 备注
	 */
	@Column("bz")
	private String bz;
}
