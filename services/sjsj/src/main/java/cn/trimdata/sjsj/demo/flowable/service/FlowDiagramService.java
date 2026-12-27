package cn.trimdata.sjsj.demo.flowable.service;

import org.flowable.bpmn.model.BpmnModel;
import org.flowable.bpmn.model.EndEvent;
import org.flowable.bpmn.model.ExclusiveGateway;
import org.flowable.bpmn.model.FlowElement;
import org.flowable.bpmn.model.FlowNode;
import org.flowable.bpmn.model.Gateway;
import org.flowable.bpmn.model.GraphicInfo;
import org.flowable.bpmn.model.ParallelGateway;
import org.flowable.bpmn.model.SequenceFlow;
import org.flowable.bpmn.model.StartEvent;
import org.flowable.bpmn.model.UserTask;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * 基于 BPMN DI 坐标生成轻量 SVG 流程图，并高亮当前活跃节点（工单 #29）。
 *
 * <p>不使用 AWT/ImageIO：避免容器内无中文字体导致中文节点名变方块，
 * 同时前端可直接内联显示与缩放。若 XML 缺少 DI 坐标则按拓扑顺序补默认坐标。</p>
 */
@Service
public class FlowDiagramService {

    /** 根据 BpmnModel 与活跃节点集合生成 SVG 字符串 */
    public String svg(BpmnModel model, Collection<String> activeIds) {
        Set<String> active = activeIds == null ? new HashSet<>() : new HashSet<>(activeIds);
        double maxX = 400, maxY = 300;
        int fallbackX = 60;
        for (FlowElement element : model.getMainProcess().getFlowElements()) {
            GraphicInfo gi = model.getGraphicInfo(element.getId());
            if (gi == null && element instanceof FlowNode) {
                gi = new GraphicInfo(fallbackX, 120,
                        element instanceof Gateway ? 50 : 110,
                        element instanceof StartEvent || element instanceof EndEvent ? 40 : 70);
                model.addGraphicInfo(element.getId(), gi);
                fallbackX += 150;
            }
            if (gi != null) {
                maxX = Math.max(maxX, gi.getX() + gi.getWidth() + 60);
                maxY = Math.max(maxY, gi.getY() + gi.getHeight() + 60);
            }
        }

        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n");
        sb.append("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"").append((int) maxX)
                .append("\" height=\"").append((int) maxY)
                .append("\" viewBox=\"0 0 ").append((int) maxX).append(' ').append((int) maxY).append("\">\n");
        sb.append("<defs><marker id=\"arrow\" markerWidth=\"8\" markerHeight=\"8\" refX=\"7\" refY=\"3\" "
                + "orient=\"auto\"><path d=\"M0,0 L0,6 L7,3 z\" fill=\"#94a3b8\"/></marker>"
                + "<marker id=\"arrow-active\" markerWidth=\"8\" markerHeight=\"8\" refX=\"7\" refY=\"3\" "
                + "orient=\"auto\"><path d=\"M0,0 L0,6 L7,3 z\" fill=\"#16a34a\"/></marker></defs>\n");
        sb.append("<rect width=\"100%\" height=\"100%\" fill=\"#ffffff\"/>\n");

        // 连线：优先使用 DI waypoints，缺失时用起止节点中心直连
        for (FlowElement element : model.getMainProcess().getFlowElements()) {
            if (!(element instanceof SequenceFlow)) continue;
            SequenceFlow flow = (SequenceFlow) element;
            List<GraphicInfo> points = model.getFlowLocationGraphicInfo(flow.getId());
            if (points == null || points.isEmpty()) {
                points = new ArrayList<>();
                GraphicInfo a = model.getGraphicInfo(flow.getSourceRef());
                GraphicInfo b = model.getGraphicInfo(flow.getTargetRef());
                if (a != null && b != null) {
                    points.add(new GraphicInfo(a.getX() + a.getWidth() / 2, a.getY() + a.getHeight() / 2));
                    points.add(new GraphicInfo(b.getX() + b.getWidth() / 2, b.getY() + b.getHeight() / 2));
                }
            }
            if (points.size() < 2) continue;
            boolean highlight = active.contains(flow.getSourceRef());
            StringBuilder poly = new StringBuilder();
            for (GraphicInfo p : points) {
                poly.append((int) p.getX()).append(',').append((int) p.getY()).append(' ');
            }
            sb.append("<polyline points=\"").append(poly.toString().trim())
                    .append("\" fill=\"none\" stroke=\"").append(highlight ? "#16a34a" : "#94a3b8")
                    .append("\" stroke-width=\"").append(highlight ? 2 : 1.4)
                    .append("\" marker-end=\"url(#").append(highlight ? "arrow-active" : "arrow").append(")\"/>\n");
        }

        // 节点
        for (FlowElement element : model.getMainProcess().getFlowElements()) {
            if (!(element instanceof FlowNode)) continue;
            GraphicInfo gi = model.getGraphicInfo(element.getId());
            if (gi == null) continue;
            boolean isActive = active.contains(element.getId());
            String stroke = isActive ? "#16a34a" : "#64748b";
            String fill = isActive ? "#dcfce7" : "#f8fafc";
            double x = gi.getX(), y = gi.getY(), w = gi.getWidth(), h = gi.getHeight();
            if (element instanceof StartEvent || element instanceof EndEvent) {
                sb.append("<ellipse cx=\"").append(x + w / 2).append("\" cy=\"").append(y + h / 2)
                        .append("\" rx=\"").append(w / 2).append("\" ry=\"").append(h / 2)
                        .append("\" fill=\"").append(element instanceof EndEvent ? "#fee2e2" : fill)
                        .append("\" stroke=\"").append(stroke).append("\" stroke-width=\"2\"/>\n");
            } else if (element instanceof Gateway) {
                double cx = x + w / 2, cy = y + h / 2;
                sb.append("<polygon points=\"").append(cx).append(',').append(y)
                        .append(' ').append(x + w).append(',').append(cy)
                        .append(' ').append(cx).append(',').append(y + h)
                        .append(' ').append(x).append(',').append(cy)
                        .append("\" fill=\"#fef9c3\" stroke=\"").append(stroke).append("\" stroke-width=\"1.6\"/>\n");
            } else {
                sb.append("<rect x=\"").append(x).append("\" y=\"").append(y)
                        .append("\" width=\"").append(w).append("\" height=\"").append(h)
                        .append("\" rx=\"8\" fill=\"").append(isActive ? "#dcfce7" : "#eff6ff")
                        .append("\" stroke=\"").append(stroke).append("\" stroke-width=\"")
                        .append(isActive ? 2.4 : 1.4).append("\"/>\n");
                if (element instanceof UserTask && ((UserTask) element).getLoopCharacteristics() != null) {
                    sb.append("<text x=\"").append(x + 8).append("\" y=\"").append(y + 14)
                            .append("\" font-size=\"9\" fill=\"#2563eb\">多实例</text>\n");
                }
            }
            String label = element.getName() == null || element.getName().isBlank()
                    ? element.getId() : element.getName();
            sb.append("<text x=\"").append(x + w / 2).append("\" y=\"").append(y + h / 2 + 4)
                    .append("\" text-anchor=\"middle\" font-size=\"11\" font-family=\"sans-serif\" fill=\"#1e293b\">")
                    .append(escape(label)).append("</text>\n");
            if (isActive) {
                sb.append("<circle cx=\"").append(x + w - 4).append("\" cy=\"").append(y + 4)
                        .append("\" r=\"5\" fill=\"#16a34a\"/>\n");
            }
        }
        sb.append("</svg>");
        return sb.toString();
    }

    private static String escape(String s) {
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;");
    }
}
