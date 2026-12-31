import Foundation
import NaturalLanguage
import Symbols

@main struct LanguageTests {
    static func main() {
        let samples: [(String, NLLanguage)] = [
            ("The weather is lovely today, so we went for a walk.", .english), ("Just setting up my new account here", .english),
            ("Il fait très beau aujourd'hui et nous allons à la plage.", .french), ("Das Wetter ist heute schön und wir gehen spazieren.", .german),
            ("Hoy hace muy buen tiempo y vamos a la playa.", .spanish), ("Oggi il tempo è bello e andiamo alla spiaggia.", .italian),
            ("Hoje o tempo está bom e vamos para a praia.", .portuguese), ("Het weer is vandaag mooi en we gaan naar het strand.", .dutch),
            ("Vädret är fint idag och vi går till stranden.", .swedish), ("Dzisiaj jest ładna pogoda i idziemy na plażę.", .polish),
            ("Dnes je hezké počasí a jdeme na pláž, protože můžeme.", .czech), ("Bugün hava çok güzel ve sahile gidiyoruz.", .turkish),
            ("Tänään on kaunis sää ja menemme rannalle.", .finnish), ("Hôm nay trời đẹp và chúng tôi đi biển.", .vietnamese),
            ("Сегодня хорошая погода, и мы идём на пляж.", .russian), ("Сьогодні гарна погода, і ми йдемо на пляж.", .ukrainian),
            ("今日は天気がいいので、海に行きます。", .japanese), ("今天天气很好，我们去海边。", .simplifiedChinese), ("今天天氣很好，我們去海邊。", .traditionalChinese),
            ("오늘은 날씨가 좋아서 바다에 갑니다.", .korean), ("الطقس جميل اليوم وسنذهب إلى الشاطئ", .arabic), ("امروز هوا خوب است و به ساحل می رویم", .persian),
            ("आज मौसम अच्छा है और हम समुद्र तट पर जा रहे हैं", .hindi), ("Σήμερα ο καιρός είναι καλός", .greek), ("מזג האוויר יפה היום", .hebrew), ("วันนี้อากาศดี", .thai),
        ]
        for (text, language) in samples { same(NLLanguageRecognizer.dominantLanguage(for: text), language, text) }
        same(NLLanguageRecognizer.dominantLanguage(for: "123 !?"), nil, "no letters")
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.french, .german]
        recognizer.processString("Das ist ein Test")
        same(recognizer.dominantLanguage, .german, "constraints")
        let guesses = recognizer.languageHypotheses(withMaximum: 5)
        same(guesses.count, 2, "hypotheses"); check(abs(guesses.values.reduce(0, +) - 1) < 1e-9, "they add up to 1")
        check(guesses[.german]! > 0.9, "sure of it")
        recognizer.reset(); same(recognizer.dominantLanguage, nil, "reset")

        let text = "Hello, world! It's 5 o'clock.\nNew line 👋"
        let words = NLTokenizer(unit: .word); words.string = text
        same(words.tokens(for: text.startIndex..<text.endIndex).map { String(text[$0]) }.filter { $0 != "👋" }, ["Hello", "world", "It's", "5", "o'clock", "New", "line"], "words")
        same(String(text[words.tokenRange(at: text.index(text.startIndex, offsetBy: 9))]), "world", "word at")
        let sentences = NLTokenizer(unit: .sentence); sentences.string = text
        same(sentences.tokens(for: text.startIndex..<text.endIndex).count, 3, "sentences")
        var count = 0
        words.enumerateTokens(in: text.startIndex..<text.endIndex) { _, _ in count += 1; return count < 2 }
        same(count, 2, "stops when asked")
        let tagger = NLTagger(tagSchemes: [.tokenType]); tagger.string = "One, two."
        same(tagger.tags(in: tagger.string!.startIndex..<tagger.string!.endIndex, unit: .word, scheme: .tokenType).map { $0.0 }, [.word, .punctuation, .whitespace, .word, .punctuation], "token types")
        same(tagger.tags(in: tagger.string!.startIndex..<tagger.string!.endIndex, unit: .word, scheme: .tokenType, options: [.omitPunctuation, .omitWhitespace]).count, 2, "options")

        func kind(_ effect: some SymbolEffect) -> SymbolEffectConfiguration { effect.configuration }
        same(kind(.bounce.up.byLayer), kind(.bounce.byLayer.up), "effects")
        same(kind(.variableColor.iterative.reversing).reverses, true, "variable color"); same(kind(.wiggle.left).direction, .left, "wiggle")
        func discrete(_ effect: some DiscreteSymbolEffect & SymbolEffect, _ options: SymbolEffectOptions = .default) -> Double { options.speed }
        same(discrete(.pulse, .repeat(3).speed(2)), 2, "options")
        same(SymbolEffectOptions.repeat(.periodic(2, delay: 0.5)).behavior?.delay, 0.5, "repeat behavior")
        // Words and vectors of the app's own
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("words-\(UUID())")
        try! NLEmbedding.write(["king": [1, 0.9], "queen": [0.9, 1], "car": [-1, 0.2]], language: .english, revision: 3, to: file)
        let vectors = try! NLEmbedding(contentsOf: file)
        check(vectors.dimension == 2 && vectors.vocabularySize == 3 && vectors.language == .english && vectors.revision == 3 && vectors.contains("car"), "embedding")
        same(vectors.neighbors(for: "king", maximumCount: 5).map(\.0), ["queen", "car"], "neighbors"); same(vectors.neighbors(for: [-1, 0], maximumCount: 1).map(\.0), ["car"], "neighbors of a vector")
        check(vectors.distance(between: "king", and: "queen") < 0.01 && vectors.distance(between: "king", and: "car") > 1 && vectors.distance(between: "king", and: "?") == 2, "distances")
        try! NLGazetteer.write(["Drink": ["Tea", "Coffee"], "City": ["Oslo"]], language: nil, to: file)
        let namer = NLTagger(tagSchemes: [.nameType, .sentimentScore]); namer.setGazetteers([try! NLGazetteer(contentsOf: file)], for: .nameType)
        let sentence = "Tea in Oslo"; namer.string = sentence
        same(namer.tags(in: sentence.startIndex..<sentence.endIndex, unit: .word, scheme: .nameType, options: [.omitWhitespace]).map { $0.0?.rawValue }, ["Drink", nil, "City"], "gazetteer")
        check((try? NLEmbedding(contentsOf: file)) == nil, "another kind of file")
        func mood(_ text: String) -> Double { namer.string = text; return Double(namer.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore).0?.rawValue ?? "") ?? .nan }
        check(mood("I love this app, it is wonderful!") > 0.5 && mood("Terrible. It crashed and I lost everything.") < -0.5 && mood("The box is on the table.") == 0 && mood("This isn’t good") < 0, "mood")
        finish("NaturalLanguage, Symbols")
    }
}
