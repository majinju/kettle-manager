<!-- 数据大师 · 定制首页：欢迎 Banner / 统计卡 / 通知公告 / 快捷入口 -->
<template>
    <base-container :custom-style="{ backgroundColor: '#f5f7fa' }">
        <view class="dashboard">
            <!-- ① 欢迎 Banner -->
            <view class="banner">
                <view class="banner-deco banner-deco-a"></view>
                <view class="banner-deco banner-deco-b"></view>
                <view class="banner-top">
                    <view class="brand">数据大师</view>
                    <view class="date">{{ todayText }}</view>
                </view>
                <view class="greeting">你好，{{ userName }}</view>
                <view class="system">{{ systemName }} · {{ greetingText }}</view>
            </view>

            <!-- ② 统计卡 -->
            <view class="stats">
                <view class="stat-card" v-for="item in stats" :key="item.key">
                    <view class="stat-value" :class="{ 'stat-fail': !item.ok }">{{ item.value }}</view>
                    <view class="stat-label">{{ item.label }}</view>
                    <view class="stat-hint">{{ item.hint }}</view>
                </view>
            </view>

            <!-- ③ 通知公告卡 -->
            <view class="card notice-card">
                <view class="card-head">
                    <view class="card-title"><text class="title-mark"></text>通知公告</view>
                    <view class="card-more" @tap="refreshAll">刷新 ›</view>
                </view>
                <view v-if="notices.length > 0" class="notice-list">
                    <view class="notice-row" v-for="notice in notices" :key="notice.id" @tap="openNotice(notice)">
                        <view class="notice-dot" :class="{ 'dot-read': notice.ydzt === '1' }"></view>
                        <view class="notice-text">{{ notice.xxnr }}</view>
                        <view class="notice-time">{{ formatTime(notice.cjsj) }}</view>
                    </view>
                </view>
                <view v-else class="empty-state">
                    <view class="empty-ring"></view>
                    <view class="empty-title">暂无未读消息</view>
                    <view class="empty-desc">有新的通知公告时会显示在这里</view>
                </view>
            </view>

            <!-- ④ 快捷入口 2×2 -->
            <view class="card quick-card">
                <view class="card-head">
                    <view class="card-title"><text class="title-mark"></text>快捷入口</view>
                    <view class="card-sub">常用功能一键直达</view>
                </view>
                <view class="quick-grid">
                    <view class="quick-item" v-for="entry in quickEntries" :key="entry.title" @tap="openEntry(entry)">
                        <view class="quick-icon" :style="{ background: entry.tone }">{{ entry.glyph }}</view>
                        <view class="quick-name">{{ entry.title }}</view>
                    </view>
                </view>
            </view>

            <view class="page-foot">数据大师 · 让数据更清楚</view>
        </view>

        <!-- 通知详情：长文本可滚动，不截断 -->
        <uni-popup ref="noticePopup" type="center">
            <view class="notice-dialog">
                <view class="dialog-title">通知详情</view>
                <scroll-view class="dialog-body" scroll-y>
                    <view class="dialog-content">{{ currentNotice.xxnr }}</view>
                    <view class="dialog-time">{{ formatFullTime(currentNotice.cjsj) }}</view>
                </scroll-view>
                <view class="dialog-footer">
                    <button class="dialog-btn" @tap="closeNotice">知道了</button>
                </view>
            </view>
        </uni-popup>
    </base-container>
</template>

<script setup lang="ts">
import { onLoad, onPullDownRefresh, onShow } from '@dcloudio/uni-app';
import { computed, ref } from 'vue';
import { useUserStore } from '@/stores/modules/user';
import DashboardModelImp from '../model/DashboardModelImp';
import type IDashboardModel from '../model/IDashboardModel';
import type { Notice, QuickEntry, StatCard } from '../model/IDashboardModel';

const model: IDashboardModel = new DashboardModelImp();
const userStore = useUserStore();

const stats = ref<StatCard[]>([
    { key: 'notice', label: '未读通知', value: '-', ok: false, hint: '待查阅' },
    { key: 'gateway', label: '接入网关', value: '-', ok: false, hint: '台设备' },
    { key: 'dict', label: '字典类别', value: '-', ok: false, hint: '类字典' },
]);
const notices = ref<Notice[]>([]);
const currentNotice = ref<Notice>({ id: '', xxnr: '', cjsj: '', ydzt: '0' });
const noticePopup = ref<any>(null);

