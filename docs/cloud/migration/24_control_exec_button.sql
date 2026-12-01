-- 控制弹窗内"执行"按钮：虚拟字段 $buttons
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,kjlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,cjsj,gxsj,kzxx)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ'),'myKzan','控制按钮','','$buttons',800,99999,0,1,1,'1','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
'{"kjkz":{"title":"","align":"center","span":24,"btns":{
"control":{"type":"button","content":"执行","status":"primary","px":10,"buttonOptions":{"clfs":"htqq","htqqts":true,"sfjybd":false,"params":{"sys":{"authCode":"WLWGL_KZ","cllx":"control"},"sjdx":{"dxdm":"WLWGL_KZ"}}}},
"gb":{"type":"button","content":"关闭","px":20,"buttonOptions":{"clfs":"gbtc","sfjybd":false}}
}}}'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ') AND zddm='myKzan');
