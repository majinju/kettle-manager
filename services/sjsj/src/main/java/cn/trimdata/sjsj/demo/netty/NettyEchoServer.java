package cn.trimdata.sjsj.demo.netty;

import io.netty.bootstrap.ServerBootstrap;
import io.netty.channel.Channel;
import io.netty.channel.ChannelHandlerContext;
import io.netty.channel.ChannelInitializer;
import io.netty.channel.ChannelOption;
import io.netty.channel.EventLoopGroup;
import io.netty.channel.SimpleChannelInboundHandler;
import io.netty.channel.nio.NioEventLoopGroup;
import io.netty.channel.socket.SocketChannel;
import io.netty.channel.socket.nio.NioServerSocketChannel;
import io.netty.handler.codec.LineBasedFrameDecoder;
import io.netty.handler.codec.string.StringDecoder;
import io.netty.handler.codec.string.StringEncoder;
import io.netty.util.CharsetUtil;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.Socket;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArraySet;

/**
 * Netty TCP 广播服务端 demo（echo/聊天室混合模型）：
 * - 客户端连上后发的每一行文本，会广播给当前所有在线客户端（含发送者自己）；
 * - HTTP 接口（NettyDemoController /echo/send）也能向所有在线客户端推送消息，
 *   演示「业务线程 → netty 事件循环」的线程边界跨越方式；
 * - 所有收发消息保留在内存环形列表中，供 demo 页面轮询展示。
 *
 * 这类模型是：设备采集上报、IM 群聊、行情推送、IoT 接入网关的最小骨架。
 */
public class NettyEchoServer {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    /** 单例：demo 场景一个实例足够 */
    private static volatile NettyEchoServer instance;

    private EventLoopGroup bossGroup;
    private EventLoopGroup workerGroup;
    private volatile Channel serverChannel;
    private int port;

    /**
     * 在线客户端连接集合。
     * 用 CopyOnWriteArraySet：多个 EventLoop 线程会并发上线/下线写它，广播时又要遍历它
     * —— 写时复制让遍历无锁、不会抛 ConcurrentModificationException，代价是每次写都
     * 复制整个数组，适合「连接数不大、写少读多」的场景。
     */
    private final CopyOnWriteArraySet<Channel> clients = new CopyOnWriteArraySet<>();
    /**
     * 最近消息（收到的 + HTTP 推送的），仅内存保存，重启清空。
     * 写入方既有 netty EventLoop 线程（客户端收发），又有 tomcat HTTP 线程（/echo/send
     * 接口），跨线程共享所以必须用 synchronizedList 包装。
     */
    private final List<Map<String, Object>> messages = Collections.synchronizedList(new ArrayList<>());

    public static NettyEchoServer getInstance() {
        if (instance == null) {
            synchronized (NettyEchoServer.class) {
                if (instance == null) {
                    instance = new NettyEchoServer();
                }
            }
        }
        return instance;
    }

