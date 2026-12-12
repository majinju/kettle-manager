<!--
 * 字典管理 · 前端定制演示
 * 后端 100% 复用 /sjsj-ht/default 的 zdTree / zdList / zdObj / zdSearch，
 * 前端完全定制：类别横向切换 + 字典项卡片 + 本地检索 + 扩展信息展开。
-->
<template>
    <base-container>
        <view class="zd-page">
            <view class="hero">
                <view class="hero-title">字典管理</view>
                <view class="hero-sub">前端定制演示 · 后端接口复用</view>
                <view class="hero-stat">
                    <view class="stat">
                        <text class="stat-num">{{ categories.length }}</text>
                        <text class="stat-label">字典类别</text>
                    </view>
                    <view class="stat-line"></view>
                    <view class="stat">
                        <text class="stat-num">{{ filteredItems.length }}</text>
                        <text class="stat-label">当前字典项</text>
                    </view>
                    <view class="stat-line"></view>
                    <view class="stat">
                        <text class="stat-num">{{ allItems.length }}</text>
                        <text class="stat-label">已加载项</text>
                    </view>
                </view>
            </view>

            <view class="section">
                <view class="section-head">
                    <text class="section-title">字典类别</text>
                    <text class="section-tip">横向滑动选择</text>
                </view>
                <scroll-view v-if="categories.length > 0" scroll-x="true" class="cat-scroll">
                    <view class="cat-row">
                        <view v-for="(cat, idx) in categories" :key="cat.dm || idx"
                            :class="['cat-chip', currentDm === cat.dm ? 'cat-active' : '']"
                            @tap="selectCategory(cat)">
                            <text class="cat-name">{{ shortName(cat.mc) }}</text>
                            <text class="cat-code">{{ cat.dm }}</text>
                        </view>
                    </view>
                </scroll-view>
                <view v-else class="empty-mini">字典类别加载中…</view>
            </view>

            <view class="section">
                <view class="section-head">
                    <text class="section-title">字典项</text>
                    <text class="section-tip">{{ currentName }}</text>
                </view>
                <view class="search-bar">
                    <text class="search-icon">⌕</text>
                    <input class="search-input" v-model="keyword" placeholder="搜索编码 / 名称 / 索引"
                        placeholder-class="search-ph" confirm-type="search" />
                    <text v-if="keyword" class="search-clear" @tap="keyword = ''">×</text>
                </view>

                <view v-if="loading" class="empty-mini">字典项加载中…</view>
                <view v-else-if="filteredItems.length === 0" class="empty-mini">
                    {{ keyword ? '没有匹配的字典项' : '该字典暂无数据' }}
                </view>
                <view v-else class="item-list">
                    <view v-for="(item, idx) in filteredItems" :key="item.dm || idx" class="item-card"
                        @tap="toggleExpand(item)">
                        <view class="item-top">
                            <view class="item-code">{{ item.dm }}</view>
                            <view class="item-name">{{ item.mc || item.dm }}</view>
                            <view class="item-order">{{ item.px == null ? '-' : item.px }}</view>
                        </view>
                        <view v-if="item.searchKey" class="item-key">索引：{{ item.searchKey }}</view>
                        <view v-if="expanded[item.dm]" class="item-extra">
                            <view class="extra-label">扩展信息 kzxx</view>
                            <view class="extra-value">{{ item.kzxx || '{}' }}</view>
                            <view class="extra-actions">
                                <text class="action" @tap.stop="copy(item.dm)">复制编码</text>
                                <text class="action" @tap.stop="copy(item.mc || '')">复制名称</text>
                            </view>
                        </view>
                    </view>
                </view>
            </view>

            <view class="foot-note">数据来自统一入口 sys.cllx=zdTree / zdList，未新增任何后端接口</view>
        </view>
    </base-container>
</template>

<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { onLoad, onPullDownRefresh } from '@dcloudio/uni-app'
import { getDictList, getDictTree } from '@/utils/net'

