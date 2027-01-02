@_exported import Foundation

public struct NLLanguage: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let undetermined = Self("und"), amharic = Self("am"), arabic = Self("ar"), armenian = Self("hy"), bengali = Self("bn"), bulgarian = Self("bg")
    public static let burmese = Self("my"), catalan = Self("ca"), cherokee = Self("chr"), croatian = Self("hr"), czech = Self("cs"), danish = Self("da"), dutch = Self("nl")
    public static let english = Self("en"), finnish = Self("fi"), french = Self("fr"), georgian = Self("ka"), german = Self("de"), greek = Self("el"), gujarati = Self("gu")
    public static let hebrew = Self("he"), hindi = Self("hi"), hungarian = Self("hu"), icelandic = Self("is"), indonesian = Self("id"), italian = Self("it")
    public static let japanese = Self("ja"), kannada = Self("kn"), khmer = Self("km"), korean = Self("ko"), lao = Self("lo"), malay = Self("ms"), malayalam = Self("ml")
    public static let marathi = Self("mr"), mongolian = Self("mn"), norwegian = Self("nb"), oriya = Self("or"), persian = Self("fa"), polish = Self("pl")
    public static let portuguese = Self("pt"), punjabi = Self("pa"), romanian = Self("ro"), russian = Self("ru"), simplifiedChinese = Self("zh-Hans"), sinhalese = Self("si")
    public static let slovak = Self("sk"), spanish = Self("es"), swedish = Self("sv"), tamil = Self("ta"), telugu = Self("te"), thai = Self("th"), tibetan = Self("bo")
    public static let traditionalChinese = Self("zh-Hant"), turkish = Self("tr"), ukrainian = Self("uk"), urdu = Self("ur"), vietnamese = Self("vi"), kazakh = Self("kk")
}

/// Guesses the language from the script, from letters that few languages have, and from the small words that every text is full of.
/// Apple's uses a trained model, so it does better on a few words, and its probabilities are others.
open class NLLanguageRecognizer: NSObject {
    private var text = ""
    open var languageHints: [NLLanguage: Double] = [:]
    open var languageConstraints: [NLLanguage] = []
    public override init() {}

    open class func dominantLanguage(for string: String) -> NLLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(string)
        return recognizer.dominantLanguage
    }
    open func processString(_ string: String) { text += string }
    open func reset() { text = "" }
    open var dominantLanguage: NLLanguage? { ranked.first?.0 }
    open func languageHypotheses(withMaximum count: Int) -> [NLLanguage: Double] {
        Dictionary(uniqueKeysWithValues: ranked.prefix(max(0, count)).map { ($0.0, $0.1) })
    }

    private var ranked: [(NLLanguage, Double)] {
        var scores = evidence(text)
        if !languageConstraints.isEmpty { scores = scores.filter { languageConstraints.contains($0.key) } }
        for (language, hint) in languageHints { if let score = scores[language] { scores[language] = score * (1 + hint) } }
        let total = scores.values.reduce(0, +)
        guard total > 0 else { return [] }
        // Squares make the leader stand out, as the more words agree the surer it is.
        let squares = scores.mapValues { $0 * $0 }, sum = squares.values.reduce(0, +)
        return squares.map { ($0.key, $0.value / sum) }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.rawValue < $1.0.rawValue }
    }
}

/// For NSLinguisticTagger in Foundation, which can't import this. The caller frees the text.
@_cdecl("sim_dominant_language") public func _simDominantLanguage(_ text: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
    NLLanguageRecognizer.dominantLanguage(for: String(cString: text)).flatMap { strdup($0.rawValue) }
}

