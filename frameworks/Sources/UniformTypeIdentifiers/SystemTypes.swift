// Types that Apple documents in the UTType reference, one row each: identifier, parents, extensions, MIME types, description.
let systemTypes: [(String, String, String, String, String)] = [
    ("public.item", "", "", "", ""),
    ("public.content", "", "", "", ""),
    ("public.composite-content", "public.content", "", "", ""),
    ("public.disk-image", "public.item public.archive", "", "", ""),
    ("public.data", "public.item", "", "", "data"),
    ("public.directory", "public.item", "", "", "directory"),
    ("public.folder", "public.directory", "", "", "folder"),
    ("public.volume", "public.folder", "", "", "volume"),
    ("com.apple.package", "public.directory", "", "", "package"),
    ("com.apple.bundle", "public.directory", "", "", "bundle"),
    ("com.apple.framework", "com.apple.bundle", "framework", "", "framework"),
    ("com.apple.application", "public.item", "", "", "application"),
    ("com.apple.application-bundle", "com.apple.application com.apple.bundle com.apple.package", "app", "", "application"),
    ("com.apple.application-and-system-extension", "com.apple.bundle", "appex", "", ""),
    ("com.apple.plugin", "com.apple.bundle com.apple.package", "plugin", "", ""),
    ("public.symlink", "public.item", "", "", ""),
    ("com.apple.alias-file", "public.data", "", "", ""),
    ("com.apple.resolvable", "", "", "", ""),
    ("com.apple.mount-point", "public.item com.apple.resolvable", "", "", ""),
    ("com.apple.bookmark", "public.data com.apple.resolvable", "", "", ""),
    ("public.executable", "public.item", "", "", ""),
    ("public.unix-executable", "public.data public.executable", "", "application/x-executable", ""),
    ("com.microsoft.windows-executable", "public.data public.executable", "exe", "application/x-msdownload", ""),
    ("public.url", "public.data", "", "", "URL"),
    ("public.file-url", "public.url", "", "", "file URL"),
    ("public.text", "public.data public.content", "", "", "text"),
    ("public.plain-text", "public.text", "txt text", "text/plain", "plain text document"),
    ("public.utf8-plain-text", "public.plain-text", "", "text/plain;charset=utf-8", "Unicode text"),
    ("public.utf16-external-plain-text", "public.plain-text", "", "text/plain;charset=utf-16", ""),
    ("public.utf16-plain-text", "public.plain-text", "", "", ""),
    ("public.delimited-values-text", "public.text", "", "", ""),
    ("public.comma-separated-values-text", "public.delimited-values-text", "csv", "text/csv text/comma-separated-values", "CSV document"),
    ("public.tab-separated-values-text", "public.delimited-values-text", "tsv", "text/tab-separated-values", "TSV document"),
    ("public.utf8-tab-separated-values-text", "public.tab-separated-values-text public.utf8-plain-text", "", "", ""),
    ("public.rtf", "public.text", "rtf", "text/rtf application/rtf", "RTF document"),
    ("public.html", "public.text", "html htm shtml shtm", "text/html", "HTML text"),
    ("public.xml", "public.text", "xml", "application/xml text/xml", "XML text"),
    ("public.yaml", "public.text", "yaml yml", "application/x-yaml", "YAML document"),
    ("public.css", "public.text", "css", "text/css", "CSS"),
    ("public.source-code", "public.plain-text", "", "", "source code"),
    ("public.assembly-source", "public.source-code", "s", "", ""),
    ("public.c-source", "public.source-code", "c", "", "C source code"),
    ("public.objective-c-source", "public.source-code", "m", "", ""),
    ("public.swift-source", "public.source-code", "swift", "", "Swift source code"),
    ("public.c-plus-plus-source", "public.source-code", "cpp cp cc cxx c++", "", ""),
    ("public.objective-c-plus-plus-source", "public.source-code", "mm", "", ""),
    ("public.c-header", "public.source-code", "h", "", ""),
    ("public.c-plus-plus-header", "public.source-code", "hpp hh hxx h++", "", ""),
    ("public.script", "public.source-code", "", "", "script"),
    ("com.apple.applescript.text", "public.script", "applescript", "", ""),
    ("com.apple.applescript.script", "public.data public.script", "scpt", "", ""),
    ("com.apple.applescript.script-bundle", "com.apple.bundle com.apple.package public.script", "scptd", "", ""),
    ("com.netscape.javascript-source", "public.script", "js jscript javascript mjs", "text/javascript application/javascript", "JavaScript"),
    ("public.shell-script", "public.script", "sh command", "text/x-shellscript", "shell script"),
    ("public.perl-script", "public.shell-script", "pl pm", "text/x-perl-script", ""),
    ("public.python-script", "public.shell-script", "py", "text/x-python-script", "Python script"),
    ("public.ruby-script", "public.shell-script", "rb rbw", "text/x-ruby-script", "Ruby script"),
    ("public.php-script", "public.shell-script", "php php3 php4 ph3 ph4 phtml", "text/php", "PHP script"),
    ("public.make-source", "public.script", "mk mak", "", ""),
    ("public.json", "public.text", "json", "application/json", "JSON"),
    ("com.apple.property-list", "public.data", "plist", "", "property list"),
    ("com.apple.xml-property-list", "com.apple.property-list public.xml", "", "", ""),
    ("com.apple.binary-property-list", "com.apple.property-list", "", "", ""),
    ("com.adobe.pdf", "public.data public.composite-content", "pdf", "application/pdf", "PDF document"),
    ("com.apple.rtfd", "public.composite-content com.apple.package", "rtfd", "", ""),
    ("com.apple.flat-rtfd", "public.data public.composite-content", "", "", ""),
    ("com.apple.webarchive", "public.data public.composite-content", "webarchive", "application/x-webarchive", ""),
    ("public.image", "public.data public.content", "", "", "image"),
    ("public.jpeg", "public.image", "jpeg jpg jpe jfif", "image/jpeg image/jpg", "JPEG image"),
    ("public.tiff", "public.image", "tiff tif", "image/tiff", "TIFF image"),
    ("public.jpeg-2000", "public.image", "jp2 jpf jpx j2k j2c", "image/jp2", "JPEG 2000 image"),
    ("com.adobe.raw-image", "public.camera-raw-image", "dng", "image/x-adobe-dng", "Digital Negative image"),
    ("public.jpeg-xl", "public.image", "jxl", "image/jxl", "JPEG XL image"),
    ("public.avif", "public.heif-standard", "avif", "image/avif", "AVIF image"),
    ("com.compuserve.gif", "public.image", "gif", "image/gif", "GIF image"),
    ("public.png", "public.image", "png", "image/png", "PNG image"),
    ("com.apple.icns", "public.image", "icns", "", ""),
    ("com.microsoft.bmp", "public.image", "bmp dib", "image/bmp", "Windows BMP image"),
    ("com.microsoft.ico", "public.image", "ico", "image/x-icon image/vnd.microsoft.icon", "Windows icon image"),
    ("public.camera-raw-image", "public.image", "", "", ""),
    ("public.svg-image", "public.image public.xml", "svg svgz", "image/svg+xml", "SVG image"),
    ("com.apple.live-photo", "", "", "", ""),
    ("public.heif-standard", "public.image", "heif hif", "image/heif", "HEIF image"),
    ("public.heic", "public.heif-standard", "heic", "image/heic", "HEIC image"),
    ("org.webmproject.webp", "public.image", "webp", "image/webp", "WebP image"),
    ("public.3d-content", "public.content", "", "", ""),
    ("com.pixar.universal-scene-description", "public.data public.3d-content", "usd usda usdc", "", ""),
    ("com.pixar.universal-scene-description-mobile", "public.data public.3d-content", "usdz", "model/vnd.usdz+zip", ""),
    ("com.apple.reality", "public.data public.3d-content", "reality", "model/vnd.reality", ""),
    ("com.apple.scenekit.scene", "public.3d-content", "scn", "", ""),
    ("com.apple.arobject", "public.data", "arobject", "", ""),
    ("public.audiovisual-content", "public.data public.content", "", "", ""),
    ("public.movie", "public.audiovisual-content", "", "", "movie"),
    ("public.video", "public.movie", "", "", "video"),
    ("public.audio", "public.audiovisual-content", "", "", "audio"),
    ("com.apple.quicktime-movie", "public.movie", "mov qt", "video/quicktime", "QuickTime movie"),
    ("public.mpeg", "public.movie", "mpg mpeg mpe m75 m15", "video/mpeg", "MPEG movie"),
    ("public.mpeg-2-video", "public.video", "m2v", "video/mpeg2", ""),
    ("public.mpeg-2-transport-stream", "public.movie", "ts", "", ""),
    ("public.mp3", "public.audio", "mp3 mpga", "audio/mpeg audio/mp3", "MP3 audio"),
    ("public.mpeg-4", "public.movie", "mp4 mpg4", "video/mp4", "MPEG-4 movie"),
    ("public.mpeg-4-audio", "public.audio", "mp4a", "audio/mp4", "MPEG-4 audio"),
    ("com.apple.protected-mpeg-4-audio", "public.audio", "m4p", "", ""),
    ("com.apple.m4v-video", "public.movie", "m4v", "video/x-m4v", "Apple MPEG-4 movie"),
    ("com.apple.protected-mpeg-4-video", "public.movie", "", "", ""),
    ("public.avi", "public.movie", "avi vfw", "video/avi video/x-msvideo", "AVI movie"),
    ("public.aiff-audio", "public.audio", "aiff aif", "audio/aiff audio/x-aiff", "AIFF audio"),
    ("com.microsoft.waveform-audio", "public.audio", "wav wave", "audio/vnd.wave audio/wav audio/x-wav", "Waveform audio"),
    ("public.midi-audio", "public.audio", "midi mid smf kar", "audio/midi", "MIDI audio"),
    ("public.playlist", "", "", "", ""),
    ("public.m3u-playlist", "public.text public.playlist", "m3u m3u8", "audio/mpegurl", "M3U playlist"),
    ("public.archive", "public.data", "", "", "archive"),
    ("org.gnu.gnu-zip-archive", "public.data public.archive", "gz gzip", "application/x-gzip application/gzip", "gzip compressed archive"),
    ("public.bzip2-archive", "public.data public.archive", "bz2 bzip2 bz", "application/x-bzip2", "bzip2 compressed archive"),
    ("public.zip-archive", "public.data public.archive", "zip", "application/zip application/x-zip-compressed", "ZIP archive"),
    ("com.apple.archive", "public.data public.archive", "aar yaa", "", ""),
    ("public.spreadsheet", "public.content", "", "", "spreadsheet"),
    ("public.presentation", "public.composite-content", "", "", "presentation"),
    ("public.database", "", "", "", "database"),
    ("public.message", "", "", "", "message"),
    ("public.contact", "", "", "", "contact"),
    ("public.vcard", "public.text public.contact", "vcf vcard", "text/vcard text/x-vcard text/directory", "vCard"),
    ("public.to-do-item", "", "", "", ""),
    ("public.calendar-event", "", "", "", ""),
    ("public.email-message", "public.message", "", "", ""),
    ("com.apple.internet-location", "public.data", "", "", ""),
    ("com.microsoft.internet-shortcut", "public.data", "url", "", ""),
    ("public.font", "", "", "", "font"),
    ("public.bookmark", "", "", "", ""),
    ("com.rsa.pkcs-12", "public.data", "p12 pfx", "application/x-pkcs12", ""),
    ("public.x509-certificate", "public.data", "cer crt der", "application/x-x509-ca-cert", ""),
    ("org.idpf.epub-container", "public.data public.composite-content", "epub", "application/epub+zip", "EPUB document"),
    ("public.log", "public.text", "log", "", "log"),
]

