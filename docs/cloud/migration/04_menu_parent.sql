UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_WLW' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_WGGL','WLWGL_YCSB','WLWGL_CJCJ');
UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_XTGL' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_XQGL','WLWGL_ZCZXH');
UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_SJJR' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_SBYSXX','WLWGL_BUILDINGS');
SELECT dm,mc,fqx,lx,px FROM sjsj2_dev.sys_qx_qxxx WHERE dm LIKE 'WLWGL%' AND lx IN ('01','02') ORDER BY lx DESC,px;
