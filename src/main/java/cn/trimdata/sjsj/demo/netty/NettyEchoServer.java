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

    /** 在线客户端连接集合 */
    private final CopyOnWriteArraySet<Channel> clients = new CopyOnWriteArraySet<>();
    /** 最近消息（收到的 + HTTP 推送的），仅内存保存，重启清空 */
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
        bossGroup = new NioEventLoopGroup(1);
        workerGroup = new NioEventLoopGroup();
        ServerBootstrap b = new ServerBootstrap()
                .group(bossGroup, workerGroup)
                .channel(NioServerSocketChannel.class)
                .option(ChannelOption.SO_BACKLOG, 64)
                .childOption(ChannelOption.SO_KEEPALIVE, true)
                .childHandler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        // 按行拆帧：解决 TCP 粘包/半包最经典的方案，与 LineBasedFrameDecoder 配合的
                        // StringDecoder 把字节流转成字符串，业务 handler 只需要处理 String
                        ch.pipeline().addLast(new LineBasedFrameDecoder(4096))
                                .addLast(new StringDecoder(CharsetUtil.UTF_8))
                                .addLast(new StringEncoder(CharsetUtil.UTF_8))
                                .addLast(new BroadcastHandler());
                    }
                });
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
        serverChannel.close().syncUninterruptibly();
        for (Channel ch : clients) {
            ch.close().syncUninterruptibly();
        }
        clients.clear();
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
     * HTTP 触发的推送：从业务线程直接调用 channel.writeAndFlush 是安全的，
     * netty 内部会把写操作调度到该 channel 绑定的 EventLoop 线程执行。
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

    /** 广播处理器：一个客户端上来的消息，转发给所有在线客户端 */
    private class BroadcastHandler extends SimpleChannelInboundHandler<String> {
        @Override
        public void channelActive(ChannelHandlerContext ctx) {
            clients.add(ctx.channel());
            log("[连接] " + ctx.channel().remoteAddress() + " 上线，当前在线 " + clients.size());
        }

        @Override
        protected void channelRead0(ChannelHandlerContext ctx, String msg) {
            log("[客户端] " + ctx.channel().remoteAddress() + " -> " + msg);
            for (Channel ch : clients) {
                if (ch.isActive()) {
                    ch.writeAndFlush("[广播] " + msg + System.lineSeparator());
                }
            }
        }

        @Override
        public void channelInactive(ChannelHandlerContext ctx) {
            clients.remove(ctx.channel());
            log("[连接] " + ctx.channel().remoteAddress() + " 下线，当前在线 " + clients.size());
        }

        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            log("[异常] " + ctx.channel().remoteAddress() + " : " + cause.getMessage());
            ctx.close();
        }
    }
}
