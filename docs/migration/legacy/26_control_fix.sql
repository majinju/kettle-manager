-- 修正1：$buttons 虚拟字段的 kzxx.kjkz.btns 必须是数组（系统参数文档），不是对象
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kzxx='{"kjkz":{"title":"","align":"center","span":24,"btns":[
 {"type":"button","content":"执行","status":"primary","name":"control","px":10,
  "buttonOptions":{"clfs":"htqq","htqqts":true,"sfjybd":false,"sfgbtc":true,
   "params":{"sys":{"authCode":"WLWGL_KZ","cllx":"control"},"sjdx":{"dxdm":"WLWGL_KZ"}}}},
 {"type":"button","content":"关闭","name":"gb","px":20,"buttonOptions":{"clfs":"gbtc","sfjybd":false}}
]}}'
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ') AND zddm='myKzan';

-- 修正2：列表操作列采用平台标准下拉按钮组机制（zdans=3，多余的进"更多操作"下拉）
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,'$.fields.myLbcz.kzxxObj.kjkz.zdans',3), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
