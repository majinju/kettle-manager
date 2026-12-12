package cn.trimdata.myutils.test;

import com.jcraft.jsch.ChannelExec;
import com.jcraft.jsch.JSch;
import com.jcraft.jsch.Session;
import org.junit.Test;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;

public class SshTest {
    @Test
    public void connTest(){
        // exec("111.229.217.7", "root", "wjr@179181", 22,
        //         "top -n 1 -b |  sed -e 's/ //g' | \n grep \"Cpu(s):\" | awk -F \",\" '{print $4}'\n" +
        //                 "top -n 1 -b |  sed -e 's/ //g' | \n grep \"Mem:\" | awk -F \",\" '{print $1}' \n" +
        //                 "top -n 1 -b |  sed -e 's/ //g' | \n grep \"Mem:\" | awk -F \",\" '{print $2}' \n" +
        //                 "df -m | awk 'NR == 1 {next} {print $5}' | awk '{sum += $1}END{print sum}' \n"
        // );
    }

    public static void exec(String host, String user, String psw, int port, String command) {
        String result = "";
        Session session = null;
        ChannelExec openChannel = null;
        try {
            JSch jsch = new JSch();
            session = jsch.getSession(user, host, port);
            java.util.Properties config = new java.util.Properties();
            config.put("StrictHostKeyChecking", "no");
            session.setConfig(config);
            session.setPassword(psw);
            session.connect();
            openChannel = (ChannelExec) session.openChannel("exec");
            openChannel.setCommand(command);
            int exitStatus = openChannel.getExitStatus();
            // System.out.println(exitStatus);
            openChannel.connect();
            InputStream in = openChannel.getInputStream();
            BufferedReader reader = new BufferedReader(new InputStreamReader(in));
            String buf = null;
            while ((buf = reader.readLine()) != null) {
                result += new String(buf.getBytes("gbk"), "UTF-8") + ",";
            }
            String[] temp = result.split(",");
            System.out.println("服务器状态" + result);
            double tempTotal = Integer.parseInt(temp[1].replace("KiBMem:", "").replace("total", "").trim());
            double tempFree = Integer.parseInt(temp[2].replace("free", "").trim());
            int cpu = (int) (100.0 - Double.parseDouble(temp[0].replace("id", "")));
            int nc = (int) ((tempTotal - tempFree) / tempTotal * 100);
            String yp = temp[3];
            System.out.println("CPU使用率" + cpu + "%" + "  \r\n" + "内存使用率" + nc + "%" + "  \r\n" + "硬盘使用率" + yp + "%" + "  \r\n");
            if (openChannel != null && !openChannel.isClosed()) {
                openChannel.disconnect();
            }
            if (session != null && session.isConnected()) {
                session.disconnect();
            }
        } catch (Exception e) {
            System.out.println("测试ssh连接获取服务器状态--:Error");
            e.printStackTrace();
        }
    }
}
