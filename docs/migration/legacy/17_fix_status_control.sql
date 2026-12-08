-- 状态控件修正：查询下拉显示"是/否"，列表用 checkbox 勾选
-- 之前错误：kjlx=$switch + 字典 mc=✓/空 导致下拉出现"否/是/✓/为空/非空"乱七八糟
DELETE FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm IN ('true','false');
UPDATE sjsj2_dev.sys_sjgl_tyzd SET mc='是' WHERE zdlb='WLWGL_ZT' AND dm='true';
UPDATE sjsj2_dev.sys_sjgl_tyzd SET mc='否' WHERE zdlb='WLWGL_ZT' AND dm='false';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$checkbox', zdzdlb='WLWGL_ZT',
  kzxx=JSON_SET(COALESCE(kzxx,'{}'),'$.kjkz',JSON_OBJECT('openValue','true','closeValue','false'))
WHERE zddm='zt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
