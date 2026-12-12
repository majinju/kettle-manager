/*
 * 启动引导失败兜底页（/bootError）
 * 场景：429 熔断 / 网络异常导致启动引导请求（系统列表 / 菜单树）失败。
 * 目标：不白屏、不踢回登录，展示明确错误提示 + 重试按钮，重试成功后回到原目标页。
 */
import { defineComponent, ref } from "vue";
import { ElButton, ElMessage } from "element-plus";
import router from "@/router";
import { useRouterStore } from "@/store/modules/router";

export default defineComponent({
    name: "BootError",
    setup() {
        const routerStore = useRouterStore();
        const retrying = ref(false);

        /** 重新执行启动引导；成功后跳回进入兜底页前的目标路由 */
        const retry = async () => {
            retrying.value = true;
            try {
                await routerStore.setRouter(true);
                const target = sessionStorage.getItem('bootRedirect') || '/';
                sessionStorage.removeItem('bootRedirect');
                router.replace(target).finally(() => { retrying.value = false; });
            } catch (e) {
                retrying.value = false;
                ElMessage.error('服务器繁忙，请稍后重试');
            }
        };

        return () => (
            <div style={{
                height: '100vh',
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                justifyContent: 'center',
                backgroundColor: '#f5f7fa'
            }}>
                <div style={{ fontSize: '44px', color: '#F56C6C', marginBottom: '12px' }}>!</div>
                <div style={{ fontSize: '20px', fontWeight: 'bold', color: '#1f2740', marginBottom: '8px' }}>
                    页面加载失败
                </div>
                <div style={{ fontSize: '14px', color: '#7a8499', marginBottom: '24px' }}>
                    服务器繁忙或网络异常，系统初始化未完成，请稍后重试。
                </div>
                <ElButton type="primary" loading={retrying.value} onClick={retry}>
                    重试
                </ElButton>
            </div>
        )
    }
})
