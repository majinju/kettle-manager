/**
 * 定制首页数据契约。
 * 不新增后端接口：所有数据均由统一入口 /sjsj-ht/default 的现有报文获取。
 */

/** 统计卡数据：ok=false 时页面显示 "-"，用于区分「取数失败」与「真实 0」 */
export interface StatCard {
    key: string;
    label: string;
    value: string | number;
    ok: boolean;
    hint: string;
}

/** 通知公告条目 */
export interface Notice {
    id: string;
    xxnr: string;
    cjsj: string;
    ydzt: string;
}

/** 快捷入口 */
export interface QuickEntry {
    title: string;
    url: string;
    glyph: string;
    tone: string;
}

/** 定制首页模型接口 */
export default interface IDashboardModel {
    /** 并发加载三个统计卡，失败项降级为 "-" */
    getStats(): Promise<StatCard[]>;
    /** 加载最近 5 条未读通知；无数据返回空数组 */
    getNotices(): Promise<Notice[]>;
    /** 将单条通知标记为已读 */
    markRead(id: string): Promise<boolean>;
}