const categories = ref<any[]>([])
const currentDm = ref('')
const allItems = ref<any[]>([])
const keyword = ref('')
const loading = ref(false)
const expanded = reactive<Record<string, boolean>>({})

const currentName = computed(() => {
    const cat = categories.value.find(c => c.dm === currentDm.value)
    return cat ? cat.mc : ''
})

const filteredItems = computed(() => {
    const kw = keyword.value.trim().toLowerCase()
    const list = allItems.value.slice().sort((a, b) => Number(a.px || 0) - Number(b.px || 0))
    if (!kw) return list
    return list.filter((item: any) => {
        return [item.dm, item.mc, item.searchKey].some(v => String(v || '').toLowerCase().indexOf(kw) >= 0)
    })
})

const shortName = (mc: string) => {
    if (!mc) return ''
    const parts = String(mc).split('-')
    return parts.length > 2 ? parts.slice(2).join('-') : mc
}

const toggleExpand = (item: any) => {
    expanded[item.dm] = !expanded[item.dm]
}

const copy = (text: string) => {
    if (!text) return
    uni.setClipboardData({ data: String(text) })
}

const loadCategories = async () => {
    try {
        const res: any = await getDictTree({ zdlb: 'SYS_COMMON_ZDLB' })
        const data = res?.data?.data
        if (!res?.data?.status) throw new Error(res?.data?.msg || '加载类别失败')
        categories.value = Array.isArray(data) ? data : (data?.list || [])
        if (categories.value.length > 0 && !currentDm.value) {
            const preferred = categories.value.find(c => c.dm === 'SYS_COMMON_LJPD') || categories.value[0]
            selectCategory(preferred)
        }
    } catch (e: any) {
        uni.showToast({ icon: 'none', title: '字典类别加载失败：' + (e?.message || e) })
    }
}

const selectCategory = async (cat: any) => {
    if (!cat || !cat.dm || cat.dm === currentDm.value) return
    currentDm.value = cat.dm
    keyword.value = ''
    loading.value = true
    try {
        const res: any = await getDictList({ zdlb: cat.dm })
        if (!res?.data?.status) throw new Error(res?.data?.msg || '加载字典项失败')
        const data = res?.data?.data || {}
        allItems.value = Array.isArray(data)
            ? data
            : Object.keys(data).map(k => ({ dm: k, ...(data[k] || {}) }))
    } catch (e: any) {
        allItems.value = []
        uni.showToast({ icon: 'none', title: '字典项加载失败：' + (e?.message || e) })
    } finally {
        loading.value = false
    }
}

onLoad(() => {
    loadCategories()
})

onPullDownRefresh(() => {
    currentDm.value = ''
    allItems.value = []
    loadCategories().then(() => uni.stopPullDownRefresh())
})
</script>

<style lang="scss" scoped>
.zd-page {
    padding: 24rpx 24rpx 60rpx;
    background: #f5f7fa;
    min-height: 100vh;
}

