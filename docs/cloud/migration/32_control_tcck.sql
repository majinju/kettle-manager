-- 控制按钮改为 tcck 弹窗 + 自定义页面（MyForm 支持 buttonOptions.dz 渲染自定义组件）
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.control',JSON_OBJECT(
    'px',1,'type','text','status','primary','content','控制',
    'buttonOptions',JSON_OBJECT(
      'clfs','tcck','sfxyxzjl',0,
      'dz','/wlwgl/control',
      'tckz',JSON_OBJECT('title','控制【网关管理】','width','80%','height','70%')
    )
  )
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
