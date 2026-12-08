import IDashboardModel, { Notice, StatCard } from './IDashboardModel';
import { getNoticeList, getStatTotal, markNoticeRead } from '@/utils/net';

/**
 * 定制首页数据实现。
 *
 * 约定（与线上实测一致）：
 * - 统一入口的总量字段为 res.data.data.totalRow，不是 page.total；
 * - 通知报文与 PC Home.getXtxx 同款，不带 authCode；仅 403 时由 net 层兜底重试；
 * - 三路统计并发，任一失败显示 "-"，绝不把失败伪装成 0。
 */
export default class DashboardModelImp implements IDashboardModel {
    /** 三个统计卡的报文定义（顺序即页面展示顺序） */
    private readonly statRequests: Array<{
        key: string;
        label: string;
        hint: string;
        dxdm: string;
        yobj: Record<string, string>;
        authCode: string;
    }> = [
        { key: 'notice', label: '未读通知', hint: '待查阅', dxdm: 'SYS_PTGL_XTXX', yobj: { ydzt: '0' }, authCode: '' },
        { key: 'gateway', label: '接入网关', hint: '台设备', dxdm: 'WLWGL_WGGL', yobj: {}, authCode: 'WLWGL_WGGL' },
        { key: 'dict', label: '字典类别', hint: '类字典', dxdm: 'SYS_SJGL_TYZD', yobj: { zdlb: 'SYS_COMMON_ZDLB' }, authCode: 'QTQX_ZDGL' },
    ];

    /** 从统一入口响应中提取 totalRow；非法值直接抛错以触发降级 */
    private extractTotal(res: any): number {
        const payload: any = res && res.data && res.data.data ? res.data.data : (res && res.data) || {};
        const total: any = payload.totalRow;
        if (typeof total !== 'number' || !isFinite(total) || total < 0) {
            throw new Error('totalRow 无效');
        }
        return total;
    }

    /** 并发加载统计卡，失败项降级为 "-" */
    public getStats(): Promise<StatCard[]> {
        return Promise.allSettled(
            this.statRequests.map((req) => getStatTotal(req.dxdm, req.yobj, req.authCode)),
        ).then((results) => results.map((result: any, index: number) => {
            const req = this.statRequests[index];
            if (result.status === 'fulfilled') {
                try {
                    return { key: req.key, label: req.label, value: this.extractTotal(result.value), ok: true, hint: req.hint };
                } catch (e) {
                    // 响应结构不符合预期：与请求失败同样降级
                }
            }
            return { key: req.key, label: req.label, value: '-', ok: false, hint: req.hint };
        }));
    }

    /** 从响应中提取通知列表 */
    private extractNotices(res: any): Notice[] {
        const envelope: any = (res && res.data) || {};
        const payload: any = envelope.data || envelope;
        const list: any = payload.list || [];
        if (!Array.isArray(list)) return [];
        return list.map((item: any) => ({
            id: String(item.id || ''),
            xxnr: String(item.xxnr || '（无内容）'),
            cjsj: String(item.cjsj || ''),
            ydzt: String(item.ydzt || '0'),
        }));
    }

    /** 拉取通知；接口异常时返回空数组由页面展示友好空态 */
    public getNotices(): Promise<Notice[]> {
        return getNoticeList()
            .then((res: any) => this.extractNotices(res))
            .catch(() => []);
    }

    /** 标记通知已读；失败返回 false，页面保留原状态 */
    public markRead(id: string): Promise<boolean> {
        if (!id) return Promise.resolve(false);
        return markNoticeRead(id)
            .then((res: any) => {
                const envelope: any = (res && res.data) || {};
                return envelope.status !== false && envelope.code !== 500;
            })
            .catch(() => false);
    }
}
