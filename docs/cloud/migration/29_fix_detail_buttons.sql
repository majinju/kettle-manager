-- 修复详情/编辑弹窗为空：查看/编辑处理同一对象，不能配 buttonOptions.dxjcxx
-- 配了会重新加载一个新 dxjcxx（obj为空、不带行数据）导致表单空；不配则框架用当前 dxjcxx + ids 查详情
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.dxjcxx.buttonOptions',JSON_OBJECT('clfs','tcck'),
  '$.fields.myLbcz.kzxxObj.kjkz.btns.update.buttonOptions',JSON_OBJECT('clfs','tcck','bjqx',1)
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