    public synchronized Map<String, Object> start(int port) throws InterruptedException {
        Map<String, Object> result = new LinkedHashMap<>();
        if (isRunning()) {
            result.put("status", "already-running");
            result.put("port", this.port);
            return result;
        }
        // ==================== Netty 服务端启动核心配置（重点理解）====================
        //
        // 【Reactor 主从线程模型】netty 用两组线程把「accept 新连接」和「处理读写」分开：
        // - bossGroup（主 reactor，这里 1 个线程）：只负责 accept 新连接。accept 是极轻量的
        //   操作，多线程反而增加竞争，所以 1 个足够；
        // - workerGroup（从 reactor）：负责所有已建立连接的读写事件。不传参数 = 默认线程数
        //   = CPU 核数 × 2。每个 EventLoop（单线程）持有一个 Selector 管理一批 channel，
        //   且同一个 channel 的事件永远由同一个线程串行处理 —— 这就是 netty「handler
        //   不用加锁」的底气。
        // 考点：Q1 线程模型、Q5 EventLoop 与 Channel 关系；Q9（Spring Cloud Gateway /
        // WebFlux 底层 reactor-netty 用的就是这套模型）
        bossGroup = new NioEventLoopGroup(1);
        workerGroup = new NioEventLoopGroup();
        // ServerBootstrap：服务端启动辅助类（建造者模式），链式配置各项参数
        ServerBootstrap b = new ServerBootstrap()
                // 挂载主从两组线程
                .group(bossGroup, workerGroup)
                // 指定服务端通道实现：NioServerSocketChannel = JDK NIO Selector 版的
                // ServerSocketChannel 封装（Linux 下可换 EpollServerSocketChannel 提升性能）
                .channel(NioServerSocketChannel.class)
                // option() 配置的是「服务端监听 channel（ServerSocket）」的参数：
                // SO_BACKLOG = 内核里「已完成三次握手、还没被 accept」的连接队列长度，
                // 瞬时高并发连接时太小会导致客户端连接被拒
                .option(ChannelOption.SO_BACKLOG, 64)
                // childOption() 配置的是「每条客户端连接 channel（Socket）」的参数：
                // SO_KEEPALIVE = 开启 TCP 层保活探测，让内核帮忙发现长时间空闲的死连接
                .childOption(ChannelOption.SO_KEEPALIVE, true)
                // childHandler：每 accept 出一条新连接，都用这个初始化器装配它的 handler 链。
                // ChannelInitializer 本身也是 handler，initChannel 执行完会把自己从 pipeline
                // 移除，只留下下面注册的真正编解码器和业务 handler
                .childHandler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        // pipeline（流水线）是 netty 的核心：入站事件从头流向尾，出站事件
                        // 从尾流向头，每个 handler 只干一件事（责任链模式）。
                        //
                        // TCP 是流式协议、没有消息边界：一次 read 可能读到多条消息粘在一起
                        // （粘包），也可能只读到半条（半包），所以第一步必须「拆帧」。
                        // 考点 Q2 四种方案 = 定长 / 分隔符 / 长度字段 / 自定义解码：
                        // 这里 LineBasedFrameDecoder 是「分隔符」方案；MQTT demo 里的
                        // MqttDecoder 属于「自定义解码」方案（长度字段在协议头里）；
                        // 1. LineBasedFrameDecoder：按 \n 拆出完整一行，单行超 4096 字节断开；
                        // 2. StringDecoder（入站）：把拆出的 ByteBuf 解码成 String；
                        // 3. StringEncoder（出站）：把业务写的 String 编码回字节流；
                        // 4. BroadcastHandler：业务 handler，只面对 String，完全不碰字节。
                        ch.pipeline().addLast(new LineBasedFrameDecoder(4096))
                                .addLast(new StringDecoder(CharsetUtil.UTF_8))
                                .addLast(new StringEncoder(CharsetUtil.UTF_8))
                                .addLast(new BroadcastHandler());
                    }
                });
        // bind() 只是异步提交绑定请求，sync() 阻塞当前线程直到绑定完成
        // （端口被占用会在这里抛异常；生产代码也可以改成 addListener 回调式）
        serverChannel = b.bind(port).sync().channel();
        this.port = port;
        result.put("status", "started");
        result.put("port", port);
        result.put("tip", "可用 telnet/mc 连接 " + port + " 端口，输入任意文字回车体验广播");
        log("netty echo 服务端已启动，端口 " + port);
        return result;
    }

    public synchronized Map<String, Object> stop() {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!isRunning()) {
            result.put("status", "not-running");
            return result;
        }
        // 先关监听端口（不再接受新连接）。close() 是异步的，syncUninterruptibly() 等它完成，
        // 与 sync() 的区别是被中断时不抛 InterruptedException
        serverChannel.close().syncUninterruptibly();
        // 再逐个断开所有在线客户端
        for (Channel ch : clients) {
            ch.close().syncUninterruptibly();
        }
        clients.clear();
        // 优雅关闭线程组：停止接收新任务 → 等待在跑的任务收尾（默认最长约 2 秒）→ 释放线程与 Selector
        bossGroup.shutdownGracefully();
        workerGroup.shutdownGracefully();
        bossGroup = null;
        workerGroup = null;
        serverChannel = null;
        result.put("status", "stopped");
        log("netty echo 服务端已停止");
        return result;
    }

    public boolean isRunning() {
        return serverChannel != null && serverChannel.isActive();
    }

    public int getClientCount() {
        return clients.size();
    }

    /**
     * HTTP 触发的推送（tomcat 业务线程 → netty EventLoop 线程的跨线程写）——考点 Q8：
     * 从任意线程直接调用 channel.writeAndFlush 都是安全的——写操作会被封装成任务，
     * 由 netty 调度到该 channel 绑定的 EventLoop 线程真正执行，这体现了 netty
     * 「一个 channel 永远只被一个线程操作」的串行无锁设计。
     * 写出的 String 会流经 pipeline 里的 StringEncoder 编码成字节再发出。
     */
    public int send(String msg) {
        log("[HTTP推送] " + msg);
        int count = 0;
        for (Channel ch : clients) {
            if (ch.isActive()) {
                ch.writeAndFlush(msg + System.lineSeparator());
                count++;
            }
        }
        return count;
    }

    /**
     * 内置模拟客户端：从应用内部对 127.0.0.1:port 发起真实 TCP 连接（loopback），
     * 模拟外部 telnet 客户端的完整生命周期 —— 容器端口未映射时，页面也能覆盖
     * 全部服务端代码路径（此前只能 telnet 手工触发）。
     * 场景 scene：
     * - say      正常客户端：连上 → 发一行 → 收广播 → 主动断开
     *            覆盖 channelActive / channelRead0 / 广播转发 / channelInactive
     * - oversize 异常客户端：发一行 5000 字节（超过拆帧上限 4096）→ 服务端
     *            LineBasedFrameDecoder 抛 TooLongFrameException → exceptionCaught
     *            兜底关闭连接 → 本客户端读到 EOF（异常链路闭环）
     * 注意：这里用原生 java.net.Socket 而不是 netty——正好演示「netty 服务端
     * 能服务任何 TCP 客户端，协议由服务端 pipeline 决定」。异步执行，
     * 过程滚动到 messages 列表，页面「消息列表」轮询可见。
     */
    public Map<String, Object> simulateClient(String scene) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!isRunning()) {
            result.put("error", "echo 服务端未启动，请先启动");
            return result;
        }
        boolean oversize = "oversize".equals(scene);
        int port = this.port;
        Thread t = new Thread(() -> {
            log("[模拟客户端] 场景=" + (oversize ? "oversize(超长行)" : "say(正常收发)")
                    + " 开始连接 127.0.0.1:" + port);
            try (Socket socket = new Socket("127.0.0.1", port)) {
                socket.setSoTimeout(5000);
                String line = oversize ? new String(new char[5000]).replace('\0', 'x') : "你好，我是模拟客户端";
                socket.getOutputStream().write(line.getBytes(CharsetUtil.UTF_8));
                socket.getOutputStream().write('\n');
                socket.getOutputStream().flush();
                log("[模拟客户端] 已发送一行" + (oversize ? "（5000 字节，超拆帧上限 4096）" : "（正常长度）"));
                BufferedReader reader = new BufferedReader(new InputStreamReader(socket.getInputStream(), CharsetUtil.UTF_8));
                String reply = reader.readLine();
                log("[模拟客户端] 收到: " + (reply == null ? "EOF（服务端关闭了连接）" : reply));
                if (!oversize) {
                    log("[模拟客户端] 主动断开 → 触发服务端 channelInactive 下线清理");
                }
            } catch (Exception e) {
                // oversize 场景预期走到这里：服务端 exceptionCaught 关闭连接 → 本端读抛异常
                log("[模拟客户端] 连接异常: " + e.getMessage()
                        + (oversize ? "（预期行为：服务端拆帧异常兜底后关闭连接）" : ""));
            }
        }, "netty-demo-simulate");
        t.setDaemon(true);
        t.start();
        result.put("scene", oversize ? "oversize" : "say");
        result.put("tip", "已发起 loopback 连接，2~3 秒后点「消息列表」查看全过程");
        return result;
    }

    public List<Map<String, Object>> getMessages() {
        synchronized (messages) {
            return new ArrayList<>(messages);
        }
    }

    private void log(String text) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("time", LocalDateTime.now().format(FMT));
        item.put("text", text);
        messages.add(item);
        while (messages.size() > 50) {
            messages.remove(0);
        }
    }

    /**
     * 广播处理器：一个客户端上来的消息，转发给所有在线客户端。
     *
     * 继承 SimpleChannelInboundHandler&lt;String&gt; 的两个要点：
     * - 泛型 String 表示只处理「前面解码器产出」的字符串消息，类型不匹配的入站事件
     *   会自动透传给下一个 handler；
     * - channelRead0 返回后框架自动释放消息（ByteBuf 引用计数），无需手动管理内存。
     *
     * 所有回调都运行在该连接绑定的 EventLoop 线程上（netty 保证同一连接串行），
     * 因此这里不要写耗时代码，否则会拖慢同一 EventLoop 上所有连接的读写；
     * 耗时逻辑应丢到业务线程池（考点 Q1 的经典事故题：阻塞 EventLoop 导致
     * 同一线程上所有 Channel 卡死）。
     *
     * 【页面测不到的路径，手动验证】页面只能覆盖「启动/停止/HTTP推送/消息列表」：
     * - channelInactive（下线清理）：telnet 连上后直接关闭窗口触发；
     * - exceptionCaught（异常兜底）：粘贴一行超过 4096 字节的文本，LineBasedFrameDecoder
     *   抛 TooLongFrameException 走到这里并关闭连接（面试可讲：拆帧器管异常，
     *   业务 handler 管兜底）；
     * - Q5 多连接串行：开两个 telnet 各发一行，两边都能收到广播。
     */
    private class BroadcastHandler extends SimpleChannelInboundHandler<String> {
        /**
         * 入站生命周期回调：TCP 三次握手完成后触发，把 channel 登记进在线集合，
         * 之后 send()/广播才能找到它。
         */
        @Override
        public void channelActive(ChannelHandlerContext ctx) {
            clients.add(ctx.channel());
            log("[连接] " + ctx.channel().remoteAddress() + " 上线，当前在线 " + clients.size());
        }

        /**
         * 每收到一条完整消息（LineBasedFrameDecoder + StringDecoder 拆好的一行）回调一次。
         * 遍历在线集合逐个 writeAndFlush：向其他 channel 写是跨 EventLoop 的，
         * netty 内部会自动调度到目标线程，无需手动切线程。
         */
        @Override
        protected void channelRead0(ChannelHandlerContext ctx, String msg) {
            log("[客户端] " + ctx.channel().remoteAddress() + " -> " + msg);
            for (Channel ch : clients) {
                if (ch.isActive()) {
                    ch.writeAndFlush("[广播] " + msg + System.lineSeparator());
                }
            }
        }

        /** 连接断开时必须移除登记，否则广播会持续往死连接写消息（资源泄漏） */
        @Override
        public void channelInactive(ChannelHandlerContext ctx) {
            clients.remove(ctx.channel());
            log("[连接] " + ctx.channel().remoteAddress() + " 下线，当前在线 " + clients.size());
        }

        /** pipeline 上任何 handler 抛出的异常最终都会落到这里；demo 直接关闭连接兜底 */
        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            log("[异常] " + ctx.channel().remoteAddress() + " : " + cause.getMessage());
            ctx.close();
        }
    }
}
