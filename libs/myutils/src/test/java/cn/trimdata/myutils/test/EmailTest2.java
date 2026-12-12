package cn.trimdata.myutils.test;

import cn.trimdata.myutils.FileUtil;
import jakarta.activation.DataHandler;
import jakarta.mail.*;
import jakarta.mail.internet.InternetAddress;
import jakarta.mail.internet.MimeBodyPart;
import jakarta.mail.internet.MimeMessage;
import jakarta.mail.internet.MimeMultipart;
import jakarta.mail.util.ByteArrayDataSource;

import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;

/**
 * 发邮件工具类
 */
public final class EmailTest2 {
    private static final String host = "smtp.exmail.qq.com";
    private static final String port = "465";
    /**
     * @param to 收件人
     * @param body 正文
     * @param subject 主题
     * @param filename 附件文件名
     * @param input 附件地址
     * @param user 发件人账号
     * @param password 发件人密码
     */
    /* 发送带附件的邮件 */
    public static boolean sendMail(String to, String body, String subject, String filename, InputStream input, String user, String password){
        try {
            final Properties props = new Properties();
            props.put("mail.smtp.auth", "true");
            // 发件人的账号
            props.put("mail.user", user);
            //发件人的密码
            props.put("mail.password", password);
            // 要连接的SMTP服务器
            props.put("mail.smtp.host", host);
            // 如果 connect()方法未明确指定一个，则要连接的SMTP服务器端口。默认为25
            props.put("mail.smtp.port", port);
            props.put("mail.smtp.ssl.enable", "true");
            // 使用ssl
            props.put("mail.smtp.ssl.socketFactory.class", "javax.net.ssl.SSLSocketFactory");
            props.put("mail.smtp.socketFactory.port", port);

            // 构建授权信息，用于进行SMTP进行身份验证
            Authenticator authenticator = new Authenticator() {
                @Override
                protected PasswordAuthentication getPasswordAuthentication() {
                    // 用户名、密码
                    String userName = props.getProperty("mail.user");
                    String password = props.getProperty("mail.password");
                    return new PasswordAuthentication(userName, password);
                }
            };
            // 使用环境属性和授权信息，创建邮件会话
            Session mailSession = Session.getInstance(props, authenticator);
            // 创建邮件消息
            MimeMessage message = new MimeMessage(mailSession);
            // 设置发件人
            String username = props.getProperty("mail.user");
            InternetAddress form = new InternetAddress(username);
            message.setFrom(form);

            // 设置收件人
            InternetAddress toAddress = new InternetAddress(to);
            message.setRecipient(Message.RecipientType.TO, toAddress);

            // 设置邮件标题
            message.setSubject(subject);
            BodyPart messageBodyPart = new MimeBodyPart();

            messageBodyPart.setText(body);
            BodyPart messageBodyPart1 = new MimeBodyPart();

            messageBodyPart1.setFileName(filename);
//            //设置附件
            messageBodyPart1.setDataHandler(new DataHandler(new ByteArrayDataSource(input,"application/octet-stream")));

            Multipart multipart = new MimeMultipart();

            multipart.addBodyPart(messageBodyPart);
            multipart.addBodyPart(messageBodyPart1);
            message.setContent(multipart);
            // 发送邮件
            Transport.send(message);
            return true;
        }catch (Exception e){
            e.printStackTrace();
        }finally {
            FileUtil.closeStream(input);
        }
        return false;
    }
    public static void main(String[] args) throws IOException {
        // 做测试用
        EmailTest2.sendMail("jinjuma@yeah.net","你好，这是一封带附件的测试邮件，验证码为13",
                "测试带附件邮件","123.json",EmailTest2.class.getResource("/test.json").openStream(),
                "cqctbx-sys@benma666.cn","ZXCqwe123.");
        System.out.println("发送带附件的邮件成功");
    }
}
