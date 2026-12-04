import { defineConfig, loadEnv } from 'vite'
import uni from "@dcloudio/vite-plugin-uni";

const path = require('path')
function resolve(dir) {
  //__dirname 变量 是以文件所处的路径为值
  return path.join(__dirname, dir)
}

export default defineConfig(({ command, mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const apiTarget = env.VITE_APP_API_BASE_HOST || 'http://192.168.1.25:8096'
  return {
    base: "./",
    plugins: [uni()],
    resolve: {
      alias: {
        '@': resolve('src'),
        'assets': resolve('src/assets'),
        'components': resolve('src/components'),
        'public': resolve('public')
      }
    },
    server: {
      port: 3000,
      open: true,
      watch: {
        ignored: ['node_modules'],
      },
      proxy: {
        ["/sjsj-ht"]: {
          ws: true,
          target: apiTarget,
          changeOrigin: true,
        }
      }
    }
  }
})
