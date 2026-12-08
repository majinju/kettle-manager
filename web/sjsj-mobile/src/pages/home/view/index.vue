<!-- 数据大师 · 业务页：系统名 + 横向分组胶囊 + 卡片网格 -->
<template>
    <base-container :custom-style="{ backgroundColor: '#f5f7fa' }">
        <view class="biz-page">
            <!-- 顶部系统切换入口 -->
            <view class="sys-bar" @tap="openSysPopup">
                <view class="sys-left">
                    <view class="sys-caption">当前系统</view>
                    <view class="sys-name">{{ systemName }}</view>
                </view>
                <view class="sys-switch">切换系统 ›</view>
            </view>

            <!-- 横向分组胶囊 -->
            <scroll-view v-if="groups.length > 0" class="tabs" scroll-x>
                <view class="tabs-inner">
                    <view v-for="(group, index) in groups" :key="index"
                        :class="active === index ? 'tab active' : 'tab'" @tap="switchGroup(index)">
                        {{ group.name }}
                    </view>
                </view>
            </scroll-view>

            <!-- 卡片网格 -->
            <view v-if="currentChildren.length > 0" class="grid">
                <view class="menu-card" v-for="(item, index) in currentChildren" :key="index" @tap="openMenu(item)">
                    <view class="card-icon" :style="iconStyle(item)">{{ glyph(item) }}</view>
                    <view class="card-name">{{ item.name }}</view>
                    <view class="card-arrow">›</view>
                </view>
            </view>
            <view v-else class="empty">
                <view class="empty-ring"></view>
                <view>暂无业务入口</view>
            </view>
        </view>

        <!-- 系统切换面板：复用「我的」页口径 -->
        <uni-popup ref="sysPopup" type="bottom" background-color="#f5f7fa">
            <view class="sys-popup">
                <view class="popup-title">选择系统</view>
                <scroll-view scroll-y class="popup-list">
                    <view class="popup-item" v-for="(item, index) in sysList" :key="index" @tap="checkedSys(item)">
                        <view>{{ item.mc }}</view>
                        <view class="popup-arrow">›</view>
                    </view>
                    <view v-if="sysList.length === 0" class="popup-empty">暂无其他系统</view>
                </scroll-view>
            </view>
        </uni-popup>
    </base-container>
</template>

<script setup lang="ts">
import { onLoad, onShow } from '@dcloudio/uni-app';
import { computed, ref, watch } from 'vue';
import { useUserStore } from '@/stores/modules/user';
import HomeModelImp from '../model/HomeModelImp';
import MyModelImp from '@/pages/my/model/MyModelImp';

const homeModel = new HomeModelImp();
const myModel = new MyModelImp();
const userStore = useUserStore();

const groups = ref<any[]>([]);
const active = ref(0);
const sysList = ref<any[]>([]);
const sysPopup = ref<any>(null);

const systemName = computed<string>(() => userStore.getCurrentSystemName || '数据世界');
const currentChildren = computed<any[]>(() => {
    const group = groups.value[active.value];
    return group && Array.isArray(group.children) ? group.children : [];
});

/** 定制演示入口：仅由菜单「数据世界 > 其他功能 > 移动端演示 > 字典管理」触发 */
const DEMO_MENU_DM = 'KFZFW_QTGN_MOBDEMO_ZDGL';

/** 图标兜底：优先显示后端 icon，其次取名称首字，保证不再出现绿色圆形大图标 */
const glyph = (item: any): string => {
    const name = String(item.name || '');
    return name ? name.substring(0, 1) : '业';
};

const iconStyle = (item: any): Record<string, string> => {
    const tones = [
        'linear-gradient(135deg,#415BFD,#6F86FF)',
        'linear-gradient(135deg,#12B8A6,#4BD3A0)',
        'linear-gradient(135deg,#F5A623,#FFC46B)',
        'linear-gradient(135deg,#8B5CF6,#B692F6)',
    ];
    const index = Math.abs(String(item.dm || item.name || '').length + String(item.name || '').length) % tones.length;
    return { background: tones[index] };
};

/** 分组胶囊切换只重绘卡片，不重复请求 */
const switchGroup = (index: number): void => {
    active.value = index;
};

