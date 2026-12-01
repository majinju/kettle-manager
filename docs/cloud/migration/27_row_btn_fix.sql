-- 行内按钮作用于当前行，不需要勾选记录（sfxyxzjl=true 是批量操作区的配置）
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.control.buttonOptions.sfxyxzjl',0,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.synGateway.buttonOptions.sfxyxzjl',0,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.collect.buttonOptions.sfxyxzjl',0
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,'$.fields.myLbcz.kzxxObj.kjkz.btns.collect.buttonOptions.sfxyxzjl',0), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';
