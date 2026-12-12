import { defineConfig, loadEnv } from 'vite'
import vue from '@vitejs/plugin-vue'
import vueJsx from '@vitejs/plugin-vue-jsx'
import viteCompression from 'vite-plugin-compression'
// import Components from 'unplugin-vue-components/vite'
// import Pages from 'vite-plugin-pages';
const path = require('path')
function resolve(dir) {
  //__dirname 变量 是以文件所处的路径为值
  return path.join(__dirname, dir)
}
// https://vitejs.dev/config/
export default defineConfig(({ command, mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  return {
    base: "./",
    runtimeCompiler: true,
    plugins: [
      vue(),
      vueJsx(),
      viteCompression({
        threshold: 1024000
      })
      // Components({ dirs: ['src/views/components'], extensions: ['tsx'], include: [/\.tsx$/, /\.tsx\?tsx/], }),
      // Pages({
      //   dirs: 'src/views/components',
      //   extensions: ['tsx']
      // })
    ],
    define: {
      'process.env': env.APP_ENV
    },
    resolve: {
      alias: {
        '@': resolve('src'),
        'assets': resolve('src/assets'),
        'components': resolve('src/components'),
        'public': resolve('public'),
        'vue': "vue/dist/vue.esm-bundler.js"
      }
    },
    build: {
      // 指定输出路径(相对与根目录)
      outDir: "dist",
      // 指定生成静态资源的存放路径(相对outdir)
      assetsDir: "static",
      //是否开启调试
      sourcemap: false,
      minify: 'terser',
      chunkSizeWarningLimit: 500,
      target: 'es2015',
      cssTarget: 'chrome80',
      terserOptions: {
        compress: {
          //生产环境时移除console
          drop_console: true,
          drop_debugger: true
        }
      },
      rollupOptions: {
        output: {
          // 不再按包名手动分包：
          // 原实现把每个 node_modules 顶层包拆成独立 chunk，vue 与 @kangc/v-md-editor 之间
          // 会形成 chunk 级循环依赖，运行时表现为
          // "Cannot read properties of undefined (reading 'reactive')" 导致白屏。
          // 交给 Rollup 自动分包，正确性优先；需要优化体积时再按业务模块（src 目录）拆分。
          chunkFileNames: (chunkInfo) => {
            // 取模块所在目录名作为分包目录。
            // 原实现用 split('/')，在 Windows 下路径是反斜杠，会取到 "F:" 导致产物落到 dist/F:/... 目录
            const fileName = chunkInfo.facadeModuleId
              ? path.basename(path.dirname(chunkInfo.facadeModuleId))
              : '[name]';
            return `js/${fileName}/[name].[hash].js`;
          }
        }
      }
    },
    // build: {
    //   // 指定输出路径(相对与根目录)
    //   outDir: "sjsj2",
    //   // 指定生成静态资源的存放路径(相对outdir)
    //   assetsDir: "static",
    //   sourcemap: true,
    // },
    //部署的根路径
    // publicDir: './',
    server: {
      port: 9002,
      host: '0.0.0.0',
      open: true,
      watch: {
        ignored: ['node_modules'],
      },
      proxy: {
        [env.VITE_APP_API_BASE_ROOT]: {
          ws: true,
          target: env.VITE_APP_API_BASE_HOST,
          changeOrigin: true,
        },
        "/wjmrzt": {
          ws: true,
          target: "http://localhost:2010",
          changeOrigin: true,
        }
      }
    }
  }
})
