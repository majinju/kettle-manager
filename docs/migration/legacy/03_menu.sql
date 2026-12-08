INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WLW','物联网管理',id,'02','01','03','10','fa fa-wifi','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_XTGL','系统管理',id,'02','01','03','20','fa fa-cog','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_SJJR','数据接入',id,'02','01','03','30','fa fa-database','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WLW') WHERE dm IN ('WLWGL_WGGL','WLWGL_YCSB','WLWGL_CJCJ');
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_XTGL') WHERE dm IN ('WLWGL_XQGL','WLWGL_ZCZXH');
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_SJJR') WHERE dm IN ('WLWGL_SBYSXX','WLWGL_BUILDINGS');
SELECT dm,mc,fqx,lx,px FROM sjsj2_dev.sys_qx_qxxx WHERE dm LIKE 'WLWGL%' AND lx IN ('01','02') ORDER BY lx DESC,px;