const systemName = computed<string>(() => userStore.getCurrentSystemName || '数据世界');
const userName = computed<string>(() => userStore.getUser?.yhxm || userStore.getUser?.yhdm || '用户');

const weekNames = ['星期日', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六'];
const now = new Date();
const todayText = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')} ${weekNames[now.getDay()]}`;
const hour = now.getHours();
const greetingText = hour < 6 ? '夜深了，注意休息' : hour < 12 ? '早上好' : hour < 18 ? '下午好' : '晚上好';

/** 快捷入口 dm 来自设计 §0(f)，字典演示沿用原有特判路径 */
const quickEntries = ref<QuickEntry[]>([
    { title: '网关管理', url: '/pages/sjdx/view/index?dm=WLWGL_WGGL&title=网关管理&authCode=WLWGL_WGGL', glyph: '网', tone: 'linear-gradient(135deg,#415BFD,#6F86FF)' },
    { title: '用传上报', url: '/pages/sjdx/view/index?dm=WLWGL_YCSB&title=用传上报&authCode=WLWGL_YCSB', glyph: '报', tone: 'linear-gradient(135deg,#12B8A6,#4BD3A0)' },
    { title: '数据采集', url: '/pages/sjdx/view/index?dm=WLWGL_CJCJ&title=数据采集&authCode=WLWGL_CJCJ', glyph: '采', tone: 'linear-gradient(135deg,#F5A623,#FFC46B)' },
    { title: '字典演示', url: '/pages/zdgl/view/index', glyph: '字', tone: 'linear-gradient(135deg,#8B5CF6,#B692F6)' },
]);

/** 14 位时间串格式化为 MM-DD HH:mm */
const formatTime = (value: string): string => {
    const text = String(value || '');
    if (text.length < 12) return text;
    return `${text.substring(4, 6)}-${text.substring(6, 8)} ${text.substring(8, 10)}:${text.substring(10, 12)}`;
};

/** 14 位时间串格式化为完整时间 */
const formatFullTime = (value: string): string => {
    const text = String(value || '');
    if (text.length < 14) return text || '暂无时间';
    return `${text.substring(0, 4)}-${text.substring(4, 6)}-${text.substring(6, 8)} ${text.substring(8, 10)}:${text.substring(10, 12)}:${text.substring(12, 14)}`;
};

/** 统计与通知互不阻塞，分别加载 */
const loadStats = (): void => {
    model.getStats().then((result: StatCard[]) => { stats.value = result; });
};

const loadNotices = (): void => {
    model.getNotices().then((result: Notice[]) => { notices.value = result; });
};

const refreshAll = (): void => {
    loadStats();
    loadNotices();
};

/** 点击通知：弹详情 + 标记已读 + 刷新统计 */
const openNotice = (notice: Notice): void => {
    currentNotice.value = notice;
    if (noticePopup.value) noticePopup.value.open('center');
    if (notice.ydzt !== '1') {
        model.markRead(notice.id).then((success: boolean) => {
            if (!success) return;
            notice.ydzt = '1';
            loadStats();
        });
    }
};

const closeNotice = (): void => {
    if (noticePopup.value) noticePopup.value.close();
};

const openEntry = (entry: QuickEntry): void => {
    uni.navigateTo({ url: entry.url });
};

onLoad(() => { refreshAll(); });
onShow(() => { refreshAll(); });
onPullDownRefresh(() => {
    refreshAll();
    setTimeout(() => uni.stopPullDownRefresh(), 600);
});
</script>

<style lang="scss" scoped>
.dashboard {
    min-height: 100vh;
    padding: 0 $gap 160rpx;
    background: $page-bg;
    box-sizing: border-box;
}

.banner {
    position: relative;
    overflow: hidden;
    margin: 0 0 $gap;
    padding: 44rpx 36rpx 40rpx;
    border-radius: 0 0 40rpx 40rpx;
    background: $brand-grad;
    color: #fff;
    box-shadow: 0 12rpx 32rpx rgba(65, 91, 253, 0.22);
}

.banner-deco {
    position: absolute;
    border-radius: 50%;
    background: rgba(255, 255, 255, 0.12);
}

.banner-deco-a { width: 280rpx; height: 280rpx; right: -80rpx; top: -120rpx; }
.banner-deco-b { width: 160rpx; height: 160rpx; right: 120rpx; bottom: -90rpx; }

.banner-top {
    position: relative;
    display: flex;
    align-items: center;
    justify-content: space-between;
}

.brand { font-size: 36rpx; font-weight: 700; letter-spacing: 2rpx; }
.date { font-size: 22rpx; opacity: 0.85; }
.greeting { position: relative; margin-top: 34rpx; font-size: 34rpx; font-weight: 600; }
.system { position: relative; margin-top: 12rpx; font-size: 24rpx; opacity: 0.86; }

.stats {
    display: flex;
    gap: 16rpx;
    margin: 0 $gap $gap;
}

.stat-card {
    flex: 1;
    padding: 26rpx 12rpx 22rpx;
    text-align: center;
    background: $card-bg;
    border-radius: $radius;
    box-shadow: $shadow-card;
}

.stat-value { font-size: 44rpx; font-weight: 700; line-height: 52rpx; color: $brand; }
.stat-fail { color: $text-sub; }
.stat-label { margin-top: 8rpx; font-size: 24rpx; color: $text-main; }
.stat-hint { margin-top: 4rpx; font-size: 20rpx; color: $text-sub; }

.card {
    margin: 0 $gap $gap;
    padding: 28rpx;
    background: $card-bg;
    border-radius: $radius;
    box-shadow: $shadow-card;
}

.card-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding-bottom: 20rpx;
    border-bottom: 1rpx solid #f0f2f7;
}

