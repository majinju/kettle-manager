-- 逐字段还原：创建人显示姓名、设备型号显示名称、指令/控制方式显示中文（来源：参考系统 collections:list fields uiSchema.enum + belongsTo）

-- 1) 用户映射：原库 created_by_id=1 对应 nocobase root(Super Admin)，本系统用 GUID 主键，补一条 id=1 专供字典翻译
INSERT INTO sjsj2_dev.sys_qx_yhxx (id,yhxm,yhdm,lxdh,yhmm,yxx,px)
SELECT '1','Super Admin','1','','', '1',99999
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_yhxx WHERE id='1');

-- 2) 字典类别注册（在 SYS_COMMON_ZDLB 下）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_SBXH','物联网-设备型号(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_SBXH');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_ZL','物联网-指令(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_ZL');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_KZFS','物联网-控制方式(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_KZFS');

-- 3) 枚举项（参考系统 uiSchema.enum 原样）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','1','纵横-EC100',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','2','纵横-EG8200',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='2');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','3','有人-EG228',30,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='3');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','4','辉为-DTU706',40,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='4');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','5','远众-TSI07BW-1G+8G',50,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='5');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','1','复位',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','2','消音',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='2');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','3','自动',30,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='3');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','4','手动',40,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='4');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','5','启动',50,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='5');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','6','停止',60,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='6');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_KZFS','1','协议',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_KZFS' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_KZFS','2','按键',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_KZFS' AND dm='2');

-- 4) 绑定字段
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_SBXH'
WHERE zddm='sbxh' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_ZL'
WHERE zddm='zl' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_KZFS'
WHERE zddm='kzfs' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
