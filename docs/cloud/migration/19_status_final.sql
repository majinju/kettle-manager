-- 状态查询必须是下拉($select)，选项"是/否"；$checkbox 在查询区渲染成全选复选框，错误
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select', zdzdlb='WLWGL_ZT'
WHERE zddm='zt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
