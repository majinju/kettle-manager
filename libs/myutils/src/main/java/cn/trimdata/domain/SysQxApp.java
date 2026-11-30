/**
* by jingma 2024-06-06
*/
package cn.trimdata.domain;

import cn.trimdata.sjzt.SjsjEntity;
import lombok.*;
import org.beetl.sql.annotation.entity.AssignID;
import org.beetl.sql.annotation.entity.Table;

/**
 * 系统-权限-应用
 */
@Table(name = "sys_qx_app")
@Setter
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
@SjsjEntity
public class SysQxApp extends BasicBean{

	/**
	 * 版本;版本
	 */
	private String bb;
	/**
	 * 创建人代码@SYS_COMMON_USER;创建人代码@SYS_COMMON_USER
	 */
	private String cjrdm;
	/**
	 * 创建人单位代码@SYS_COMMON_ORG;创建人单位代码@SYS_COMMON_ORG
	 */
	private String cjrdwdm;
	/**
	 * 创建人单位名称;创建人单位名称
	 */
	private String cjrdwmc;
	/**
	 * 创建人姓名;创建人姓名
	 */
	private String cjrxm;
	/**
	 * 创建时间;创建时间
	 */
	private String cjsj;
	/**
	 * 代码;代表唯一数据对象，多处使用，唯一
	 */
	private String dm;
	/**
	 * 地址;地址
	 */
	private String dz;
	/**
	 * 访问端口;访问端口
	 */
	private String fwdk;
	/**
	 * 服务器@SYS_QX_FWQ;服务器@SYS_QX_FWQ
	 */
	private String fwq;
	/**
	 * 更新时间;更新时间
	 */
	private String gxsj;
	/**
	 * 主键;主键
	 */
	@AssignID("idGenerator")
	private String id;
	/**
	 * 简拼;简拼
	 */
	private String jp;
	/**
	 * 扩展信息;JSON格式
	 */
	private String kzxx;
	/**
	 * 类别@SYS_QX_APPLB;类别@SYS_QX_APPLB
	 */
	private String lb;
	/**
	 * 名称;名称
	 */
	private String mc;
	/**
	 * 密码;密码
	 */
	private String mm;
	/**
	 * 描述;描述
	 */
	private String ms;
	/**
	 * 排序;排序
	 */
	private Long px;
	/**
	 * 全拼;全拼
	 */
	private String qp;
	/**
	 * 数据源@SYS_COMMON_SJZT;第一个数据为默认数据源，当为kettle调度时必须依次为：km库，资源库，日志库
	 */
	private String sjy;
	/**
	 * 停止端口;停止端口
	 */
	private String tzdk;
	/**
	 * 有效性@SYS_COMMON_LJPD;有效性@SYS_COMMON_LJPD
	 */
	private String yxx;
	/**
	 * 自动登陆模式@SYS_QX_ZDDLMS;自动登陆模式
	 */
	private String zddlms;
	/**
	 * 状态@SYS_COMMON_ZT;状态@SYS_COMMON_ZT
	 */
	private String zt;
}