/** 跳转逻辑沿用原首页：字典演示特判保留，其余按 dxdm || dm 打开数据对象页 */
const openMenu = (item: any): void => {
    if (!item || !item.dm) return;
    if (item.dm === DEMO_MENU_DM) {
        uni.navigateTo({ url: '/pages/zdgl/view/index' });
        return;
    }
    const dxdm = item.dxdm || item.dm;
    uni.navigateTo({ url: `/pages/sjdx/view/index?dm=${dxdm}&title=${item.name}&authCode=${item.dm}` });
};

const initSys = (): void => {
    homeModel.getGroups().then((result: any[]) => {
        groups.value = result;
        active.value = 0;
    }).catch(() => {
        groups.value = [];
    });
};

const loadSysList = (): void => {
    myModel.getSysList().then((result: any[]) => {
        sysList.value = (result || []).filter((item: any) => item.dm !== userStore.getCurrentSystemCode);
    }).catch(() => {
        sysList.value = [];
    });
};

const openSysPopup = (): void => {
    loadSysList();
    if (sysPopup.value) sysPopup.value.open('bottom');
};

const checkedSys = (item: any): void => {
    myModel.checkSys(item);
    if (sysPopup.value) sysPopup.value.close();
};

watch(() => userStore.getCurrentSystemCode, (newValue) => {
    if (newValue) {
        initSys();
        loadSysList();
    }
});

onLoad(() => { initSys(); });
onShow(() => { loadSysList(); });
</script>

<style lang="scss" scoped>
.biz-page {
    min-height: 100vh;
    padding-bottom: 160rpx;
    background: $page-bg;
    box-sizing: border-box;
}

.sys-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin: 24rpx $gap 0;
    padding: 30rpx 32rpx;
    border-radius: $radius;
    background: $brand-grad;
    box-shadow: 0 10rpx 26rpx rgba(65, 91, 253, 0.2);
    color: #fff;
}

.sys-caption { font-size: 22rpx; opacity: 0.85; }
.sys-name { margin-top: 8rpx; font-size: 36rpx; font-weight: 700; }
.sys-switch { padding: 12rpx 20rpx; border-radius: 999rpx; background: rgba(255, 255, 255, 0.2); font-size: 24rpx; }

.tabs {
    width: 100%;
    margin-top: $gap;
    white-space: nowrap;
}

.tabs-inner {
    display: inline-flex;
    gap: 16rpx;
    padding: 0 $gap;
}

.tab {
    padding: 14rpx 30rpx;
    border-radius: 999rpx;
    background: #fff;
    color: $text-sub;
    font-size: 26rpx;
    border: 1rpx solid #e8ebf3;
}

.tab.active {
    background: $brand;
    border-color: $brand;
    color: #fff;
    font-weight: 600;
    box-shadow: 0 6rpx 16rpx rgba(65, 91, 253, 0.2);
}

.grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 18rpx;
    padding: $gap;
}

.menu-card {
    position: relative;
    display: flex;
    align-items: center;
    min-height: 140rpx;
    padding: 22rpx 20rpx;
    border-radius: $radius;
    background: #fff;
    box-shadow: $shadow-card;
}

.card-icon {
    flex: none;
    width: 88rpx;
    height: 88rpx;
    margin-right: 18rpx;
    border-radius: 22rpx;
    color: #fff;
    font-size: 34rpx;
    font-weight: 600;
    line-height: 88rpx;
    text-align: center;
}

.card-name {
    flex: 1;
    font-size: 27rpx;
    color: $text-main;
    overflow: hidden;
    white-space: nowrap;
    text-overflow: ellipsis;
}

.card-arrow { color: #c3c9d6; font-size: 34rpx; }

.empty { padding: 120rpx 0; text-align: center; color: $text-sub; font-size: 26rpx; }
.empty-ring {
    width: 76rpx;
    height: 76rpx;
    margin: 0 auto 20rpx;
    border: 8rpx solid #e8ecff;
    border-top-color: $brand-light;
    border-radius: 50%;
}

.sys-popup { padding: 30rpx 24rpx 60rpx; background: #f5f7fa; border-radius: 28rpx 28rpx 0 0; }
.popup-title { padding: 0 12rpx 20rpx; font-size: 30rpx; font-weight: 600; color: $text-main; }
.popup-list { max-height: 50vh; }
.popup-item {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: 14rpx;
    padding: 26rpx 28rpx;
    border-radius: 12rpx;
    background: #fff;
    font-size: 28rpx;
    color: $text-main;
}
.popup-arrow { color: #c3c9d6; }
.popup-empty { padding: 60rpx 0; text-align: center; font-size: 26rpx; color: $text-sub; }
</style>
