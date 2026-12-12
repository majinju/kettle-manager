/**
 * Project Name:myutils
 * Date:2017年6月4日
 * Copyright (c) 2017, jingma All Rights Reserved.
 */

package cn.trimdata.myutils.test;

import org.apache.commons.cli.*;
import org.junit.Test;

/**
 * <br/>
 * date: 2017年6月4日 <br/>
 *
 * @author jingma
 * @version
 */
public class CommonsCliTest {
    private static final Options OPTIONS = new Options();
    // 配置Options
    static {
        // 设置每个Option
        Option city = Option.builder("c")
                .desc("要查询的城市名称").longOpt("city").argName("city").required().hasArg().build();
        Option day = Option.builder("d")
                .desc("要查询的日期: 0表示当天，1表示第二天, 2表示第三天，依次类推").argName("day").build();
        Option help = Option.builder("h")
                .desc("显示帮助信息").longOpt("help").build();
        OPTIONS.addOption(city);
        OPTIONS.addOption(day);
        OPTIONS.addOption(help);
    }

    public static void main(String[] args) throws ParseException {
        // 解析
        // 1.3.1中已经弃用针对不同格式入参对应的解析器
        // CommandLineParser parser = new PosixParser();
        CommandLineParser parser = new DefaultParser();
        CommandLine cmd = null;
        try {
            cmd = parser.parse(OPTIONS, args, false);
            // 查询交互
            // 你的程序应当写在这里，从这里启动
            if (cmd.hasOption("c")) {
                String c = cmd.getOptionValue("c");
                System.out.println("city:"+c);
                return;
            }
        } catch (Exception e) {
            if (cmd==null||!cmd.hasOption("h")) {
                System.out.println(e.getMessage());
            }
            HelpFormatter hf = new HelpFormatter();
            hf.printHelp("java -jar weather.jar", OPTIONS,true);
        }
    }

    @Test
    public void cliTest() throws ParseException {
        String argss[] = { "-c dasd" };
        CommonsCliTest.main(argss);
    }
}
