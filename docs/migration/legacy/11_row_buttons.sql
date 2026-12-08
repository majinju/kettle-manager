-- 行内操作列按钮必须配在系统参数 sys_sjgl_dzd（SYS_SJGL_APPCONFIG，dm=<对象DXDM>.kzxx）
-- 注意：Conf.getVal 读 mc 字段，mc 必须是纯 JSON，不能写中文描述！
-- 不是配在 sys_sjgl_sjdx.kzxx（对象 kzxx 不覆盖默认 myLbcz 按钮）
SET @wggl_btn='{"fields":{"myLbcz":{"px":1,"kzxxObj":{"kjkz":{"fixed":"right","zdans":6,"btns":{
"dxjcxx":{"px":10,"type":"text","status":"primary","content":"查看","buttonOptions":{"clfs":"tcck","dxjcxx":{"sys":{"cllx":"dxjcxx"},"sjdx":{"dxdm":"WLWGL_WGGL"}}}},
"update":{"px":20,"type":"text","status":"primary","content":"编辑","buttonOptions":{"clfs":"tcck","bjqx":true,"dxjcxx":{"sys":{"cllx":"update"},"sjdx":{"dxdm":"WLWGL_WGGL"}}}},
"delete":{"px":30,"type":"text","status":"primary","content":"删除","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true}},
"fzjl":{"px":40,"type":"text","status":"primary","content":"复制","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true,"params":{"sys":{"zxcz":"plcl"}}}},
"control":{"px":50,"type":"text","status":"primary","content":"控制","buttonOptions":{"clfs":"htqq","htqqts":false}},
"synGateway":{"px":60,"type":"text","status":"primary","content":"同步网关","buttonOptions":{"clfs":"htqq","htqqts":false}}
}}}}}}';
INSERT INTO sjsj2_dev.sys_sjgl_dzd (id,dm,px,zdlb,mc,ms,jp,qp,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WGGL.kzxx',99999,'SYS_SJGL_APPCONFIG',@wggl_btn,'','','',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),NULL,NULL,'1','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004',@wggl_btn,3
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx');
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';

SET @cjcj_btn='{"fields":{"myLbcz":{"kzxxObj":{"kjkz":{"fixed":"right","zdans":4,"btns":{
"dxjcxx":{"px":10,"type":"text","status":"primary","content":"查看","buttonOptions":{"clfs":"tcck","dxjcxx":{"sys":{"cllx":"dxjcxx"},"sjdx":{"dxdm":"WLWGL_CJCJ"}}}},
"update":{"px":20,"type":"text","status":"primary","content":"编辑","buttonOptions":{"clfs":"tcck","bjqx":true,"dxjcxx":{"sys":{"cllx":"update"},"sjdx":{"dxdm":"WLWGL_CJCJ"}}}},
"delete":{"px":30,"type":"text","status":"primary","content":"删除","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true}},
"collect":{"px":40,"type":"text","status":"primary","content":"采集","buttonOptions":{"clfs":"htqq","htqqts":false}}
}}}}}}';
INSERT INTO sjsj2_dev.sys_sjgl_dzd (id,dm,px,zdlb,mc,ms,jp,qp,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
SELECT REPLACE(UUID(),'-',''),'WLWGL_CJCJ.kzxx',99999,'SYS_SJGL_APPCONFIG',@cjcj_btn,'','','',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),NULL,NULL,'1','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004',@cjcj_btn,3
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx');
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';

-- 清理之前误配在对象表 kzxx 的按钮
UPDATE sjsj2_dev.sys_sjgl_sjdx SET kzxx=JSON_REMOVE(kzxx,'$.fields.myLbcz') WHERE dxdm IN ('WLWGL_WGGL','WLWGL_CJCJ');