.hero {
    border-radius: 20rpx;
    padding: 32rpx 28rpx 24rpx;
    color: #fff;
    background: linear-gradient(135deg, #415bfd 0%, #6f86ff 100%);
    box-shadow: 0 8rpx 24rpx rgba(65, 91, 253, 0.18);
}

.hero-title {
    font-size: 40rpx;
    font-weight: 600;
    letter-spacing: 2rpx;
}

.hero-sub {
    margin-top: 8rpx;
    font-size: 24rpx;
    opacity: 0.85;
}

.hero-stat {
    display: flex;
    align-items: center;
    margin-top: 28rpx;
}

.stat {
    flex: 1;
    display: flex;
    flex-direction: column;
    align-items: center;
}

.stat-num {
    font-size: 34rpx;
    font-weight: 600;
}

.stat-label {
    margin-top: 4rpx;
    font-size: 22rpx;
    opacity: 0.8;
}

.stat-line {
    width: 1rpx;
    height: 44rpx;
    background: rgba(255, 255, 255, 0.3);
}

.section {
    margin-top: 24rpx;
}

.section-head {
    display: flex;
    align-items: baseline;
    justify-content: space-between;
    padding: 0 4rpx 16rpx;
}

.section-title {
    font-size: 30rpx;
    font-weight: 600;
    color: #1f2329;
}

.section-tip {
    max-width: 60%;
    font-size: 22rpx;
    color: #8a9099;
    overflow: hidden;
    white-space: nowrap;
    text-overflow: ellipsis;
}

.cat-scroll {
    width: 100%;
    white-space: nowrap;
}

.cat-row {
    display: inline-flex;
    gap: 16rpx;
    padding: 2rpx 4rpx 8rpx;
}

.cat-chip {
    display: inline-flex;
    flex-direction: column;
    align-items: flex-start;
    min-width: 180rpx;
    padding: 18rpx 20rpx;
    border-radius: 14rpx;
    background: #fff;
    border: 1rpx solid #e6e9ef;
}

.cat-active {
    background: #eef1ff;
    border-color: #415bfd;
}

.cat-name {
    font-size: 26rpx;
    color: #1f2329;
    font-weight: 500;
}

.cat-active .cat-name {
    color: #415bfd;
}

.cat-code {
    margin-top: 6rpx;
    font-size: 20rpx;
    color: #9aa0aa;
}

.search-bar {
    display: flex;
    align-items: center;
    height: 76rpx;
    padding: 0 20rpx;
    border-radius: 14rpx;
    background: #fff;
    border: 1rpx solid #e6e9ef;
}

.search-icon {
    font-size: 34rpx;
    color: #9aa0aa;
    margin-right: 12rpx;
}

.search-input {
    flex: 1;
    font-size: 26rpx;
    color: #1f2329;
}

.search-ph {
    color: #b4b9c2;
}

.search-clear {
    padding: 0 8rpx;
    font-size: 32rpx;
    color: #9aa0aa;
}

.item-list {
    margin-top: 20rpx;
}

.item-card {
    background: #fff;
    border: 1rpx solid #e6e9ef;
    border-radius: 14rpx;
    padding: 20rpx;
    margin-bottom: 16rpx;
}

.item-top {
    display: flex;
    align-items: center;
}

.item-code {
    font-family: monospace;
    font-size: 24rpx;
    color: #415bfd;
    background: #eef1ff;
    border-radius: 8rpx;
    padding: 6rpx 12rpx;
    max-width: 44%;
    overflow: hidden;
    white-space: nowrap;
    text-overflow: ellipsis;
}

.item-name {
    flex: 1;
    margin-left: 16rpx;
    font-size: 28rpx;
    color: #1f2329;
    font-weight: 500;
    overflow: hidden;
    white-space: nowrap;
    text-overflow: ellipsis;
}

.item-order {
    font-size: 22rpx;
    color: #9aa0aa;
    margin-left: 12rpx;
}

.item-key {
    margin-top: 12rpx;
    font-size: 22rpx;
    color: #8a9099;
    word-break: break-all;
}

.item-extra {
    margin-top: 16rpx;
    padding-top: 16rpx;
    border-top: 1rpx dashed #e6e9ef;
}

.extra-label {
    font-size: 22rpx;
    color: #8a9099;
}

.extra-value {
    margin-top: 8rpx;
    font-size: 22rpx;
    color: #4e535c;
    background: #f7f8fa;
    border-radius: 8rpx;
    padding: 12rpx;
    word-break: break-all;
    white-space: pre-wrap;
}

.extra-actions {
    display: flex;
    gap: 32rpx;
    margin-top: 14rpx;
}

.action {
    font-size: 24rpx;
    color: #415bfd;
}

.empty-mini {
    padding: 40rpx 0;
    text-align: center;
    color: #9aa0aa;
    font-size: 24rpx;
}

.foot-note {
    margin-top: 32rpx;
    text-align: center;
    font-size: 20rpx;
    color: #b4b9c2;
}
</style>
