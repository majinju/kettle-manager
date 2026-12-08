-- 操作列排第一：覆盖系统参数里的 myLbcz.px
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,'$.fields.myLbcz.px',1), kzxx=JSON_SET(kzxx,'$.fields.myLbcz.px',1)
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
