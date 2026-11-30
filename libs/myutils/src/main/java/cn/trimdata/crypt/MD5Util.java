package cn.trimdata.crypt;

import cn.trimdata.myutils.StringUtil;

import java.io.UnsupportedEncodingException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
/**
 * MD5摘要工具
 *  @author xkfeng
 *  @lastModified
 *  @history
 */
public class MD5Util {

    private static final char[] HEX_DIGITS = {'0', '1', '2', '3', '4', '5',
        '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F'};

    private static final String encodingAlgorithm="MD5";

    private static String characterEncoding;

    public static String encode(final String srcStr) {
        if (srcStr == null) {
            return null;
        }

        try {
            MessageDigest messageDigest = MessageDigest
                .getInstance(encodingAlgorithm);

            if (StringUtil.isNotBlank(characterEncoding)) {
                messageDigest.update(srcStr.getBytes(characterEncoding));
            } else {
                messageDigest.update(srcStr.getBytes());
            }


            final byte[] digest = messageDigest.digest();

            return getFormattedText(digest);
        } catch (final NoSuchAlgorithmException e) {
            throw new SecurityException(e);
        } catch (final UnsupportedEncodingException e) {
            throw new RuntimeException(e);
        }
    }

    /**
     * Takes the raw bytes from the digest and formats them correct.
     *
     * @param bytes the raw bytes from the digest.
     * @return the formatted bytes.
     */
    private static String getFormattedText(byte[] bytes) {
        final StringBuilder buf = new StringBuilder(bytes.length * 2);

        for (int j = 0; j < bytes.length; j++) {
            buf.append(HEX_DIGITS[(bytes[j] >> 4) & 0x0f]);
            buf.append(HEX_DIGITS[bytes[j] & 0x0f]);
        }
        return buf.toString();
    }

    /**
     * @return characterEncoding
     */
    public static String getCharacterEncoding() {
        return characterEncoding;
    }

    /**
     * @param characterEncoding the characterEncoding to set
     */
    public static void setCharacterEncoding(String characterEncoding) {
        MD5Util.characterEncoding = characterEncoding;
    }

    /**
     * @return encodingalgorithm
     */
    public static String getEncodingalgorithm() {
        return encodingAlgorithm;
    }

}
