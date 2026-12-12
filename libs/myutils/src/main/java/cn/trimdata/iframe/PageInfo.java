package cn.trimdata.iframe;

import cn.trimdata.domain.BasicBean;
import com.alibaba.fastjson2.JSON;
import lombok.*;
import org.beetl.sql.core.page.PageRequest;
import org.beetl.sql.core.page.PageResult;

import java.io.Serializable;
import java.util.List;

/**
 * 分页信息
 */
@Setter
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PageInfo<T> extends BasicBean implements Serializable,PageRequest<T>,PageResult<T>{

	/**
	 *
	 */
	private static final long serialVersionUID = 1L;
	/**
	 * 查询统计总量
	 */
	private boolean totalRequired = true;
    /**
     * 是否查询列表数据，当只获取数据总量时设置为false。
     */
    private boolean listRequired = true;
	/**
	 * 页码
	 */
	private long pageNumber=1;
	/**
	 * 页大小
	 */
	private int pageSize=10;
	/**
	 * 数据总量
	 */
	private long totalRow = -1;
	/**
	 * 页数
	 */
	private long totalPage;
	/**
	 * 数据
	 */
	private List<T> list;
	/**
	 * 排序
	 */
	private String orderBy;

	public PageInfo(List<T> list, int pageSize, int totalRow, int pageNumber) {
		this.list = list;
		this.pageSize = pageSize;
		this.pageNumber = pageNumber;
		setTotalRow(totalRow);
	}

	/**
     * @return totalRequired
     */
    public boolean isTotalRequired() {
        return totalRequired;
    }
    /**
     * @param totalRequired the totalRequired to set
     */
    public void setTotalRequired(boolean totalRequired) {
        this.totalRequired = totalRequired;
    }
    /**
     * @return listRequired
     */
    public boolean isListRequired() {
        return listRequired;
    }
    /**
     * @param listRequired the listRequired to set
     */
    public void setListRequired(boolean listRequired) {
        this.listRequired = listRequired;
    }
	/**
	 * 页码下限钳制为 1。
	 * <p>
	 * 背景：beetl-sql 按 {@code offset = (pageNumber - 1) * pageSize} 计算分页起始行，
	 * 页码必须 ≥ 1。迁移 fastjson2 后，前端在首页点"上一页"会提交
	 * {@code pageNumber: ""}（空串），fastjson 1.x 反序列化时空串/null 会保留字段
	 * 默认值 1，而 fastjson2 会将其转成 0 覆盖默认值，导致 offset=(0-1)*10=-10，
	 * MySQL 报 {@code limit -10, 10} 语法错误。此处在 getter/setter 双向钳制，
	 * 保证任何来源（反序列化、直接赋值、ASM 写字段）传给 beetl-sql 的页码恒 ≥ 1。
	 * </p>
	 */
	private static long validPageNumber(long pageNumber) {
		return pageNumber < 1 ? 1 : pageNumber;
	}
	public long getPageNumber() {
		return validPageNumber(pageNumber);
	}
	public void setPageNumber(long pageNumber) {
		this.pageNumber = validPageNumber(pageNumber);
	}
	public int getPageSize() {
		return pageSize;
	}
	public void setPageSize(int pageSize) {
		this.pageSize = pageSize;
	}
	public List<T> getList() {
		return list;
	}

	/**
	 * 获取指定实体类的列表
	 * @param t 实体类类型
	 */
	public <R> List<R> getList(Class<R> t){
		return JSON.parseArray(list.toString(),t);
	}
	public void setList(List<T> list) {
		this.list = list;
	}
	public long getTotalRow() {
		return totalRow;
	}
	public void setTotalRow(long totalRow) {
		if(pageSize>0&&totalRow>0){
			setTotalPage(totalRow/pageSize+(totalRow%pageSize>0?1:0));
            if(getPageNumber()>getTotalPage()){
            	setPageNumber(getTotalPage());
            }
		}
		this.totalRow = totalRow;
	}
	public long getTotalPage() {
		return totalPage;
	}
	public void setTotalPage(long totalPage) {
		this.totalPage = totalPage;
	}

	@Override
	public String toString() {
		return JSON.toJSONString(this);
	}

    /**
    *
    * @see org.beetl.sql.core.page.PageRequest#getOrderBy()
    */
    @Override
    public String getOrderBy() {
		return orderBy;
    }

	public void setOrderBy(String orderBy) {
		this.orderBy = orderBy;
	}
	//////////////////////////////////////////////
    /**
    *
    * @see org.beetl.sql.core.page.PageRequest#of(java.util.List)
    */
    @Override
    public PageResult<T> of(List<T> result) {
        this.setList(result);
        return this;
    }
    /**
    *
    * @see org.beetl.sql.core.page.PageRequest#of(java.util.List, java.lang.Long)
    */
    @Override
    public PageResult<T> of(List<T> result, Long total) {
        this.setList(result);
        this.setTotalRow(total);
        return this;
    }

}
