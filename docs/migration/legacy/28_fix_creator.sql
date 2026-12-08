-- created_by_id/updated_by_id 原按原库int迁移，存不下本系统GUID用户ID；改varchar(64)后填真实sys用户ID
ALTER TABLE sjsj2_dev.zhxf_wlw_wggl MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_wlw_ycsb MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_wlw_ckcj MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_sjjr_sbysxx MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_xtgl_xqgl MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_xtgl_zczjxh MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;

UPDATE sjsj2_dev.zhxf_wlw_wggl SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_wlw_ycsb SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_wlw_ckcj SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_sjjr_sbysxx SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
DELETE FROM sjsj2_dev.sys_qx_yhxx WHERE id='1' AND yhdm='1' AND yhxm='Super Admin';
SELECT created_by_id,COUNT(*) FROM sjsj2_dev.zhxf_wlw_wggl GROUP BY created_by_id;
