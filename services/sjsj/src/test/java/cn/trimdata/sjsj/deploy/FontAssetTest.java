package cn.trimdata.sjsj.deploy;

import org.junit.jupiter.api.Test;

import java.awt.Font;
import java.awt.FontFormatException;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.File;
import java.io.IOException;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.fail;

/**
 * 部署前字体物料测试：直接加载随部署物料分发的字体文件（非测试机系统字体），
 * 验证中文字形有效，确保新环境开箱渲染中文不是方块。
 *
 * <p>与部署后测试的分工：</p>
 * <ul>
 * <li>本类（部署前）：测“字体文件本身”——docs/deploy/sjsj/fonts/ 下的 TTF，
 *     该同一份文件由 dockerfile COPY 进镜像 /usr/share/fonts/truetype/noto/；</li>
 * <li>DeploySmokeTest（部署后）：测“服务端真实接口”——容器用该字体渲染作业图，
 *     并随图返回 zytFont.chineseOk 字形自检结果，断言非方块。</li>
 * </ul>
 *
 * <p>二者构成闭环：部署前证明物料有效，部署后证明容器内实际生效。</p>
 */
class FontAssetTest {

    private static final String FONT_ASSET = "docs/deploy/sjsj/fonts/NotoSansSC-Regular.ttf";

    @Test
    void bundledFontFileRendersDistinctChineseGlyphs() {
        // surefire 工作目录是模块根，向上找仓库根的 docs/deploy 字体物料
        File fontFile = new File(FONT_ASSET);
        if (!fontFile.isFile()) {
            fontFile = new File("../" + FONT_ASSET);
        }
        if (!fontFile.isFile()) {
            fontFile = new File("../../" + FONT_ASSET);
        }
        assertTrue(fontFile.isFile(), "部署字体物料缺失：" + FONT_ASSET
                + "（新环境中文渲染依赖此文件，必须随部署物料携带）");

        Font font;
        try {
            // 关键是 Font.createFont 从文件加载——测的是随部署分发的字体，
            // 不是测试机已装字体，避免“本地有字体所以通过”的假阳性。
            font = Font.createFont(Font.TRUETYPE_FONT, fontFile).deriveFont(Font.PLAIN, 48f);
        } catch (IOException | FontFormatException e) {
            fail("部署字体物料无法加载：" + fontFile.getAbsolutePath(), e);
            return;
        }
        assertNotNull(font);

        int zhHash = glyphHash(glyphImage("中", font));
        int kouHash = glyphHash(glyphImage("口", font));
        assertFalse(zhHash == kouHash,
                "部署字体把“中”和“口”渲染为同一方块——中文字形缺失，作业图中文将乱码；字体="
                        + FONT_ASSET + " zh=" + zhHash + " kou=" + kouHash);
    }

    private static BufferedImage glyphImage(String text, Font font) {
        BufferedImage img = new BufferedImage(96, 96, BufferedImage.TYPE_INT_RGB);
        Graphics2D g = img.createGraphics();
        g.setColor(java.awt.Color.WHITE);
        g.fillRect(0, 0, img.getWidth(), img.getHeight());
        g.setColor(java.awt.Color.BLACK);
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setFont(font);
        g.drawString(text, 8, 64);
        g.dispose();
        return img;
    }

    private static int glyphHash(BufferedImage img) {
        int hash = 0;
        for (int y = 0; y < img.getHeight(); y++) {
            for (int x = 0; x < img.getWidth(); x++) {
                hash = 31 * hash + img.getRGB(x, y);
            }
        }
        return hash;
    }
}
