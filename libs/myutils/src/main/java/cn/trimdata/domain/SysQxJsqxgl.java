/**
* by jingma 2023-11-15
*/
package cn.trimdata.domain;

import cn.trimdata.sjzt.SjsjEntity;
import lombok.*;
import org.beetl.sql.annotation.entity.Table;

import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import java.math.BigDecimal;

/**
 * 系统-权限-角色权限关联
 */
@Table(name = "sys_qx_jsqxgl")
@Setter
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
@SjsjEntity
public class SysQxJsqxgl extends BasicBean{

	/**
	 * 角色@SYS_QX_JSXX;角色
	 */
	private String js;
	/**
	 * 权限@SYS_QX_QXXX;权限
	 */
	private String qx;
	/**
	 * 备注;备注
	 */
	private String bz;
	/**
	 * 扩展信息;JSON格式
	 */
	private String kzxx;
	/**
	 * 排序;排序
	 */
	private BigDecimal px;
	/**
	 * 有效性@SYS_COMMON_LJPD;有效性@SYS_COMMON_LJPD
	 */
	private Integer yxx;
	/**
	 * 更新时间;更新时间
	 */
	private String gxsj;
	/**
	 * 主键;主键
	 */
	@Id
	@GeneratedValue(generator="idGenerator")
	private String id;
	/**
	 * 创建时间;创建时间
	 */
	private String cjsj;
	/**
	 * 创建人姓名;创建人姓名
	 */
	private String cjrxm;
	/**
	 * 创建人代码@SYS_COMMON_USER;创建人代码@SYS_COMMON_USER
	 */
	private String cjrdm;
	/**
	 * 创建人单位名称;创建人单位名称
	 */
	private String cjrdwmc;
	/**
	 * 创建人单位代码@SYS_COMMON_ORG;创建人单位代码@SYS_COMMON_ORG
	 */
	private String cjrdwdm;
}
