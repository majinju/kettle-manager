-- 数据采集：参考系统无"采集"按钮，移除；详情弹窗为空是 buttonOptions.dxjcxx 重载空对象导致，移除该配置
SET @cjcj = (SELECT mc FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx');
SET @cjcj = JSON_REMOVE(@cjcj, '$.fields.myLbcz.kzxxObj.kjkz.btns.collect');
SET @cjcj = JSON_REMOVE(@cjcj, '$.fields.myLbcz.kzxxObj.kjkz.btns.dxjcxx.buttonOptions.dxjcxx');
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=@cjcj, kzxx=@cjcj
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';
