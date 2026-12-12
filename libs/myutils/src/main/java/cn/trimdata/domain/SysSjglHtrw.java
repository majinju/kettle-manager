/**
* by jingma 2022-07-26
*/
package cn.trimdata.domain;

import lombok.Getter;
import lombok.Setter;

import org.beetl.sql.annotation.entity.Column;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import java.math.BigDecimal;

/**
 * 系统-数据管理-后台任务
 */
@jakarta.persistence.Entity
@org.beetl.sql.annotation.entity.Table(name = "sys_sjgl_htrw")
@Setter
@Getter
public class SysSjglHtrw {

	/**
	 * 序列化
	 */
	private static final long serialVersionUID = 1L;

	/**
	 * 默认构造方法
	 */
	public SysSjglHtrw() {
	}

	/**
	 * 主键
	 */
	@Id
	@GeneratedValue(generator="idGenerator")
	@Column("ID")
	private String id;
	/**
	 * 源库主键
	 */
	@Column("YKZJ")
	private String ykzj;
	/**
	 * 更新时间
	 */
	@Column("GXSJ")
	private String gxsj;
	/**
	 * 任务名称
	 */
	@Column("RWMC")
	private String rwmc;
	/**
	 * 更新时限
	 */
	@Column("GXSX")
	private String gxsx;
	/**
	 * 创建人单位名称
	 */
	@Column("CJRDWMC")
	private String cjrdwmc;
	/**
	 * 增量时间戳
	 */
	@Column("ZLSJC")
	private String zlsjc;
	/**
	 * 创建时间
	 */
	@Column("CJSJ")
	private String cjsj;
	/**
	 * 执行状态@SYS_SJGL_ZXZT
	 */
	@Column("ZXZT")
	private Integer zxzt;
	/**
	 * 创建人单位代码@SYS_COMMON_ORG
	 */
	@Column("CJRDWDM")
	private String cjrdwdm;
	/**
	 * 创建人姓名
	 */
	@Column("CJRXM")
	private String cjrxm;
	/**
	 * 标志时限
	 */
	@Column("BZSX")
	private String bzsx;
	/**
	 * 定时
	 */
	@Column("DS")
	private String ds;
	/**
	 * 最后更新时间
	 */
	@Column("ZHGXSJ")
	private String zhgxsj;
	/**
	 * 创建人代码@SYS_COMMON_USER
	 */
	@Column("CJRDM")
	private String cjrdm;
	/**
	 * 监测频率
	 */
	@Column("JCPL")
	private String jcpl;
	/**
	 * 有效性@SYS_COMMON_LJPD
	 */
	@Column("YXX")
	private String yxx;
	/**
	 * 任务类别@SYS_SJGL_HTRWLB
	 */
	@Column("RWLB")
	private String rwlb;
	/**
	 * 排序
	 */
	@Column("PX")
	private BigDecimal px;
	/**
	 * 扩展信息;JSON格式
	 */
	@Column("KZXX")
	private String kzxx;
	/**
	 * 主键集合
	 */
	@Column("IDS")
	private String ids;
}
