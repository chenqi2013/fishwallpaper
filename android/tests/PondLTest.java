package com.anyukang.fishpet;
import java.util.Locale;
public final class PondLTest {
    private static void expect(boolean value){if(!value)throw new AssertionError();}
    public static void main(String[] args){
        String[][] cases={{"en","en"},{"zh","zh-Hans"},{"zh-CN","zh-Hans"},{"zh_SG","zh-Hans"},{"zh-Hans-TW","zh-Hans"},{"zh-Hant","zh-Hant"},{"zh-TW","zh-Hant"},{"zh-HK","zh-Hant"},{"zh-MO","zh-Hant"},{"zh-Hant-US","zh-Hant"},{"fr-FR","en"},{"ja-JP","en"},{"ko-KR","en"},{"de-DE","en"},{"","en"}};
        for(String[] row:cases){
            expect(PondL.normalize(row[0]).equals(row[1]));
            Locale.setDefault(Locale.forLanguageTag(row[0].replace('_','-')));
            expect(PondL.language().equals(row[1]));
            expect(PondL.t("我的鱼群").equals(row[1].equals("en")?"My Fish":row[1].equals("zh-Hant")?"我的魚群":"我的鱼群"));
        }
        expect(PondL.resolve("共 {0} / {1} 条","en",6,90).equals("6 / 90 fish"));
        expect(PondL.resolve("{0}，{1} 条","zh-Hant","小鱼{1}",2).equals("小鱼{1}，2 條"));
        expect(PondL.resolve("轻点打开LivingFish","en").equals("Tap to open LivingFish"));
        System.out.println("PASS: Android language selection, English fallback, safe placeholders and LivingFish name");
    }
}