extension UTType {
    public static let item = UTType(known: "public.item")
    public static let content = UTType(known: "public.content")
    public static let compositeContent = UTType(known: "public.composite-content")
    public static let diskImage = UTType(known: "public.disk-image")
    public static let data = UTType(known: "public.data")
    public static let directory = UTType(known: "public.directory")
    public static let folder = UTType(known: "public.folder")
    public static let volume = UTType(known: "public.volume")
    public static let package = UTType(known: "com.apple.package")
    public static let bundle = UTType(known: "com.apple.bundle")
    public static let framework = UTType(known: "com.apple.framework")
    public static let application = UTType(known: "com.apple.application")
    public static let applicationBundle = UTType(known: "com.apple.application-bundle")
    public static let applicationExtension = UTType(known: "com.apple.application-and-system-extension")
    public static let pluginBundle = UTType(known: "com.apple.plugin")
    public static let symbolicLink = UTType(known: "public.symlink")
    public static let aliasFile = UTType(known: "com.apple.alias-file")
    public static let resolvable = UTType(known: "com.apple.resolvable")
    public static let mountPoint = UTType(known: "com.apple.mount-point")
    public static let urlBookmarkData = UTType(known: "com.apple.bookmark")
    public static let executable = UTType(known: "public.executable")
    public static let unixExecutable = UTType(known: "public.unix-executable")
    public static let exe = UTType(known: "com.microsoft.windows-executable")
    public static let url = UTType(known: "public.url")
    public static let fileURL = UTType(known: "public.file-url")
    public static let text = UTType(known: "public.text")
    public static let plainText = UTType(known: "public.plain-text")
    public static let utf8PlainText = UTType(known: "public.utf8-plain-text")
    public static let utf16ExternalPlainText = UTType(known: "public.utf16-external-plain-text")
    public static let utf16PlainText = UTType(known: "public.utf16-plain-text")
    public static let delimitedText = UTType(known: "public.delimited-values-text")
    public static let commaSeparatedText = UTType(known: "public.comma-separated-values-text")
    public static let tabSeparatedText = UTType(known: "public.tab-separated-values-text")
    public static let utf8TabSeparatedText = UTType(known: "public.utf8-tab-separated-values-text")
    public static let rtf = UTType(known: "public.rtf")
    public static let html = UTType(known: "public.html")
    public static let xml = UTType(known: "public.xml")
    public static let yaml = UTType(known: "public.yaml")
    public static let css = UTType(known: "public.css")
    public static let sourceCode = UTType(known: "public.source-code")
    public static let assemblyLanguageSource = UTType(known: "public.assembly-source")
    public static let cSource = UTType(known: "public.c-source")
    public static let objectiveCSource = UTType(known: "public.objective-c-source")
    public static let swiftSource = UTType(known: "public.swift-source")
    public static let cPlusPlusSource = UTType(known: "public.c-plus-plus-source")
    public static let objectiveCPlusPlusSource = UTType(known: "public.objective-c-plus-plus-source")
    public static let cHeader = UTType(known: "public.c-header")
    public static let cPlusPlusHeader = UTType(known: "public.c-plus-plus-header")
    public static let script = UTType(known: "public.script")
    public static let appleScript = UTType(known: "com.apple.applescript.text")
    public static let osaScript = UTType(known: "com.apple.applescript.script")
    public static let osaScriptBundle = UTType(known: "com.apple.applescript.script-bundle")
    public static let javaScript = UTType(known: "com.netscape.javascript-source")
    public static let shellScript = UTType(known: "public.shell-script")
    public static let perlScript = UTType(known: "public.perl-script")
    public static let pythonScript = UTType(known: "public.python-script")
    public static let rubyScript = UTType(known: "public.ruby-script")
    public static let phpScript = UTType(known: "public.php-script")
    public static let makefile = UTType(known: "public.make-source")
    public static let json = UTType(known: "public.json")
    public static let propertyList = UTType(known: "com.apple.property-list")
    public static let xmlPropertyList = UTType(known: "com.apple.xml-property-list")
    public static let binaryPropertyList = UTType(known: "com.apple.binary-property-list")
    public static let pdf = UTType(known: "com.adobe.pdf")
    public static let rtfd = UTType(known: "com.apple.rtfd")
    public static let flatRTFD = UTType(known: "com.apple.flat-rtfd")
    public static let webArchive = UTType(known: "com.apple.webarchive")
    public static let image = UTType(known: "public.image")
    public static let jpeg = UTType(known: "public.jpeg")
    public static let dng = UTType(known: "com.adobe.raw-image")
    public static let jpegxl = UTType(known: "public.jpeg-xl")
    public static let tiff = UTType(known: "public.tiff")
    public static let gif = UTType(known: "com.compuserve.gif")
    public static let png = UTType(known: "public.png")
    public static let icns = UTType(known: "com.apple.icns")
    public static let bmp = UTType(known: "com.microsoft.bmp")
    public static let ico = UTType(known: "com.microsoft.ico")
    public static let rawImage = UTType(known: "public.camera-raw-image")
    public static let svg = UTType(known: "public.svg-image")
    public static let livePhoto = UTType(known: "com.apple.live-photo")
    public static let heif = UTType(known: "public.heif-standard")
    public static let heic = UTType(known: "public.heic")
    public static let webP = UTType(known: "org.webmproject.webp")
    public static let threeDContent = UTType(known: "public.3d-content")
    public static let usd = UTType(known: "com.pixar.universal-scene-description")
    public static let usdz = UTType(known: "com.pixar.universal-scene-description-mobile")
    public static let realityFile = UTType(known: "com.apple.reality")
    public static let sceneKitScene = UTType(known: "com.apple.scenekit.scene")
    public static let arReferenceObject = UTType(known: "com.apple.arobject")
    public static let audiovisualContent = UTType(known: "public.audiovisual-content")
    public static let movie = UTType(known: "public.movie")
    public static let video = UTType(known: "public.video")
    public static let audio = UTType(known: "public.audio")
    public static let quickTimeMovie = UTType(known: "com.apple.quicktime-movie")
    public static let mpeg = UTType(known: "public.mpeg")
    public static let mpeg2Video = UTType(known: "public.mpeg-2-video")
    public static let mpeg2TransportStream = UTType(known: "public.mpeg-2-transport-stream")
    public static let mp3 = UTType(known: "public.mp3")
    public static let mpeg4Movie = UTType(known: "public.mpeg-4")
    public static let mpeg4Audio = UTType(known: "public.mpeg-4-audio")
    public static let appleProtectedMPEG4Audio = UTType(known: "com.apple.protected-mpeg-4-audio")
    public static let appleProtectedMPEG4Video = UTType(known: "com.apple.protected-mpeg-4-video")
    public static let avi = UTType(known: "public.avi")
    public static let aiff = UTType(known: "public.aiff-audio")
    public static let wav = UTType(known: "com.microsoft.waveform-audio")
    public static let midi = UTType(known: "public.midi-audio")
    public static let playlist = UTType(known: "public.playlist")
    public static let m3uPlaylist = UTType(known: "public.m3u-playlist")
    public static let archive = UTType(known: "public.archive")
    public static let gzip = UTType(known: "org.gnu.gnu-zip-archive")
    public static let bz2 = UTType(known: "public.bzip2-archive")
    public static let zip = UTType(known: "public.zip-archive")
    public static let appleArchive = UTType(known: "com.apple.archive")
    public static let spreadsheet = UTType(known: "public.spreadsheet")
    public static let presentation = UTType(known: "public.presentation")
    public static let database = UTType(known: "public.database")
    public static let message = UTType(known: "public.message")
    public static let contact = UTType(known: "public.contact")
    public static let vCard = UTType(known: "public.vcard")
    public static let toDoItem = UTType(known: "public.to-do-item")
    public static let calendarEvent = UTType(known: "public.calendar-event")
    public static let emailMessage = UTType(known: "public.email-message")
    public static let internetLocation = UTType(known: "com.apple.internet-location")
    public static let internetShortcut = UTType(known: "com.microsoft.internet-shortcut")
    public static let font = UTType(known: "public.font")
    public static let bookmark = UTType(known: "public.bookmark")
    public static let pkcs12 = UTType(known: "com.rsa.pkcs-12")
    public static let x509Certificate = UTType(known: "public.x509-certificate")
    public static let epub = UTType(known: "org.idpf.epub-container")
    public static let log = UTType(known: "public.log")
}
