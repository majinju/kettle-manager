/*
 * @Date: 2022-12-06 10:13:22
 * @LastEditTime: 2022-12-16 17:27:35
 * @Description: 
 */
import { setupStore } from '@/stores';
import { createSSRApp } from "vue";
import App from "./App.vue";
export function createApp() {
  const app = createSSRApp(App);
  setupStore(app);
  return {
    app,
  };
}
