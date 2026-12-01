-- 修正：sys_sjgl_dzd.mc 必须是 JSON（Conf.getVal 读的是 mc），不能写中文描述
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm IN ('WLWGL_WGGL.kzxx','WLWGL_CJCJ.kzxx');
SELECT dm,LEFT(mc,60) FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm LIKE 'WLWGL%';
