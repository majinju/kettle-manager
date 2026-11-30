/**
* by jingma 2022-11-29
*/
package cn.trimdata.domain;

import cn.trimdata.sjzt.SjsjEntity;
import lombok.*;

import org.beetl.sql.annotation.entity.Column;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;

/**
 * 系统-数据管理-数据库文件
 */
@jakarta.persistence.Entity
@org.beetl.sql.annotation.entity.Table(name = "sys_sjgl_blob")
@Setter
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
@SjsjEntity
public class SysSjglBlob extends BasicBean{

	/**
	 * 内容;内容
	 */
	@Column("nr")
	private byte[] nr;
	/**
	 * 创建时间;
	 */
	@Column("cjsj")
	private String cjsj;
	/**
	 * 更新时间;
	 */
	@Column("gxsj")
	private String gxsj;
	/**
	 * 有效性@SYS_COMMON_LJPD;
	 */
	@Column("yxx")
	private String yxx;
	/**
	 * 主键;
	 */
	@Id
	@GeneratedValue(generator="idGenerator")
	@Column("id")
	private String id;
}