/// How much speaks for each language. Empty when the text has no letters.
private func evidence(_ text: String) -> [NLLanguage: Double] {
    var scripts: [Script: Int] = [:]
    let sample = text.prefix(4000)
    for scalar in sample.unicodeScalars { if let script = Script(scalar) { scripts[script, default: 0] += 1 } }
    // Japanese mixes Chinese characters with its own.
    if let kana = scripts[.kana], kana * 10 > scripts[.han] ?? 0 { scripts[.kana] = kana + (scripts[.han] ?? 0) * 2; scripts[.han] = nil }
    guard let script = scripts.max(by: { ($0.value, $0.key.rawValue) < ($1.value, $1.key.rawValue) })?.key else { return [:] }
    if let only = script.language { return [only: 1] }
    if script == .han {
        let traditional = Set("們個來這國說時會對學過還後點開關經現發當長東車見問間電話書買賣讓體總萬與專業從們為麼"), simple = Set("们个来这国说时会对学过还后点开关经现发当长东车见问间电话书买卖让体总万与专业从为么")
        let t = sample.reduce(0) { $0 + (traditional.contains($1) ? 1 : 0) }, s = sample.reduce(0) { $0 + (simple.contains($1) ? 1 : 0) }
        return [.simplifiedChinese: Double(s) + 0.6, .traditionalChinese: Double(t) + 0.4]
    }
    var scores: [NLLanguage: Double] = [:]
    let words = sample.lowercased().split { !$0.isLetter && $0 != "'" && $0 != "’" }.map { $0.replacingOccurrences(of: "’", with: "'") }
    for profile in profiles where profile.script == script {
        var score = 0.02 * profile.weight
        for word in words {
            // Words like "l'été" and "don't" count by their parts too.
            if profile.words.contains(word) { score += 1 } else if word.contains("'"), word.split(separator: "'").contains(where: { profile.words.contains(String($0)) }) { score += 0.7 }
            if !profile.letters.isEmpty { for letter in word where profile.letters.contains(letter) { score += 0.6 } }
            if profile.endings.contains(where: { word.count > $0.count + 1 && word.hasSuffix($0) }) { score += 0.25 }
        }
        scores[profile.language] = score
    }
    return scores
}

enum Script: String {
    case latin = "Latn", cyrillic = "Cyrl", arabic = "Arab", devanagari = "Deva", han = "Hani", kana = "Jpan", hangul = "Kore", greek = "Grek", hebrew = "Hebr", thai = "Thai"
    case armenian = "Armn", georgian = "Geor", bengali = "Beng", gurmukhi = "Guru", gujarati = "Gujr", oriya = "Orya", tamil = "Taml", telugu = "Telu", kannada = "Knda"
    case malayalam = "Mlym", sinhala = "Sinh", lao = "Laoo", tibetan = "Tibt", burmese = "Mymr", khmer = "Khmr", ethiopic = "Ethi", cherokee = "Cher"

    init?(_ scalar: Unicode.Scalar) {
        guard scalar.properties.isAlphabetic else { return nil }
        switch scalar.value {
        case 0x41...0x24F, 0x1E00...0x1EFF: self = .latin
        case 0x370...0x3FF, 0x1F00...0x1FFF: self = .greek
        case 0x400...0x52F: self = .cyrillic
        case 0x530...0x58F: self = .armenian
        case 0x590...0x5FF: self = .hebrew
        case 0x600...0x77F, 0xFB50...0xFDFF, 0xFE70...0xFEFF: self = .arabic
        case 0x900...0x97F: self = .devanagari
        case 0x980...0x9FF: self = .bengali
        case 0xA00...0xA7F: self = .gurmukhi
        case 0xA80...0xAFF: self = .gujarati
        case 0xB00...0xB7F: self = .oriya
        case 0xB80...0xBFF: self = .tamil
        case 0xC00...0xC7F: self = .telugu
        case 0xC80...0xCFF: self = .kannada
        case 0xD00...0xD7F: self = .malayalam
        case 0xD80...0xDFF: self = .sinhala
        case 0xE00...0xE7F: self = .thai
        case 0xE80...0xEFF: self = .lao
        case 0xF00...0xFFF: self = .tibetan
        case 0x1000...0x109F: self = .burmese
        case 0x10A0...0x10FF: self = .georgian
        case 0x1200...0x139F: self = .ethiopic
        case 0x13A0...0x13FF: self = .cherokee
        case 0x1780...0x17FF: self = .khmer
        case 0x3040...0x30FF, 0xFF66...0xFF9D: self = .kana
        case 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0x20000...0x323AF: self = .han
        case 0x1100...0x11FF, 0x3130...0x318F, 0xAC00...0xD7AF: self = .hangul
        default: return nil
        }
    }
    /// For scripts that one language has nearly to itself.
    var language: NLLanguage? {
        switch self {
        case .latin, .cyrillic, .arabic, .devanagari, .han: nil
        case .kana: .japanese; case .hangul: .korean; case .greek: .greek; case .hebrew: .hebrew; case .thai: .thai; case .armenian: .armenian; case .georgian: .georgian
        case .bengali: .bengali; case .gurmukhi: .punjabi; case .gujarati: .gujarati; case .oriya: .oriya; case .tamil: .tamil; case .telugu: .telugu; case .kannada: .kannada
        case .malayalam: .malayalam; case .sinhala: .sinhalese; case .lao: .lao; case .tibetan: .tibetan; case .burmese: .burmese; case .khmer: .khmer
        case .ethiopic: .amharic; case .cherokee: .cherokee
        }
    }
}

