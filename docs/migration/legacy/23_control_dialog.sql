-- 控制弹窗：参考系统点击"控制"打开详情抽屉，填写指令字段后点"执行"发 MQTT
INSERT INTO sjsj2_dev.sys_sjgl_sjdx (id,dxdm,dxmc,dxlb,dxlx,dxzt,jtdx,dxgs,dxjp,dxqp,zjzd,qxzd,fytjxs,mrpx,px,ljq,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_KZ','物联网-网关控制弹窗','02','table','default','zhxf_wlw_wggl','sjsj2_dev','KZ','WANGGUANKONGZHI','id','id','1','1','999','cn.trimdata.sjsj.wlwgl.WgglLjq','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ');

INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdcd,kjlx,zdzdlb,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,cjsj,gxsj,kzxx)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ'),zddm,zdmc,zdlx,zdcd,kjlx,zdzdlb,zdkd,px,0,1,1,'1','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),kzxx
FROM sjsj2_dev.sys_sjgl_sjzd
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL')
  AND zddm IN ('id','wgbh','sbydz','zt','jtwz','azld','azlc','kzfs','zl','zlzjh','zlhlh','zlsbh','bjlx','zlbjdz')
  AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd k WHERE k.sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ') AND k.zddm=sjsj2_dev.sys_sjgl_sjzd.zddm);
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs=0,xzzs=1,bjzs=1 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET bjzs=0 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ') AND zddm IN ('wgbh','sbydz','zt','jtwz','azld','azlc');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$radio' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ') AND zddm='kzfs';

UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,'$.fields.myLbcz.kzxxObj.kjkz.btns.control',JSON_OBJECT(
  'px',50,'type','text','status','primary','content','控制',
  'buttonOptions',JSON_OBJECT('clfs','tcck','sfxyxzjl',true,
    'dxjcxx',JSON_OBJECT('sjdx',JSON_OBJECT('dxdm','WLWGL_KZ'),'sys',JSON_OBJECT('authCode','WLWGL_KZ','cllx','update')))
)), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
