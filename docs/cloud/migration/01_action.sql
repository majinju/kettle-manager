UPDATE sjsj2_dev.sys_sjgl_sjdx
SET ljq='cn.trimdata.sjsj.wlwgl.WgglLjq',
    kzxx=JSON_SET(kzxx, '$.cllxkz', JSON_OBJECT(
      'select', JSON_OBJECT(
        'qxpz', JSON_OBJECT(
          'plclLeft', JSON_OBJECT(
            'synGateway', JSON_OBJECT('type','primary','content','同步网关','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false)),
            'control', JSON_OBJECT('type','primary','content','控制','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false)),
            'collect', JSON_OBJECT('type','primary','content','采集','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false))
          )
        )
      )
    ))
WHERE dxdm='WLWGL_WGGL';

UPDATE sjsj2_dev.sys_sjgl_sjdx
SET ljq='cn.trimdata.sjsj.wlwgl.WgglLjq',
    kzxx=JSON_SET(kzxx, '$.cllxkz', JSON_OBJECT(
      'select', JSON_OBJECT(
        'qxpz', JSON_OBJECT(
          'plclLeft', JSON_OBJECT(
            'collect', JSON_OBJECT('type','primary','content','采集','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false))
          )
        )
      )
    ))
WHERE dxdm='WLWGL_CJCJ';

INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_synGateway','同步网关',id,'03','01','04','90','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_control','控制',id,'03','01','04','100','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_collect','采集',id,'03','01','04','110','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_CJCJ_collect','采集',id,'03','01','04','90','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_CJCJ';
