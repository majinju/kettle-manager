/**
 * Flowable 流程工作台服务层（工单 #29）。
 *
 * <p>{@link cn.trimdata.sjsj.demo.flowable.service.FlowWorkspaceService} 封装模型保存/部署、
 * 实例发起、任务办理与加签/退回等引擎操作；
 * {@link cn.trimdata.sjsj.demo.flowable.service.FlowBpmnBootstrap} 负责内置样例的幂等初始化；
 * {@link cn.trimdata.sjsj.demo.flowable.service.FlowDiagramService} 输出实时高亮流程图 SVG。</p>
 */
package cn.trimdata.sjsj.demo.flowable.service;
