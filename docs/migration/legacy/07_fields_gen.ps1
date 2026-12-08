# 按 nocobase V2 基准配置 7 个物联网对象的字段中文名、查询/列表/表单展示
# 字段映射：zddm -> @{ name=中文名; cx=查询1/0; lb=列表1/0; form=表单1/0; kjlx=控件 }
$objs = @{
  'WLWGL_WGGL' = @{
    fields = @{
      'wgbh'      = @{ n='网关编号';   cx=1; lb=1; f=1 }
      'sbxh'      = @{ n='设备型号';   cx=1; lb=1; f=1; k='$select' }
      'zt'        = @{ n='状态';       cx=1; lb=1; f=1; k='$select' }
      'jtwz'      = @{ n='具体位置';   cx=1; lb=1; f=1 }
      'azld'      = @{ n='安装楼栋';   cx=0; lb=1; f=1 }
      'azlc'      = @{ n='安装楼层';   cx=0; lb=1; f=1; k='ElInputNumber' }
      'xqId'      = @{ n='小区';       cx=1; lb=1; f=1; k='$select' }
      'ssdwId'    = @{ n='所属单位';   cx=1; lb=1; f=1; k='$select' }
      'bz'        = @{ n='备注';       cx=0; lb=1; f=1 }
      'sbydz'     = @{ n='设备源地址'; cx=0; lb=1; f=1 }
      'canBtl'    = @{ n='can1波特率'; cx=0; lb=1; f=1; k='ElInputNumber' }
      'btl_485_1' = @{ n='485-1波特率';cx=0; lb=1; f=1; k='ElInputNumber' }
      'createdAt' = @{ n='创建时间';   cx=0; lb=1; f=0; k='ElDatePicker' }
      'updatedAt' = @{ n='最后更新时间';cx=0; lb=1; f=0; k='ElDatePicker' }
      'kongzhiId' = @{ n='控制方式';   cx=0; lb=1; f=1; k='$select' }
      'jiexiId'   = @{ n='解析方式';   cx=0; lb=1; f=1; k='$select' }
      'createdById'=@{ n='创建人';     cx=0; lb=1; f=0 }
      'zl'        = @{ n='指令';       cx=0; lb=0; f=1 }
      'zlzjh'     = @{ n='指令主机号'; cx=0; lb=0; f=1; k='ElInputNumber' }
      'zlsbh'     = @{ n='指令设备号'; cx=0; lb=0; f=1; k='ElInputNumber' }
      'zlhlh'     = @{ n='指令回路号'; cx=0; lb=0; f=1; k='ElInputNumber' }
      'zlbjdz'    = @{ n='指令部件地址';cx=0; lb=0; f=1 }
      'bjlx'      = @{ n='部件类型';   cx=0; lb=0; f=1; k='ElInputNumber' }
      'dtpzcs'    = @{ n='动态配置参数';cx=0; lb=0; f=1 }
      'kzfs'      = @{ n='控制方式';   cx=0; lb=0; f=0 }
      'ajzlId'    = @{ n='报警主机';   cx=0; lb=0; f=0 }
      'id'        = @{ n='ID';         cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人'; cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_XQGL' = @{
    fields = @{
      'xqmc'   = @{ n='小区名称'; cx=1; lb=1; f=1 }
      'xinghao'= @{ n='型号';     cx=0; lb=1; f=1 }
      'pinpai' = @{ n='品牌';     cx=1; lb=1; f=1; k='$select' }
      'quhua'  = @{ n='区划';     cx=1; lb=1; f=1; k='$select' }
      'lxr'    = @{ n='联系人';   cx=1; lb=1; f=1 }
      'lxdh'   = @{ n='联系电话'; cx=1; lb=1; f=1; k='ElInputNumber' }
      'sl'     = @{ n='数量';     cx=0; lb=0; f=1; k='ElInputNumber' }
      'ljzs'   = @{ n='联机组数'; cx=0; lb=0; f=1 }
      'crt'    = @{ n='CRT情况';  cx=0; lb=0; f=1 }
      'zjzp'   = @{ n='主机照片'; cx=0; lb=0; f=1 }
      'can'    = @{ n='can情况';  cx=0; lb=0; f=1 }
      'can_img'= @{ n='can照片';  cx=0; lb=0; f=1 }
      'weizhi' = @{ n='位置';     cx=0; lb=0; f=1 }
      'createdAt'=@{ n='创建时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'updatedAt'=@{ n='最后更新时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人';cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人';cx=0; lb=0; f=0 }
      'id'     = @{ n='ID';       cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_YCSB' = @{
    fields = @{
      'wgsb_sbydz'=@{ n='网关源地址';cx=1; lb=0; f=1 }
      'createdAt' =@{ n='创建时间';cx=1; lb=0; f=0; k='ElDatePicker' }
      'xxms'      =@{ n='消息描述';cx=1; lb=1; f=1 }
      'bjdz'      =@{ n='部件地址';cx=1; lb=1; f=1 }
      'fssj'      =@{ n='发送时间';cx=1; lb=1; f=1; k='ElDatePicker' }
      'wgsb'      =@{ n='网关设备';cx=1; lb=1; f=1 }
      'mingling'  =@{ n='命令';   cx=0; lb=1; f=1 }
      'zjh'       =@{ n='主机号'; cx=0; lb=0; f=1 }
      'sjcd'      =@{ n='数据长度';cx=0; lb=0; f=1 }
      'dataUnitIdentifier'=@{ n='数据单元类型';cx=0; lb=0; f=1 }
      'dataUnitIdentifierDesc'=@{ n='应用数据单元';cx=0; lb=0; f=1 }
      'sbsj'      =@{ n='上报数据';cx=0; lb=0; f=1 }
      'updatedAt' =@{ n='最后更新时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人';cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人';cx=0; lb=0; f=0 }
      'id'        =@{ n='ID';     cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_ZCZXH' = @{
    fields = @{
      'lx'        =@{ n='类型';     cx=1; lb=1; f=1; k='$select' }
      'czdm'      =@{ n='操作代码'; cx=1; lb=1; f=1 }
      'czmc'      =@{ n='操作名称'; cx=1; lb=1; f=1 }
      'bz'        =@{ n='备注';     cx=0; lb=1; f=1 }
      'createdAt' =@{ n='创建时间'; cx=0; lb=0; f=0; k='ElDatePicker' }
      'updatedAt' =@{ n='最后更新时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人'; cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人';cx=0; lb=0; f=0 }
      'id'        =@{ n='ID';       cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_CJCJ' = @{
    fields = @{
      'xiaoqu'    =@{ n='小区';     cx=1; lb=1; f=1 }
      'zjxh'      =@{ n='主机型号'; cx=1; lb=1; f=1 }
      'port'      =@{ n='采集端口'; cx=1; lb=1; f=1 }
      'cksj'      =@{ n='串口数据'; cx=1; lb=1; f=1 }
      'createdAt' =@{ n='创建时间'; cx=1; lb=0; f=0; k='ElDatePicker' }
      'updatedAt' =@{ n='最后更新时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人'; cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人';cx=0; lb=0; f=0 }
      'id'        =@{ n='ID';       cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_SBYSXX' = @{
    fields = @{
      'deviceNo'=@{ n='设备编号'; cx=1; lb=1; f=1 }
      'productModel'=@{ n='产品型号'; cx=1; lb=1; f=1 }
      'installationArea'=@{ n='安装区域'; cx=1; lb=1; f=1 }
      'specificLocation'=@{ n='具体位置'; cx=0; lb=1; f=1 }
      'sourceAddress'=@{ n='源地址'; cx=1; lb=1; f=1 }
      'buildingNo'=@{ n='楼栋号'; cx=0; lb=1; f=1 }
      'floor'    =@{ n='楼层';     cx=0; lb=1; f=1 }
      'data'     =@{ n='数据';     cx=0; lb=0; f=1 }
      'mergedName'=@{ n='合并名称';cx=0; lb=0; f=1 }
      'chengtouAccess'=@{ n='城投接入';cx=0; lb=0; f=1 }
      'zongduiAccess'=@{ n='总队接入';cx=0; lb=0; f=1 }
      'zongduiProjectNo'=@{ n='总队项目编号';cx=0; lb=0; f=1 }
      'zongduiProjectName'=@{ n='总队项目名称';cx=0; lb=0; f=1 }
      'date'     =@{ n='日期';     cx=0; lb=1; f=1; k='ElDatePicker' }
      'detailsAddress'=@{ n='详细地址';cx=0; lb=0; f=1 }
      'lat'      =@{ n='纬度';     cx=0; lb=0; f=1 }
      'lon'      =@{ n='经度';     cx=0; lb=0; f=1 }
      'workOrderName'=@{ n='工单名称';cx=0; lb=0; f=1 }
      'productId'=@{ n='产品ID';  cx=0; lb=0; f=1 }
      'productName'=@{ n='产品名称';cx=0; lb=0; f=1 }
      'buildingId'=@{ n='建筑ID'; cx=0; lb=0; f=1 }
      'building' =@{ n='建筑';     cx=0; lb=0; f=1 }
      'createdAt'=@{ n='创建时间'; cx=0; lb=0; f=0; k='ElDatePicker' }
      'updatedAt'=@{ n='最后更新时间';cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人'; cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人';cx=0; lb=0; f=0 }
      'id'       =@{ n='ID';       cx=0; lb=0; f=0 }
    }
  }
  'WLWGL_BUILDINGS' = @{
    fields = @{
      'architecture_name'=@{ n='建筑名称'; cx=1; lb=1; f=1 }
      'address'=@{ n='地址'; cx=1; lb=1; f=1 }
      'building_type_name'=@{ n='建筑类型名称'; cx=1; lb=1; f=1 }
      'fire_manage_unit'=@{ n='消防管理单位'; cx=1; lb=0; f=1 }
      'social_unit_name'=@{ n='社会单位名称'; cx=1; lb=1; f=1 }
      'name_and_phone'=@{ n='姓名和电话'; cx=0; lb=0; f=1 }
      'settled_unit_quantity'=@{ n='入驻单位数量'; cx=0; lb=0; f=1 }
      'device_quantity'=@{ n='设备数量'; cx=0; lb=0; f=1 }
      'key_site_quantity'=@{ n='重点部位数量'; cx=0; lb=0; f=1 }
      'create_time'=@{ n='创建时间'; cx=0; lb=1; f=0 }
      'architecture_nature'=@{ n='建筑性质'; cx=0; lb=0; f=1 }
      'region_name'=@{ n='区县名称'; cx=1; lb=1; f=1 }
      'building_type'=@{ n='建筑类型'; cx=0; lb=0; f=1 }
      'region_id'=@{ n='区县代码'; cx=0; lb=0; f=1 }
      'fire_dutyer_name'=@{ n='消防安全责任人姓名'; cx=0; lb=0; f=1 }
      'fire_dutyer_phone'=@{ n='消防安全责任人电话'; cx=0; lb=0; f=1 }
      'audit_status'=@{ n='审核状态'; cx=0; lb=0; f=1 }
      'street_id'=@{ n='街道ID'; cx=0; lb=0; f=1 }
      'street_name'=@{ n='街道名称'; cx=1; lb=0; f=1 }
      'is_group_account'=@{ n='是否集团账户'; cx=0; lb=0; f=1 }
      'social_unit_id'=@{ n='社会单位ID'; cx=0; lb=0; f=1 }
      'qr_url'=@{ n='二维码URL'; cx=0; lb=0; f=1 }
      'is_install'=@{ n='是否安装设备'; cx=0; lb=0; f=1 }
      'architecture_height'=@{ n='建筑高度'; cx=0; lb=0; f=1 }
      'architecture_area'=@{ n='建筑面积'; cx=0; lb=0; f=1 }
      'floor_ground'=@{ n='地上楼层数'; cx=0; lb=0; f=1 }
      'hanging_layer'=@{ n='悬挂层数'; cx=0; lb=0; f=1 }
      'floor_underground'=@{ n='地下楼层数'; cx=0; lb=0; f=1 }
      'floor_total'=@{ n='总楼层数'; cx=0; lb=0; f=1 }
      'main_build_id'=@{ n='主建筑ID'; cx=0; lb=0; f=1 }
      'lon'=@{ n='经度'; cx=0; lb=0; f=1 }
      'lat'=@{ n='纬度'; cx=0; lb=0; f=1 }
      'structure_type'=@{ n='结构类型'; cx=0; lb=0; f=1 }
      'structure_type_name'=@{ n='结构类型名称'; cx=0; lb=0; f=1 }
      'architecture_use'=@{ n='建筑用途'; cx=0; lb=0; f=1 }
      'architecture_use_name'=@{ n='建筑用途名称'; cx=0; lb=0; f=1 }
      'type'=@{ n='类型'; cx=0; lb=0; f=1 }
      'type_name'=@{ n='类型名称'; cx=0; lb=0; f=1 }
      'fire_danger'=@{ n='火灾危险等级'; cx=0; lb=0; f=1 }
      'fire_danger_name'=@{ n='火灾危险等级名称'; cx=0; lb=0; f=1 }
      'fire_proof'=@{ n='防火等级'; cx=0; lb=0; f=1 }
      'fire_proof_name'=@{ n='防火等级名称'; cx=0; lb=0; f=1 }
      'build_groups_id'=@{ n='建筑群ID'; cx=0; lb=0; f=1 }
      'build_groups_name'=@{ n='建筑群名称'; cx=0; lb=0; f=1 }
      'jzbh'=@{ n='建筑编号'; cx=1; lb=1; f=1 }
      'status'=@{ n='状态'; cx=0; lb=1; f=1 }
      'update_time'=@{ n='更新时间'; cx=0; lb=0; f=0 }
      'jzzt'=@{ n='建筑状态'; cx=0; lb=0; f=1 }
      'jzzt_des'=@{ n='建筑状态描述'; cx=0; lb=0; f=1 }
      'ext_id'=@{ n='建筑ID'; cx=0; lb=0; f=1 }
      'uuid'=@{ n='UUID'; cx=0; lb=0; f=1 }
      'down_num'=@{ n='下载次数'; cx=0; lb=0; f=0 }
      'scan_num'=@{ n='扫描次数'; cx=0; lb=0; f=0 }
      'db_id'=@{ n='数据库ID'; cx=0; lb=0; f=1 }
      'ext_created_at'=@{ n='记录创建时间'; cx=0; lb=0; f=0 }
      'ext_updated_at'=@{ n='记录更新时间'; cx=0; lb=0; f=0 }
      'createdAt'=@{ n='创建时间'; cx=0; lb=0; f=0; k='ElDatePicker' }
      'updatedAt'=@{ n='最后更新时间'; cx=0; lb=0; f=0; k='ElDatePicker' }
      'createdById'=@{ n='创建人'; cx=0; lb=0; f=0 }
      'updatedById'=@{ n='最后更新人'; cx=0; lb=0; f=0 }
      'id'=@{ n='ID'; cx=0; lb=0; f=0 }
    }
  }
}
$lines = @()
foreach($dxdm in $objs.Keys){
  $sxId = "(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='$dxdm')"
  $lines += "UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=$sxId;"
  foreach($zdm in $objs[$dxdm].fields.Keys){
    $f = $objs[$dxdm].fields[$zdm]
    $n = $f.n -replace "'", "''"
    $sets = "zdmc='$n',cxzs='$($f.cx)',lbzs='$($f.lb)',xzzs='$($f.f)',bjzs='$($f.f)'"
    if($f.k){ $sets += ",kjlx='$($f.k)'" }
    # 兼容 snake_case 配置与驼峰字段表：同时匹配原样和驼峰形式
    $camel = ($zdm -split '_' | ForEach-Object { if($_){ $_.Substring(0,1).ToUpper() + $_.Substring(1) } }) -join ''
    $where = "zddm='$zdm'"
    if($camel -ne $zdm){ $where = "($where OR zddm='$camel')" }
    $lines += "UPDATE sjsj2_dev.sys_sjgl_sjzd SET $sets WHERE sjdx=$sxId AND $where;"
  }
}
$lines -join "`n" | Set-Content 'f:\workspace\sjsj\tmp_config_fields.sql' -Encoding UTF8
"generated $($lines.Count) statements"
