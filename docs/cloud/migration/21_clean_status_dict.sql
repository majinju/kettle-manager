-- 清理状态字典多余项：参考系统下拉只有"是/否"，之前的"停用/离线/故障"是臆测加的，删掉
DELETE FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm IN ('2','3','4');