private struct Profile {
    let language: NLLanguage, script: Script, words: Set<String>, letters: Set<Character>, endings: [String], weight: Double
    init(_ language: NLLanguage, _ script: Script, _ words: String, letters: String = "", endings: String = "", weight: Double = 1) {
        self.language = language; self.script = script; self.words = Set(words.split(separator: " ").map(String.init)); self.letters = Set(letters)
        self.endings = endings.split(separator: " ").map(String.init); self.weight = weight
    }
}
private let profiles: [Profile] = [
    Profile(.english, .latin, "the of and to in is you that it he was for on are with as i his they be at this have from or had by but what some we can out other were all there when your how said an each she which do their time if will about many then them would so these her has him my me who its now no just than been our not don't it's i'm hello thanks please good new world like get here where why", endings: "ing tion ly ed ness", weight: 2),
    Profile(.french, .latin, "le la les de des du un une et est il elle on nous vous ils elles je tu que qui dans pour pas sur avec ce cette ces son sa ses mon ma mes au aux ne plus par se sont était mais ou où été être avoir fait comme tout bien aussi leur très bonjour merci c' j' l' d' qu' n' s' suis", letters: "êèçœùû", endings: "tion ment eux aux ait"),
    Profile(.german, .latin, "der die das und ist ein eine einen einem einer nicht ich du er sie es wir ihr mit von zu den dem des auf für im in an auch als wie bei oder aber nach aus um am sich so dass kann wird war haben hat sind noch nur über mein dein kein mir mich dir heute guten danke bitte schon mehr", letters: "ßäöü", endings: "ung keit lich isch en"),
    Profile(.spanish, .latin, "el la los las de del un una y es en que no por con para su sus al lo como más pero se le yo tú él ella nosotros ellos este esta esto ese eso está están son fue ser hay muy también mi me te nos ya cuando todo hola gracias donde porque sí qué cómo", letters: "ñ¿¡", endings: "ción mente ado ando iendo"),
    Profile(.italian, .latin, "il lo la i gli le di del della dei delle un uno una e è in che non per con su da al alla sono ho hai ha abbiamo hanno io tu lui lei noi voi loro questo questa quello ma anche come più mi ti si ci se perché molto ciao grazie essere cosa dove quando", letters: "ìò", endings: "zione mente ato are tti"),
    Profile(.portuguese, .latin, "o a os as de do da dos das um uma e é em no na nos nas que não por com para seu sua ao à mais mas se eu tu ele ela nós eles este esta isso está estão são foi ser há muito também meu minha você como quando olá obrigado obrigada onde porque sim", letters: "ãõ", endings: "ção ções mente ndo"),
    Profile(.dutch, .latin, "de het een en is van in dat op te zijn niet ik je hij ze we wij jullie met voor aan er om ook als maar bij of uit naar door over dan nog wel geen kan heeft hebben was wordt deze dit die mijn jouw ons goed dank hallo wat waar hoe zeer veel", endings: "ijk heid ij ijn"),
    Profile(.swedish, .latin, "och att det som en ett är av för på med den till inte jag du han hon vi ni de har om men var så från eller kan ska skulle mycket när min din sin här där hej tack bara också vad hur", letters: "åä", endings: "arna orna ade"),
    Profile(.danish, .latin, "og at det som en et er af for på med den til ikke jeg du han hun vi i de har om men var så fra eller kan skal ville meget når min din sin her der hej tak kun også hvad hvordan være blev", letters: "æø", endings: "erne ede", weight: 0.9),
    Profile(.norwegian, .latin, "og å det som en et er av for på med den til ikke jeg du han hun vi dere de har om men var så fra eller kan skal ville mye når min din sin her der hei takk bare også hva hvordan være ble noe", letters: "æø", endings: "ene ete", weight: 0.9),
    Profile(.finnish, .latin, "ja on ei että se hän minä sinä me te he oli ovat mutta kun niin kuin tämä joka mitä myös olen ole vain jos tai nyt hyvää kiitos hei voi sekä ollut kanssa", letters: "ä", endings: "ssa ssä lla llä sta stä nen aan ään"),
    Profile(.icelandic, .latin, "og að er það í á sem ekki ég þú hann hún við þið þeir með til fyrir var um en af þetta eru hafa takk halló", letters: "þð", endings: "inn um ur"),
    Profile(.polish, .latin, "i w na z się nie jest to że do o jak po co ale za od przez dla ja ty on ona my wy oni ten ta są był była być może czy tak już tylko dzień dobry dziękuję cześć który", letters: "łąęśżźćń", endings: "ości ego ych anie"),
    Profile(.czech, .latin, "a je se na v že to s z do o jak ale za od pro já ty on ona my vy oni ten ta jsou byl byla být může ano už jen dobrý den děkuji ahoj který jsem není také při", letters: "řěůč", endings: "ost ého ních ání"),
    Profile(.slovak, .latin, "a je sa na v že to s z do o ako ale za od pre ja ty on ona my vy oni ten tá sú bol bola byť môže áno už len dobrý deň ďakujem ahoj ktorý som nie tiež pri", letters: "ľĺŕôď", endings: "osť ého ných anie"),
    Profile(.croatian, .latin, "i je se na u da to s sa za od kao ali što ja ti on ona mi vi oni ovaj su bio bila biti može samo dobar dan hvala bok koji nije sam će", letters: "đ", endings: "ost nje ima ije"),
    Profile(.romanian, .latin, "și în de la cu nu este o un pe că din mai sunt au ca pentru care ce eu tu el ea noi voi ei acest această fost fi dar sau foarte bună ziua mulțumesc salut se", letters: "ășțţş", endings: "ului lor ție are"),
    Profile(.hungarian, .latin, "a az és hogy nem is egy van volt meg ez de ha csak én te ő mi ti ők már mint vagy kell lesz nagyon jó köszönöm szia nincs aki ami", letters: "őű", endings: "ban ben nak nek ság ség"),
    Profile(.turkish, .latin, "ve bir bu da de için ile çok ne var ben sen o biz siz onlar değil daha gibi ama kadar olarak olan evet hayır merhaba teşekkürler en mi ki her şey", letters: "ığş", endings: "lar ler yor dır dir"),
    Profile(.indonesian, .latin, "yang dan di ini itu dengan untuk tidak dari dalam akan pada juga saya anda kamu dia kami mereka ke karena ada bisa sudah oleh atau adalah lebih terima kasih halo selamat apa seperti", endings: "kan nya an"),
    Profile(.malay, .latin, "yang dan di ini itu dengan untuk tidak dari dalam akan pada juga saya awak dia kami mereka ke kerana ada boleh sudah oleh atau ialah lebih terima kasih selamat apa seperti", endings: "kan nya", weight: 0.8),
    Profile(.vietnamese, .latin, "và của là có không được trong cho một người với này đã các những tôi bạn anh chị em chúng ta khi để cũng như ở rất xin chào cảm ơn gì nào", letters: "ạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹđơư"),
    Profile(.catalan, .latin, "el la els les de del un una i és en que no per amb al com més però es jo tu ell ella nosaltres aquest aquesta això està són va ser hi molt també meu quan tot hola gràcies on perquè què", letters: "ŀ", endings: "ció ment itat"),
    Profile(.russian, .cyrillic, "и в не на что он я с как это а по но мы вы она они из у за от так же для был была было есть только его её все когда уже или если бы ты мне привет спасибо меня", letters: "ыэъ", endings: "ость ого ами ться", weight: 2),
    Profile(.ukrainian, .cyrillic, "і в не на що він я з як це а по але ми ви вона вони із у за від так же для був була було є тільки його її все коли вже або якщо ти мені привіт дякую та", letters: "іїєґ", endings: "ість ого ами"),
    Profile(.bulgarian, .cyrillic, "и в не на че той аз с като това а по но ние вие тя те от у за така за беше има само го я всички когато вече или ако ти ми здравей благодаря се да са е", letters: "", endings: "ът ата ите ото"),
    Profile(.kazakh, .cyrillic, "және бұл мен сен ол біз сіз олар бар жоқ үшін бір де да емес рахмет сәлем", letters: "әғқңөұүһ"),
    Profile(.mongolian, .cyrillic, "ба нь бол юм байна энэ тэр би чи бид та нар гэж болон ч сайн уу баярлалаа", letters: "өү", endings: "ийн ын аар"),
    Profile(.arabic, .arabic, "في من على إلى أن هذا هذه التي الذي ما لا هو هي كان مع عن أنا أنت نحن هم كل أو ثم قد لم شكرا مرحبا و", letters: "ةىأإ", weight: 2),
    Profile(.persian, .arabic, "و در به از که این است را با برای آن یک می های من تو او ما شما آنها بود شد هم تا یا سلام ممنون نیست", letters: "پچژگکی"),
    Profile(.urdu, .arabic, "اور میں ہے کے کی کا سے کو یہ وہ پر نے ہیں تھا بھی ہم آپ کیا نہیں ایک شکریہ سلام", letters: "ٹڈڑںےہھ"),
    Profile(.hindi, .devanagari, "और है में के की का से को यह वह पर ने हैं था भी हम आप क्या नहीं एक धन्यवाद नमस्ते मैं", weight: 2),
    Profile(.marathi, .devanagari, "आणि आहे मध्ये च्या ची चा हे ते वर ने आहेत होते मी तू आम्ही तुम्ही काय नाही एक धन्यवाद नमस्कार", letters: "ळ"),
]
