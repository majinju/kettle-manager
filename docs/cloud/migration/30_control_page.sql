-- 控制按钮改为打开一比一自定义控制页面（newTab），默认直显控制/同步网关
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.control',JSON_OBJECT(
    'px',1,'type','text','status','primary','content','控制',
    'buttonOptions',JSON_OBJECT('clfs','newTab','sfxyxzjl',0,
      'url','#/wlwgl/control','jcxxkz',JSON_OBJECT('id','dxjcxx.sys.ids'))
  ),
  '$.fields.myLbcz.kzxxObj.kjkz.btns.synGateway',JSON_OBJECT(
    'px',2,'type','text','status','primary','content','同步网关',
    'buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',0,'htqqts',true)
  ),
  '$.fields.myLbcz.kzxxObj.kjkz.btns.dxjcxx.px',10,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.update.px',20,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.delete.px',30,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.fzjl.px',40
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';

-- 自定义控制页面菜单（路由 dzlx=01 + dz）
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,dz,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_CONTROL','网关控制页',id,'01','01','01','/wlwgl/control','130','sjsj','1',
DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL'
AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_CONTROL');
