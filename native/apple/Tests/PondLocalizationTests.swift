import Foundation
@main struct PondLocalizationTests {
    static func main() {
        let cases = ["en": "en", "zh": "zh-Hans", "zh-CN": "zh-Hans", "zh_SG": "zh-Hans", "zh-Hans-TW": "zh-Hans", "zh-Hant": "zh-Hant", "zh-TW": "zh-Hant", "zh-HK": "zh-Hant", "zh-MO": "zh-Hant", "zh-Hant-US": "zh-Hant", "fr-FR": "en", "ja-JP": "en", "ko-KR": "en", "de-DE": "en", "": "en"]
        for (input, expected) in cases {
            let language = PondL.normalize(input)
            precondition(language == expected, input)
            let expectedTitle = language == "en" ? "My Fish" : language == "zh-Hant" ? "我的魚群" : "我的鱼群"
            precondition(PondL.resolve("我的鱼群", language: language) == expectedTitle)
        }
        precondition(PondL.resolve("共 {0} / {1} 条", language: "en", arguments: ["6", "90"]) == "6 / 90 fish")
        precondition(PondL.resolve("{0}，{1} 条", language: "zh-Hant", arguments: ["小鱼{1}", "2"]) == "小鱼{1}，2 條")
        precondition(PondL.resolve("我的鱼群", language: "fr") == "My Fish")
        print("PASS: Swift language selection, English fallback, Traditional Chinese and safe placeholders")
    }
}