.card-title {
    display: flex;
    align-items: center;
    font-size: 30rpx;
    font-weight: 600;
    color: $text-main;
}

.title-mark {
    width: 8rpx;
    height: 28rpx;
    margin-right: 14rpx;
    border-radius: 4rpx;
    background: $brand;
}

.card-more, .card-sub { font-size: 24rpx; color: $text-sub; }

.notice-list { padding-top: 4rpx; }

.notice-row {
    display: flex;
    align-items: center;
    min-height: 78rpx;
    border-bottom: 1rpx solid #f5f6fa;
}

.notice-row:last-child { border-bottom: none; }

.notice-dot {
    flex: none;
    width: 12rpx;
    height: 12rpx;
    margin-right: 16rpx;
    border-radius: 50%;
    background: #ff6b6b;
}

.dot-read { background: #d8dce6; }

.notice-text {
    flex: 1;
    overflow: hidden;
    font-size: 26rpx;
    color: $text-main;
    white-space: nowrap;
    text-overflow: ellipsis;
}

.notice-time { flex: none; margin-left: 16rpx; font-size: 22rpx; color: $text-sub; }

.empty-state { padding: 46rpx 0 40rpx; text-align: center; }

.empty-ring {
    width: 76rpx;
    height: 76rpx;
    margin: 0 auto 20rpx;
    border: 8rpx solid #e8ecff;
    border-top-color: $brand-light;
    border-radius: 50%;
}

.empty-title { font-size: 28rpx; color: $text-main; }
.empty-desc { margin-top: 10rpx; font-size: 22rpx; color: $text-sub; }

.quick-grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 18rpx;
    padding-top: 24rpx;
}

.quick-item {
    display: flex;
    align-items: center;
    padding: 24rpx 20rpx;
    border: 1rpx solid #f0f2f7;
    border-radius: $radius-sm;
    background: #fcfdff;
}

.quick-icon {
    flex: none;
    width: 72rpx;
    height: 72rpx;
    margin-right: 20rpx;
    border-radius: 18rpx;
    color: #fff;
    font-size: 32rpx;
    font-weight: 600;
    line-height: 72rpx;
    text-align: center;
}

.quick-name { font-size: 26rpx; color: $text-main; }

.page-foot { padding: 10rpx 0 20rpx; text-align: center; font-size: 22rpx; color: #aab1c0; }

.notice-dialog {
    width: 580rpx;
    max-width: 86vw;
    overflow: hidden;
    border-radius: $radius;
    background: #fff;
}

.dialog-title { padding: 32rpx 32rpx 20rpx; font-size: 32rpx; font-weight: 600; text-align: center; color: $text-main; }
.dialog-body { max-height: 50vh; padding: 0 32rpx; }
.dialog-content { font-size: 28rpx; line-height: 1.7; color: $text-main; white-space: pre-wrap; word-break: break-all; }
.dialog-time { margin: 24rpx 0 8rpx; font-size: 22rpx; color: $text-sub; }
.dialog-footer { padding: 20rpx 32rpx 32rpx; }

.dialog-btn {
    width: 100%;
    height: 76rpx;
    border: none;
    border-radius: 12rpx;
    background: $brand;
    color: #fff;
    font-size: 28rpx;
    line-height: 76rpx;
}
</style>
