# frameworks

Clean-room versions of the Apple modules that are not about the screen, for building iOS apps on Linux. They are written
from Apple's public documentation. Nothing here comes from an SDK. [COVERAGE.md](COVERAGE.md) lists every framework of iOS and where it stands.

```sh
export SIMRENDER_DIR=...       # include/ and lib/ of the renderer, needed for CoreGraphics and ImageIO
scripts/build.sh out          # all modules, into one folder
scripts/test.sh out           # all tests, or name some: scripts/test.sh out SecurityTests
```

Needs Ubuntu 24.04, Swift 6.3.3, clang, `zlib1g-dev` and `libsqlite3-dev`. The first build downloads swift-crypto and compiles
BoringSSL. To use the result, pass `-I out -L out` and an rpath; importing a module links its library. `simbuild` takes the folder
as `moduleSearchPaths` and `librarySearchPaths`. A `.swiftmodule` works only with the compiler that built it, so build again
for another compiler.

| Module | What works | What does not |
| --- | --- | --- |
| CommonCrypto | MD5, SHA-1, SHA-2, HMAC, PBKDF2, random; AES, DES, 3DES (ECB, CBC, CTR, OFB) and RC4 | CAST, RC2, Blowfish, CFB, and XTS return `kCCUnimplemented`. No MD2 or MD4 |
| CryptoKit | Everything in swift-crypto 5.4.0 | `SecureEnclave.isAvailable` is false and its keys are not declared |
| Security | Keychain items, certificates, trust, RSA and EC keys, PKCS #12, random | Identities in the keychain, Secure Enclave keys, revocation, encryption with EC keys |
| GameSave | Folders of saved games that follow the player through iCloud Drive (needs `SIM_ICLOUD`), opening, closing and the question when two devices differ, its alerts in UIKit and SwiftUI | Syncing between machines |
| PDFKit | `PDFDocument` (reading, changing the pages, writing, search, outline), `PDFPage`, `PDFSelection`, `PDFAnnotation` (links, notes, highlights, ink, shapes, an app's own drawing), `PDFView` in every display mode, `PDFThumbnailView` | Filling in forms, handles for a selection, writing an outline or attributes that the app sets, passwords for new files |
| LinkPresentation | `LPMetadataProvider` (title, picture and icon of a page), `LPLinkMetadata`, the newer `LinkMetadata`, `LPLinkView` in one layout | Layouts for videos and music |
| CoreSpotlight | The index is kept in the app's folder, `CSSearchQuery` finds an app's own items with simple queries, `CSUserQuery` finds them as a person types and suggests how to go on | A search page that shows them |
| CoreMotion | Every type. As in Apple's simulator, no sensor is available | |
| Vision | Both interfaces, the `VN` classes and the newer Swift types, on classic image processing of our own: QR codes, EAN, UPC-E, Code 128, Code 39 and Interleaved 2 of 5, reading printed text (if Tesseract is installed: `apt-get install tesseract-ocr`, and `tesseract-ocr-deu` and so on for other languages), rectangles, documents, contours, text areas, horizon, saliency, foreground and person masks (by color and edges), registration, optical flow, object and rectangle tracking, trajectories, feature prints, faces with their eyes, nose and mouth (libfacedetection), and Core ML models | What needs Apple's trained models gives no results and says so once: body and hand poses, animals, naming what a picture shows. Handwriting and text in photos are read badly, `customWords` changes nothing, and there is one candidate for each line. The outlines of eyes, lips and jaw are those of an average face, laid over five points that are really found. Masks are rougher than Apple's, and feature prints can only be compared with each other |
| Network | `NWPathMonitor`, `NWPath`, endpoints and addresses, `NWConnection` and `NWListener` over TCP, UDP and Unix sockets, TLS for connections and listeners through the system's OpenSSL 3, with the app's own check of the certificate if it wants (pinning) and client certificates, web sockets on both sides, framers that the app writes, `NWBrowser` and services of the app's own listeners, multicast groups, reports about a connection; `NetworkConnection`, `NetworkListener` and `NetworkBrowser` with `TCP`, `UDP`, `TLS`, `WebSocket`, `TLV`, `Framer` and `Coder` | Proxies (`ProxyConfiguration` is kept, not used), TLS over UDP (such a connection fails, it never sends in the clear), Bonjour beyond the app itself, framers over UDP, QUIC, how Apple marks the messages of `Coder` on the wire (ours are four bytes of length and the message), choosing an interface, TCP fast open |
| System | All of Apple's open source swift-system but `io_uring`, and the conversions between `FilePath` and `URL` | Mach ports |
| SystemConfiguration | `SCNetworkReachability` | Everything else |
| UniformTypeIdentifiers | `UTType`, about 120 system types, types declared in Info.plist | Localized names |
| CoreTransferable | `Transferable`, the Codable, Data, File and Proxy representations, direct import and export, `NSItemProvider` loading | Encoders other than JSON and property lists, history between apps. `AttributedString` travels as plain text |
| Compression | The C API, `InputFilter` and `OutputFilter`, with LZFSE, LZ4 and zlib, and with Brotli and LZMA if the system has their libraries | LZBITMAP |
| AppleArchive | Archives of folders, files and strings: encoding, decoding, extracting, converting, filters, digests, extended attributes; compressed streams with all algorithms but LZBITMAP, also from any place; custom streams and pipes. The formats follow public descriptions, and no archive made by Apple's tools has been tried | Encrypted archives, access control lists, sharing equal data between files |
| CoreGraphics | Geometry, colors in every named color space (Display P3, Adobe RGB, Rec. 2020, Lab, the HDR ones), calibrated ones and those of ICC profiles, gradients, paths, images, bitmap contexts in 8-bit gray and RGB, patterns, shadings, image masks, `CGLayer`, `CGFont` and glyphs, `CGPDFDocument` with its dictionaries, streams and drawing commands (`CGPDFScanner`), and drawing its pages, writing PDFs with real text and shapes, links, destinations and a title; reading them with PDFium | Converting pictures between color spaces, which are drawn as sRGB, passwords and outlines in PDFs it writes, 16-bit and float pixels |
| ImageIO | Reading PNG, JPEG, HEIC, AVIF, TIFF, animated GIF, PNG and WebP, Windows bitmaps and icons, also while they load; thumbnails, orientation, `CGAnimateImageDataWithBlock`; writing PNG, JPEG, TIFF, HEIC, AVIF and animated GIF and PNG; Exif, GPS, TIFF, IPTC and XMP metadata, read, written, and changed without drawing the picture again | HDR and gain maps (only the names), metadata of HEIC, AVIF and TIFF apart from the orientation, camera makers' own notes |
| Darwin | Glibc, plus Mach time, memory use, processor and thread statistics, `vm_allocate`, `sysctl`, `os_unfair_lock`, extended attributes, `OSAtomic` | `kqueue`, `copyfile`, Mach messages, details of other threads, `F_FULLFSYNC` |
| FoundationAdditions | What Linux Foundation lacks or gets wrong (sets of characters with emoji, for example), see below | nested lists and tables in Markdown |
| CoreFoundation | Strings, collections, numbers, dates, calendars, formatters, URLs, property lists, preferences, bundles, run loops with timers, observers and sources, sockets, streams over files, memory and sockets, notification centers, the string tokenizer, byte order | Plug-ins, message ports, file descriptors and registered sockets. TLS on streams. The Darwin notification center reaches only the app itself. `CFArrayGetValueAtIndex` and the like give pointers, as in Swift on a Mac; callbacks are Swift closures |
| Charts | Bar, line, area, point, rectangle, rule and sector marks, stacked or side by side; scales, axes, legends, notes, symbols, selection by touch, scrolling sideways, `ChartProxy`. Measured against Apple's charts on iOS 18 (`test-apps/15-charts-swiftui`), including what VoiceOver reads. `Chart3D` of iOS 26 with points, rules, rectangles and surfaces, turned by a finger (`test-apps/28-space-charts-swiftui`, measured on iOS 27.2 with its box, light and names). Built with SwiftUI (`scripts/build-overlays.sh`) | Selection in 3D charts, vectorized plots of functions, scrolling up and down |
| Photos | `PHAsset`, albums, folders of albums, fetching with predicates and sort descriptors, `PHImageManager` for pictures and films, saving, deleting, favorites, change observers, where a picture was taken, its caption and keywords, the history since a kept change token, Live Photos with their films (a picture and a `.mov` of the same name in the library's folder), saving and editing them | Moments by place. All changes since a token come as one, without what came and went in between. Pictures arrive once, never first as a degraded one |
| PhotosUI | `PhotosPicker` for SwiftUI (in `_PhotosUI_SwiftUI`), `PHPickerViewController` for UIKit, `PHPickerFilter`, `PHLivePhotoView`, which plays Live Photos. The pictures are in `SIM_PHOTOS`, see below | Albums, search. Screenshots, panoramas and other special kinds are never found |
| StoreKit | Products from a `.storekit` file, purchases, entitlements, subscriptions, refunds; the older `SKPaymentQueue` too; StoreKit's shop views with a plain look, with offers, policy links, sign in and restore; the rating card (`SIM_REVIEW=off` for none), and sheets to change or cancel a subscription, ask for a refund and redeem a code of the file | Receipts. Offers are accepted without checking who may have them. Purchases are kept in the app's home folder and nothing is signed by Apple |
| UserNotifications | Permission, triggers by time, date and place, pushes from `tapsim send_push`, delivered and pending lists, answers, badges; waiting ones outlive the app, but not those for a place | Silent pushes, showing a banner (a host can, see below) |
| BackgroundTasks | Registering, submitting, launching and expiring a task on request, also those of SwiftUI's `backgroundTask` (`./tapsim background_task identifier=...`) | Launching by itself |
| LocalAuthentication | `LAContext` with an answer that you choose | `LARight` and keys behind biometrics |
| CoreServices, MobileCoreServices | The older `UTType…` functions and `kUTType…` names | Everything else |
| CoreData | Compiled models, objects, relationships and delete rules, fetches with predicates and grouping, batch requests, merge policies, unique constraints, `NSFetchedResultsController`, moving a store to a new model version: inferred, by mapping models with migration policies, and in stages; persistent history with authors, tombstones and expired tokens; undo and redo, also past a save; merge policies of your own | iCloud. No comparison with Apple's yet |
| SwiftData | `@Model`, models that inherit from models, relationships, `#Predicate`, `@Query`, `@ModelActor`, unique values, migration plans, saving by itself, undo and redo, history with authors, tokens and tombstones | iCloud, unique values across a model and those that inherit from it, `willSet` in models, custom data stores |
| AppIntents | Declaring intents, entities, queries (also by property), lists of options, shortcuts, summaries and Apple Intelligence schemas (`@AppIntent(schema:)`), entities in Spotlight, running an intent with `perform()`, `Button(intent:)`. A program can list an app's intents and shortcuts and run one by name, title or spoken phrase, with parameters from text (`tapsim_shortcuts_list` and `tapsim_shortcuts_run` in the app) | Siri, the Shortcuts app and Spotlight. Questions to the person throw `needsValue`; confirmations are always given |
| Playgrounds | `#Playground` is left out of an app, as on iOS | |
| DeviceCheck | Also for Objective-C code. Reports that it is not supported, as Apple's simulator does | |
| AudioToolbox, AudioUnit | Reading and writing WAVE, AIFF and CAF files, packets of MP3 and AAC files, conversion between sample formats, rates and G.711, audio queues, system sounds, and audio units: outputs, mixers, the converter, the file player, graphs, and the system's effects (filters, equalizers, limiter, compressor, reverb, delay, distortion, speed and pitch) with their parameters. iOS's own sounds, such as a key's click, are short tones of ours. Recording hears the microphone (see below). MP3, AAC, Apple Lossless, AC-3, Opus and FLAC are decoded by ffmpeg's libraries, also as they arrive (`AudioFileStream`) | Streams of MP4 files. The effects are written from their descriptions and don't give Apple's exact samples. Instruments are silent. AUAudioUnit, MusicPlayer |
| Contacts | The contact store, fetching, saving, vCards, name and address formatters, limited access with its picker and button, groups | Change history |
| GameplayKit | Random sources and distributions, state machines, minmax and Monte Carlo opponents, graphs with path finding, entities and components, noise and its maps and pictures, agents that seek, avoid, wander, flock and follow paths, rule systems, decision trees that also learn from examples, ways around obstacles, meshes, quadtrees, octrees and R-trees, and the parts for SpriteKit and SceneKit nodes | Noise and random numbers for a seed are the same in every run, but not Apple's. Entities and graphs drawn in Xcode's scene editor aren't read from `.sks` files. Obstacles from pictures and bodies have no hollows. Obstacle and mesh graphs make plain `GKGraphNode2D` corners. Decision trees with predicates can't be saved |
| CloudKit | Containers, records, assets, zones, queries, changes with tokens, the operations, conflicts and partial errors, on a store in a file. Shares with their participants and links, and `UICloudSharingController`. `CKSyncEngine`, which sends and fetches by itself or when asked; engines in one app sync with each other. The default container is the first one in the app's entitlements. See `SIM_ICLOUD` below | Other people who join a share, pushes for subscriptions, syncing between machines, searching a record's text (`self CONTAINS`), distances in queries |
| MultipeerConnectivity | Apps on one machine find each other, connect in groups, and send messages and files. `MCBrowserViewController` and `MCAdvertiserAssistant` | Streams between peers, encryption, certificates, other machines |
| CoreML | Models run on the processor: neural networks of the older kind, ML Programs (about 170 operations, compressed weights, several functions, states that remember), regressions, trees, support vectors, nearest neighbors, scalers, encoders and pipelines, from `.mlmodel`, `.mlpackage` and the finished `.mlmodelc` folders of a Mac. Pictures as input and output, classifiers, sizes that vary, `MLMultiArray`, `MLShapedArray`, `MLTensor`, `MLModelAsset`. Training on the device with `MLUpdateTask`: the last layers of networks (SGD and Adam, with progress, cancelling and saving), and nearest neighbors. An app's own layers (`MLCustomLayer`, also those that work only with Metal) and models (`MLCustomModel`), and what a model is made of (`MLModelStructure`, `MLComputePlan`) | The cost of operations in a compute plan, and models on top of Apple's own networks: Create ML's classifiers of pictures, sounds and text. No graphics chip or Neural Engine, so large networks are slower than on a phone (MobileNet takes 0.05 seconds, YOLO26n 0.08, DeepLabV3 0.35) |
| TipKit | Tips with rules, parameters and events, how often and how long they show, what a store on disk remembers, `TipView`, `.popoverTip` (one at a time), `TipGroup`, `TipUIPopoverViewController`, `TipUIView` | Sharing between devices. `MiniTipViewStyle`'s look is from memory |
| ActivityKit | Starting, changing and ending Live Activities, their updates. They outlive the app, and the app's widget extension shows them | Showing them over the app, pushes |
| AlarmKit | Alarms at a time or on days of the week, timers, pausing, snoozing, updates, the question for permission. An alarm goes off while the app runs, as a question on the screen | Sound, the lock screen, alarms while the app is closed |
| StoreKitTest | `SKTestSession`: buying, refunding, renewing at a faster pace, asking to buy, failures that a test asks for | Checked only against Apple's documentation |
| dnssd | Registering, browsing and resolving services inside one app, looking up addresses and other DNS records such as mail servers, text records | Services of other devices |
| FileProvider | An app's domains, which stay for the next run, their folders, placeholders and errors | The files themselves: they come from the app's extension, and extensions do not run |
| CallKit | Providers, transactions, call observers and the audio session's turns | The system's call screen: nothing rings, the app answers from its own screen |
| Intents, IntentsUI | All of SiriKit's intents, answers and handlers, with callbacks or async; they keep, copy, compare and save what an app puts in. The classes of an app's own `.intentdefinition` files, and what widgets with such settings start with. Donations and shortcuts stay on disk, the sheets and the button for a voice shortcut, permission (`SIM_SIRI`), a Focus (`SIM_FOCUS=on`) | Siri and the Shortcuts app: nothing runs a shortcut or an intents extension. The numbers behind enumerations and errors are not Apple's |
| ContactsUI | A contact's card, the form for a new contact, `CNContactPickerViewController` for one person | Choosing several people or one of their numbers, editing a saved contact |
| FoundationModels | Sessions, prompts, options, errors, `@Generable` and `@Guide`, schemas made while the app runs, tools, streams of unfinished answers, transcripts that can be saved, an app's own models, profiles and instructions that change while a session runs (`DynamicProfile`, `DynamicInstructions`, `@SessionProperty`, `@SessionState`). Answers come from what `SIM_LANGUAGE_MODEL` names (see below); without it the model says that this device isn't eligible, and a session throws | Apple's model, adapters |
| VisionKit | Both scanners and `ImageAnalyzer` say that they are not supported. An `ImageAnalysisInteraction` can be added to a view and never has anything to show | Live Text, subjects |
| CoreBluetooth | Devices that `SIM_BLUETOOTH` describes are found, connected, read, written and listened to; without it managers report `.unsupported`, as in Apple's simulator | Phones that connect to the app's own peripheral, L2CAP channels |
| WatchConnectivity | A session that activates without a paired watch | Messages: they fail with `deviceNotPaired` |
| AppTrackingTransparency, AdSupport | The user is asked, or `SIM_TRACKING=allow|deny` answers. The identifier is all zeros, as in Apple's simulator | |
| CoreTelephony, MetricKit | A device without a SIM card; reports that never come | |
| PassKit | A payment sheet with a made-up card, as in Apple's simulator: the token is "Simulated Identifier" and has no payment data. Shipping, contacts, coupons, errors. Reading `.pkpass` and `.pkpasses` files, showing and keeping passes for each app, barcodes. The buttons, in UIKit and SwiftUI | Apple's logos and exact look. The signature of a pass isn't checked. Bank cards, car keys and identity cards, which need a phone's secure chip |
| WidgetKit | Timelines from all three kinds of providers, widgets in eight sizes, Live Activities with their Dynamic Island, controls. See [Widgets](#widgets) | Widgets beside the app's icon on a Home Screen, choosing a widget's settings, tinted looks, StandBy, pushes |
| Accelerate | vDSP with its Fourier and cosine transforms and filters, vForce, BLAS and the common LAPACK solvers for real numbers; vImage: scaling, turning, blending, filters, histograms, conversions, video to RGB, and pictures to and from Core Graphics, `vImage.PixelBuffer`, shears, perspective, 10 and 12 bit video; BNNS: array descriptors with all layouts, activations, reductions, best matches, matrices, gathering and scattering, and the layers for these. On one core | LAPACK for complex numbers, sparse solvers, quadrature; BNNS's convolutions, pooling, normalization, attention, training and graphs |
| MusicKit | Songs, albums, artists, playlists and the rest from the JSON of Apple Music's API, `with(_:)`, search, suggestions, charts, recommendations, recently played and lookups with the app's own developer token, `ArtworkImage`. The library with filters, sorting, sections and search, and players that play it, from a folder of sound files (see Music below). Without one, the library is empty and there is no subscription | Songs of the catalog can't be heard. No playlists in the library, and nothing can be added to it |
| CoreLocation | The device is at `SIM_LOCATION=<latitude>,<longitude>` until `tapsim set_location` moves it, at once or with a speed and course, or `tapsim follow_route` moves it along points or a GPX file; without a place it is unknown. The compass follows the course, or points where `set_location heading=…` or `SIM_HEADING=<degrees>` say (`none`: a device without a compass). Entering and leaving round regions, `CLMonitor`, service sessions. Distances follow the shape of the Earth. `CLGeocoder` finds places, addresses and cities, see [below](#places) | Beacons |
| MapKit | Real maps, drawn here from open data in light, dark, muted, satellite and tilted styles, see [below](#maps). `MKMapView` with annotations, clusters, callouts, dragging, shapes, geodesic lines, gradients, tile overlays, gestures, cameras, limits, tracking, compass and scale; `MKMapSnapshotter`; `MKGeoJSONDecoder`; place cards (`MKMapItemDetailViewController`, `mapItemDetailSheet` and the selection accessories) as sheets and bubbles; SwiftUI's `Map` with markers, shapes, camera positions, styles, controls and scopes, and the forms before iOS 17. `MKLocalSearch` and its completer, `MKDirections` by car, bicycle and on foot with steps, `MKMapItemRequest`, the geocoding requests and addresses of iOS 26, see [below](#places). Tapping places that the map itself shows. The map's own names make room for an app's markers, unless a marker travels. Views, delegates and arrays of annotations work the way Objective-C lets apps write them. Where Apple has no answer for a place, iOS says so, and so does this: no Look Around scene and no error (`MKLookAroundViewController` and the SwiftUI views say that there is none), `directionsNotFound` for public transport, no colors for traffic. Markers are balloons in the iOS 18 look and round since iOS 26. Built with UIKit, by `scripts/build-overlays.sh`; what apps see of it is made from copies of the sources, by `scripts/mapkit-interface.sh` | Satellite pictures closer than a city outside the United States, pictures for Look Around, traffic, public transport, opening Apple's Maps app |
| simd | Vectors, matrices and quaternions of `Float` and `Double`, and `simd/simd.h` for C headers that shaders and Swift share | Half precision, noise and packed types |
| CoreHaptics | Says that the device has no haptics, as the iOS simulator does; making an engine throws | Playing anything |
| CoreImage | 252 filters, whose categories, names, defaults and ranges are as on Apple's simulator: blurs, color, curves and lookup tables, all blend modes, distortions, tiles, perspective, halftones, edges, convolutions, transitions with page curls, gradients and other generators, histograms and other measures, QR codes and Code 128 bars; an app's own kernels (`CIKernel`, `CIColorKernel`, `CIWarpKernel`, `CIBlendKernel`), in Metal or in the older kernel language, `CIImageProcessorKernel`, `CIImageAccumulator`; drawing into memory, surfaces and textures (`CIRenderDestination`), the typed names of `CIFilterBuiltins`, `CIContext`. `CIDetector` reads QR codes and finds faces. Drawn on the processor | Depth maps, keystones, people and saliency masks, automatic adjustments, kernels that write to `group::destination`, `CIFilterGenerator`, detectors of other things, raw photos. Strengths and looks of many filters follow their descriptions, not measurements of Apple's; the photo effects (`CIPhotoEffect…`) only resemble them |
| AuthenticationServices | Web sign-in asks and then shows the page in a sheet, as on iOS, and hands the callback address to the app. It needs a browser, like WebKit. Sign in with Apple, passwords and passkeys end as if the person had closed the sheet, and `tapsim logs` then names the setting that makes them succeed (other frameworks that need a `SIM_` setting do the same). `SIM_PASSKEYS=1` answers for the person: it makes real passkeys (P-256), keeps them in the app's Library, and signs in with them, so a test server can check them. `SIM_APPLE_ID=<user identifier>` makes Sign in with Apple succeed with an unsigned token. The button, without Apple's logo; `SignInWithAppleButton` | Showing a sheet for passkeys or Sign in with Apple; security keys; passwords from a password manager |
| SafariServices | `SFSafariViewController` with its bars, colors, delegate and Done, showing the page through WebKit; back, forward, reload, share | Reader, and bars that fold while scrolling. Reading List forgets, content blockers are off |
| WebKit | `WKWebView` on headless Chromium: loading pages, HTML, data and files, both delegates, scripts and messages both ways, scheme handlers, cookies, history, observing, snapshots, PDF, find, touches, scrolling, typing and sound; links, buttons, fields and texts of a page are in the accessibility tree, so `tapsim tree` lists them and `tapsim tap` finds them by name; iOS's fonts have the same stand-ins as in native text | Downloads, content rules, menus of `<select>`, link previews, content worlds of their own, SwiftUI's `WebView`. Pages look as Chromium draws them, not as Safari does |
| WebKit with SwiftUI | `WebView` and `WebPage`: loading, events of each navigation, history, title and progress to watch, deciding about links, scripts, swipes back and forward | Dialogs, scheme handlers, form info, exporting, find and scroll positions. A page with a background of its own keeps it |
| QuickLook | `QLPreviewController` and `.quickLookPreview` for images and plain text; other files show name and size | PDF and Office files, editing |
| MessageUI | `canSendMail()` and `canSendText()` are false, as on a new simulator. Shown anyway, the pages list the draft and can be cancelled | Sending |
| CoreMedia | `CMTime`, `CMTimeRange` and their functions, block buffers, sample buffers, format descriptions of sound, pictures and H.264, attachments, queues of buffers with their triggers, the machine's clock, timebases | Timers of timebases |
| IOSurface | Picture memory with planes, attachments and an ID, which Metal textures and pixel buffers can share | Surfaces from other processes |
| CoreVideo, VideoToolbox | Pixel buffers in memory or on an IOSurface (all uncompressed formats; those with Apple's own compression in plain memory), room around a picture, pools with limits, attachments, descriptions of formats, the typed buffers of iOS 26 (`CVMutablePixelBuffer`, `CVReadOnlyPixelBuffer`) and attachments of iOS 27; pictures from buffers, scaling, turning and changing the format, Metal textures that share a buffer's memory. Core Image, Vision and Core ML take them | Compressed video needs the libavcodec that comes with ffmpeg: VideoToolbox makes H.264 (one picture out for each that goes in, no B frames) and reads H.264, HEVC, MPEG-4, AV1 and VP9. JPEG always works. Making HEVC, several passes and frame processors don't |
| AVFoundation | Players, queues and loopers that show real frames in `AVPlayerLayer`, an app's own frames in `AVSampleBufferDisplayLayer` and its own sound in `AVSampleBufferAudioRenderer`, `AVAudioConverter` to and from AAC, Apple Lossless and Opus (needs ffmpeg 5.1 or newer for making packets), assets with tracks and metadata, resource loaders, thumbnails, export, audio sessions, audio players with levels, loops and speed, recorders, speech with an English voice, `AVAssetReader` and `AVAssetWriter` for frames, sound and notes with times, a player's frames as pixel buffers for Metal (`AVPlayerItemVideoOutput`), video compositions with layers, Core Image filters or an app's own compositor, volumes over time (`AVAudioMix`), movies put together from clips (`AVMutableComposition`: ffmpeg makes a file of them before they play). Files are read and written with `ffmpeg` | The sound of streams that an app's own resource loader serves, speech in other languages (it takes its time in silence), cameras and microphones in a capture session (as in Apple's simulator, apps find no camera), animations of layers over an exported video, audio taps, readers that hand out samples still compressed |
| AVFAudio, CoreAudio, CoreAudioTypes | The audio engine: formats, buffers, conversion, reading files that ffmpeg knows, writing WAVE, AIFF, CAF and M4A files with plain samples, AAC or Apple Lossless, piece by piece, player, mixer, source and sink nodes, taps, rendering by hand, equalizer, delay, reverb, distortion, speed and pitch, a sampler that plays the app's sound files or a sound of ours, an environment with rooms that places sounds around the listener, and audio units as nodes: the system's and an app's own `AUAudioUnit` classes. 208 of the 233 tests of AudioKit pass, 9 skip themselves, and the sound of players, mixers and sources is the same to the bit. The input node hears the microphone (see below) | Sound banks, compressed buffers, ramps of scheduled parameters (they are applied at once). Effects sound like Apple's in kind only |
| Speech | `SFSpeechRecognizer` and iOS 26's `SpeechAnalyzer` hear `SIM_SPEECH`, word by word, with its transcriber, dictation, speech detector and the time of each word | Understanding speech: without `SIM_SPEECH` it is not available |
| EventKit | Calendars, events with repetition, reminders, saving in batches, access levels, in a file of the app | Sharing between apps, attendees, moving single days of a repeating event inside its row, EventKitUI |
| EventKitUI | An event's page, the form that adds and changes one, with repeating, alerts and calendars, and the list of calendars to choose from | People to invite, time zones, custom repeating |
| CoreLocationUI | `CLLocationButton` and SwiftUI's `LocationButton`; a tap asks as CoreLocation does | Access that ends when the app is left |
| QuickLookThumbnailing | Pictures of images, PDFs and text, and a sheet of paper with the extension for all others | Films, and thumbnail extensions |
| Spatial | Points, sizes, boxes, rays, rotations, affine and projective transforms and poses, for `Double` and `Float` | `CoordinateSpace3D` and conversions between views |
| HealthKit | Units, samples, workouts and their builder, permissions, every kind of query with updates, statistics by interval, the async queries, activity rings added up from the samples, workout routes, heartbeats, electrocardiograms, hearing tests, prescriptions, moods, questionnaires, documents, live workouts and their builder with made-up readings, in a file of the app | Clinical records from a hospital, workouts mirrored from a watch, a switch for each type when it asks, waking the app |
| JavaScriptCore | Contexts, values, Swift functions as JavaScript functions, promises, exceptions, on [QuickJS](https://github.com/quickjs-ng/quickjs) | `JSExport` members, the C API, `Intl`, Safari's exact error texts, blocks cast to `AnyObject` |
| GameController | On-screen controllers (`GCVirtualController`) with sticks, direction pad and buttons, which connect and report as real ones do; controllers made by the app; elements by name, snapshots | Real controllers, keyboards and mice; Apple's look of the on-screen controls |
| CFNetwork, Accounts | The system's proxy settings; HTTP messages (`CFHTTPMessage`), also from pieces; `CFHost`, waiting or with a client; an account store that is empty, as since iOS 11 | Digest authentication, how hosts are reached, FTP and HTTP streams in C |
| PushKit, AdServices | Registries and attribution that never get a token, as in Apple's simulator | |
| MediaToolbox | `MTAudioProcessingTap`: an app hears and changes what a player plays, as stereo at 48 kHz | Everything else (only the names) |
| AVKit | `AVPlayerViewController` with simple controls, SwiftUI's `VideoPlayer`, `AVRoutePickerView` | Picture in picture, which apps are told isn't supported |
| Metal, MetalKit | Drawing and computing on the processor, with the engine in `objc-frameworks/`: buffers, textures of most kinds, also compressed ones (ASTC, BC, ETC2, PVRTC), render, compute and copy passes, argument buffers, function constants, heaps, events, loading files into buffers and textures (`MTLIO`, only files packed here), shaders compiled while the app runs. Metal 4 (which Apple's own simulator lacks): queues, command buffers and allocators, argument tables, `MTL4Compiler`, render and compute encoders, counter heaps, texture view pools, tensors (`MTLTensor`), pipelines specialized from others; the device reports it unless the simulated iOS is older than 26. `CAMetalLayer`, `CAMetalDisplayLink`, `MTKView`, `MTKTextureLoader` (also KTX and PVR files), `MTKMesh`. Needs `TAPSIM_METALC` and `TAPSIM_CLANG` in the environment to compile shaders, which `./tapsim` sets | Mesh shaders, ray tracing and tessellation: their names are there, and asking for them fails as on a device without them. PVRTC, HDR kinds of ASTC, and reading a compressed texture back. Bright (HDR) colors are cut to white |
| ModelIO | Reads `.usdz`, `.usdc` and `.usda` files (meshes, materials, skeletons, movement, cameras, lights, references, variants), which agree with the format's own library on all our samples, OBJ with its materials, STL and PLY, and writes OBJ and STL; boxes, spheres, cylinders, cones, capsules, planes and icosahedra; with the same points and triangles as Apple's; vertex layouts, normals, tangents, transforms, noise and other made-up textures, animated values, transform stacks, cameras | Alembic files, writing USD files, MaterialX, subdivision surfaces in USD files (drawn as their cage), light baking, voxels. |
| MetalPerformanceShaders | Blurs, convolution, edges, median, thresholds, morphology, scaling, pyramids, arithmetic, histograms and statistics on textures, matrix products and decompositions, random numbers, and the layers of trained networks (`MPSImage`, convolutions, pooling, neurons, normalization, upsampling, reductions, padding, `MPSNNGraph`), arrays with up to 16 dimensions (`MPSNDArray`), the gradients of all layers, losses, optimizers (SGD, RMSProp, Adam) and training networks built from nodes, also of YOLO networks, with the numbers of Apple's simulator, recurrent layers (RNN, GRU, LSTM) with training, 2 and 4-bit arrays, binary convolutions, `MPSTemporalAA` and `MPSSVGF`, on the processor | Ray tracing; wide Gaussian blurs are off by less than 1% |
| MetalPerformanceShadersGraph | `MPSGraph` on the processor: arithmetic, comparisons, reductions, matrix products, reshaping and slicing, gathering and scattering, sorting, convolutions, pooling, resizing, normalization, recurrent layers (RNN, LSTM, GRU), Fourier transforms, random numbers, quantized and sparse arrays, if, for and while blocks, variables, gradients, losses and optimizers, compiled graphs | Metal 4 tensors, reading Core ML packages and `.mpsgraphpackage` files made by Apple. A given seed draws other numbers than on Apple's simulator, while a given state draws the same |
| SceneKit | Nodes, geometry (every basic shape, `SCNText`, `SCNShape`, your own vertices), materials with textures and normal maps (Blinn, Phong, Lambert, constant, physically based), lights with shadows, fog, cameras, constraints (also inverse kinematics, soft following, sliding and seeing past walls), actions, transactions, Core Animation's basic and keyframe animations of nodes, colors, lights and lenses, animation players, bones (`SCNSkinner`), shape changes (`SCNMorpher`), particle systems, also from Xcode's `.scnp` files, hit tests, camera control, `SCNRenderer`, `.scn` files as Xcode's scene editor makes them, Collada models (`.dae`) and USD models (`.usdz`, `.usdc`, `.usda`) with their materials, bones, shape changes and animations, `.obj` files, `SCNReferenceNode`, sky boxes, reflections and light from a surrounding picture, physics with Bullet (bodies, contacts, joints, vehicles, fields, ray and sweep tests), sounds, which are equally loud from everywhere, SwiftUI's `SceneView`, models to and from Model I/O, writing `.obj` and `.stl` files. Drawn on the CPU | Shader modifiers, writing `.scn` and `.usdz` files, `SCNFloor`'s mirror, bones and shape changes in `.scn` files. How fast particles slow down and which property animations scale was not compared with Apple, depth of field and the other camera effects. A lit, textured ball matches a picture from Apple's simulator, 98% of its pixels to within one step in 255. Other looks were written from the documentation, also which way round a sky box is |
| RealityKit | Entities and components, your own components and systems, ready-made and own meshes, also `LowLevelMesh`, simple, unlit and physically based materials, lights, light from a picture (one for the whole scene), particle emitters, sound from the place of an entity (files, buffers, groups and sound the app computes), cameras, scene events, queries, ray casts, collisions, triggers, physics, pins and the joints between them (hinges, drawers, balls, ropes, fixed and custom ones), entities that follow a pin, transform, orbit and sampled animations, models from `.usdz`, `.usdc` and `.usda` files as a tree or as one, with skeletons, blend shapes and their animations, which also play on another model with the same joints, one animation fading into the next, `ARView`, entity gestures, `RealityView` with camera controls. Drawn by our SceneKit, not compared with Apple's pictures | Reading `.reality` and `.rcproject` files (loading throws), lights, cameras and Reality Composer Pro's components in USD files, a camera or tracking (plane and image anchors stand at the origin), inverse kinematics, reverb, particles in the look of Apple's ready-made emitters (Apple doesn't publish their values, so ours are our own), portals, Shader Graph and custom shaders |
| SpriteKit | Nodes, sprites, shapes, labels, actions, physics with contacts, joints and fields (Box2D), particles, crop and effect nodes, warped sprites, cameras, textures and `.atlas` folders, transitions, touches, `.sks` scenes and particle files, sounds and `SKAudioNode`, SwiftUI's `SpriteView`. Drawn on the CPU | Tile maps, lights, shaders and filters of effect nodes, warped effect nodes, sounds that depend on their place; actions stored in scene files |
| MediaPlayer | The music library with queries, players, the picker, from a folder of sound files (see Music below), now playing info and remote commands (`tapsim now_playing` shows and sends them), `MPVolumeView` | Songs of the store can't be heard, playlists |
| CoreText | Fonts, descriptors, the font manager, lines, runs, truncation, justification, typesetters and frames, small text above other text (`CTRubyAnnotation`), on the renderer | Vertical text, font features and variations, cascade lists. Tables, glyph counts and units per em are only known for fonts that the app brings along. Run delegates are never freed, because Linux Foundation leaks the attributes of attributed strings |
| NaturalLanguage | `NLLanguageRecognizer` for 58 languages, `NLTokenizer`, token types, language, script and an app's own word lists (`NLGazetteer`) from `NLTagger`, sentiment from a short list of English words, `NLEmbedding` for an app's own vectors | Word classes, names, lemmas, Apple's own word and sentence vectors, files made with Create ML. The language is guessed from scripts, letters and common words, not by a trained model: short texts go wrong more often than Apple's, and the probabilities are different |
| SoundAnalysis | Analyzers for files and streams, with observers, windows and overlap. The built-in classifier hears silence and what `SIM_SOUNDS` names (see below). An app's own Core ML model is given the sound it asks for | Telling sounds apart: Apple's classifier of 303 sounds isn't here |
| Accessibility | Formulas, extra content, charts described for a screen reader, names of colors (our words), uncontracted English braille both ways, maps for braille displays. `AccessibilityNotification._lastPosted` tells a test what an app announced | Screen readers and other assistive features: the settings are those of an iPhone without any. Braille of other languages, contracted braille, live audio graphs |
| WorkoutKit | Planned workouts with steps, goals and alerts, saving them (in our own format), which activity takes which goal, a schedule that stays on disk. `SIM_WORKOUTS=denied` refuses permission | A watch: opening a workout says that none is paired. No preview sheet |
| Messages, Social | Stickers with Apple's limits, moving ones, the sticker browser; an iMessage app's conversation, which stays in the app (`_begin`, `_send`, `_receive` play the part of Messages). The sheet of a share extension with its rows, and requests to servers | The Messages app itself, critical messages; accounts of social networks, which iOS removed |
| MediaAccessibility | Caption settings that an app can read, change and watch, with four ready styles; audio descriptions; `SIM_CAPTIONS`, `SIM_CAPTION_STYLE`, `SIM_AUDIO_DESCRIPTIONS` | Changing the look in a Settings app. The styles are written from descriptions and not compared with an iPhone |
| Translation | Sessions, configurations, requests and `LanguageAvailability`, and with SwiftUI `translationTask` and `translationPresentation` | There are no language models: every pair of languages is unsupported and sessions throw `unsupportedLanguagePairing`. The sheet shows the text and says so |
| Symbols | Every SF Symbols effect and its options, as values | Playing them, which is up to SwiftUI and UIKit: read `configuration` |
| ObjectiveC | Associated objects, names and parents of classes | Methods: looking one up finds nothing, so apps that swap methods leave them alone. A line on the error output says so |
| MachO | The list of loaded images | Everything about the Mach-O file format |
| `GameKit` | One player: signing in, scores, leaderboards, achievements, saved games, their screens, the access point and banners. `SIM_GAME_CENTER=<name>` signs that player in; without it, signing in fails | Matches, turns, challenges, voice, friends. Titles and pictures from App Store Connect: a leaderboard's title is the last part of its ID |
| `WeatherKit` | `SIM_WEATHER=<condition>[:<degrees Celsius>]`, such as `rain:12`, makes up a weather: now, by the minute, hour and day, alerts, averages. Sun and moon times are computed for the place. Without the setting requests throw, as for an app without the permission | Apple's real forecasts. Moonrise and moonset are rough |
| `PencilKit` | Drawing with a finger in `PKCanvasView` (two fingers scroll), eight inks, both erasers, the lasso, undo, dark mode, `PKDrawing` as pictures and data, `PKToolPicker` with colors and widths | Apple's look of the inks (ours are plain lines) and its file format: a drawing from a phone can't be read. The ruler only switches on and off. Reading handwriting |
| `PaperKit` | `PaperMarkupViewController`: drawing, erasing, the lasso, shapes, lines with arrows, text boxes, pictures, links and magnifiers that can be moved, stretched, turned, styled, copied and undone; pins (`MarkupAdornment`), zoom, feature sets, saving and drawing of `PaperMarkup`, and `MarkupEditViewController` behind a plus button | Apple's exact look and its file format: saved paper can't be exchanged with a phone. The ruler doesn't show, and handwriting isn't read |
| `PHASE` | Sources, listeners and walls in a scene, with distance, direction, shapes and materials; trees of samplers, containers, switches, random and blended nodes with parameters that change; channel, ambient and spatial mixers, echoes of the 12 rooms; groups, presets and duckers; push and pull streams; seeking, culling, and engines that the app updates itself | Apple's exact loudness: its numbers for materials, rooms and calibration aren't public, so these are our own. Head tracking, and the shape of somebody's own ears |
| `TouchController` | Buttons, switches, thumbsticks, throttles, touchpads and direction pads that Metal draws over a game and that answer as a `GCController`; highlights, colliders for half of the screen, labels of an app's own, automatic places | Apple's look of the ready-made pictures: ours are drawn here |
| `GLKit` | The vectors, matrices, quaternions and matrix stacks. `SceneKit` brings them along. `GLKView` and `GLKViewController` keep time | Drawing: there is no OpenGL ES, so the views stay empty |
| `TabularData` | Tables: CSV and JSON files, typed columns, filters, sorting, joins, groups, summaries, printing | `SFrame` files |
| `CoreMIDI` | Clients, ports, virtual sources and destinations, MIDI 1.0 and 2.0 packets with conversion both ways, properties, notifications, thru connections. `SIM_MIDI="60 64 67"` adds a keyboard that plays these notes | Other apps and devices, the network session's traffic, capability inquiry. Bank and parameter controls of MIDI 1.0 are not joined into the single messages of 2.0 |
| The other frameworks in `scripts/services.txt`, about 125 | Their names, so that apps build. See [Frameworks for things that are not here](#frameworks-for-things-that-are-not-here) | What they do on a device |
| `IOSurface` | Surfaces in memory with their planes, properties, locks and use counts, found by their ID in the same app | Sharing them with other apps |
| `notify` | Posting, states, checks and all ways of being told, within the app and together with `CFNotificationCenterGetDarwinNotifyCenter` | Other apps, and the system's own notifications |
| SQLite3, zlib, libxml2 | The system's libraries under Apple's module names. SQLite is our own build, with snapshots, `uuid()`, `uuid_str()` and `uuid_blob()`, as Apple's has. libxml2 needs `libxml2-dev` when these are built | |

## Worth knowing

- **Foundation.** These modules use the Foundation that comes with Swift for Linux, which hides its CoreFoundation types. So
  `CFString` is another name for `NSString` here, `CFDictionary` for `NSDictionary`, and so on. `query as CFDictionary` works in
  files that import CoreFoundation, Security or another module that re-exports it. On Apple's systems, Foundation alone is enough.
- **Keychain.** Items are in `Library/Keychains/simulator-keychain.plist` in the app's home folder. The file is not encrypted.
  Access groups and accessibility are stored and matched, but never cause a refusal.
- **Trust.** The authorities are the ones in this machine's `/etc/ssl/certs`, or in the file that `SSL_CERT_FILE` names.
<a id="maps"></a>
- **Maps.** A map of the world with countries, main roads and 34,000 cities is built in and needs no network. From about the scale of a
  county on, detail comes from open map servers. The server sees a generic client name, which tiles, squares of the map, are asked for, and your IP address. It never sees the app's
  name, its pins or its shapes. Tiles are kept in `~/.cache/tapsim/maps` for 30 days, up to 500 MB. `SIM_MAPS` chooses the source:
  - not set: [OpenFreeMap](https://openfreemap.org), or [Overture Maps](https://overturemaps.org) where that can't be reached. Overture publishes its tiles for looking at its data, not for heavy use, so set a source of your own for that.
  - `openfreemap` or `overture`: only that one.
  - `none`: only the built-in map, and no requests. `SIM_NETWORK=none` does the same.
  - `https://…`: your own server, as a TileJSON, an address with `{z}`, `{x}` and `{y}`, or a `.pmtiles` file. It must send vector tiles in the
    OpenMapTiles or Protomaps layout. Keys go into the address.
  - `/path/city.pmtiles`, or `file:///path/{z}/{x}/{y}.pbf`: files on this machine.
<a id="satellite"></a>
- **Satellite pictures.** Only when an app shows a satellite or hybrid map, pictures come from two open servers: [NASA's GIBS](https://nasa-gibs.github.io/gibs-api-docs/)
  for the whole world, sharp down to about a region, and the [USGS National Map](https://www.usgs.gov/faqs/what-are-terms-uselicensing-map-services-and-data-national-map) for the United States, down to
  single houses. They see the same as a map server does: a generic client name, which squares are asked for, and your IP address. The pictures are kept like map tiles, and the map names who made them. Neither is asked
  when `SIM_MAPS` names a source of your own. `SIM_MAP_IMAGERY` changes this:
  - `none`: no pictures, plain colors show instead.
  - `https://…/{z}/{x}/{y}.jpg | Who made them`: your own server, or a folder as `file:///…`. More can follow after `; `, for squares that the first doesn't have.
<a id="places"></a>
- **Places and routes.** Searches, addresses and directions are worked out on this machine from the same tiles as the map, so names, addresses and routes
  differ from Apple's. What a person types is sent nowhere. The map server sees only which tiles are fetched: those around the place that is searched, and those along a route.
  A search looks a few kilometers around its region; cities, countries, large airports and about 200 famous places are built in and are found from everywhere, also with `SIM_MAPS=none`. How much
  is known about a place depends on the source: Overture has phone numbers and web pages, OpenFreeMap has not. Travel times come from the kind of road, not from traffic.
  - `SIM_MAP_SEARCH=https://…`: your own [Photon](https://github.com/komoot/photon) server for searches and addresses. It gets the text and the place on the map.
  - `SIM_MAP_ROUTES=https://…`: your own [OSRM](https://project-osrm.org) server for directions. It gets both ends of the route.
  - `SIM_MAP_ANSWERS=/path/answers.json`: made-up answers for tests, read again for each question. What the file doesn't answer is worked out as usual, and `{"error": true}` makes every question fail.

    ```json
    {"search": {"coffee": [{"name": "Tea House", "latitude": 37.33, "longitude": -122.01, "street": "5 Main St", "city": "Cupertino", "region": "CA", "country": "US", "category": "Cafe", "phone": "", "url": ""}], "*": []},
     "reverse": [{"street": "1 Home Rd", "city": "Cupertino", "latitude": 37.32, "longitude": -122.02, "radius": 200}],
     "routes": [{"from": [37.32, -122.02], "to": [37.33, -122.01], "transport": "driving", "name": "Main St", "distance": 1200, "time": 300,
                 "points": [[37.32, -122.02], [37.33, -122.01]], "steps": [{"instructions": "Turn left", "distance": 1200, "points": []}]}]}
    ```

    `"*"` answers all other searches. `from`, `to` and `transport` (`driving`, `walking`, `cycling`) say which questions a route is for, within 500 meters, and can be left out.
- **Network state.** `SIM_NETWORK=none`, `wifi`, `cellular` or `ethernet` makes an app see that kind of connection. It does not
  block traffic. The machine's own connection goes by a phone's name for Wi-Fi, `en0`, also in `getifaddrs`.
- **Dynamic types.** The identifier of a type for an unknown extension looks different from the one an iPhone makes.
- **FoundationAdditions** is not a module of Apple's. It holds what Apple's Foundation has and Linux Foundation lacks: formatters for
  durations, relative dates, lists, units and names; `UndoManager`; `String(localized:)` with plurals; Markdown in `AttributedString`;
  `NSDataDetector`; `NSItemProvider`; `NSUserActivity`; `NSFileCoordinator`; shared app folders; weak collections; associated objects;
  memory pressure and more. Import it in every file with `-Xfrontend -import-module -Xfrontend FoundationAdditions`, so that code that only
  says `import Foundation` compiles. It uses public Foundation API and ICU only.
- **Changed methods.** `FoundationAdditions/MethodFixes.swift` replaces a few methods of Linux Foundation's classes when it is loaded:
  reading `streamError` without an error and setting `Progress.totalUnitCount` back to 0 stopped the program, and whole numbers in
  `NSNumber` were written as "1.0". Subclasses that an app defines keep the original methods.
- **Web sockets.** Linux's libcurl has none, so `URLSessionWebSocketTask` always failed. `FoundationAdditions/WebSocket.swift` replaces the task's
  methods and speaks the protocol over the Network module, for `ws://` and `wss://`, with the proxy that `https_proxy` or `http_proxy` names.
  `libNetwork.so` has to lie next to `libFoundationAdditions.so`. Errors carry Apple's numbers: 57 after the close, 40 for a message above
  `maximumMessageSize`. Redirects, authentication challenges and compression are missing.
- **URLSession** is Linux Foundation's. It doesn't report metrics or resume data, doesn't ask the app about a server's certificate, and
  asks for a new body stream on the wrong queue. Alamofire's tests against its own server show these gaps and few others.
- **Predicates.** `NSPredicate(format:)`, `NSExpression` and `NSSortDescriptor(key:ascending:)` work on dictionaries, on managed
  objects, and on Swift objects by the names of their stored properties, computed properties excepted. Linux Foundation does not show
  the format of a predicate, so use `_format` where Apple's code reads `predicateFormat`.
- **Revoked certificates.** Nothing asks whether a certificate was revoked. A policy with `kSecRevocationRequirePositiveResponse`
  therefore always fails, and other revocation policies pass.
- **Plurals.** `out/shadow/FoundationShadow.swift` has to be compiled into every module of an app that imports Foundation. A name in
  the module itself wins over Foundation's, which is how `NSLocalizedString`, `String.localizedStringWithFormat` and `String(format:)`
  reach the versions here. Linux Foundation's own crash on a key in a `.stringsdict`. The rules are read from `<table>.plurals`, as
  `simbuild` writes them, or from the `.stringsdict`.
- **Compared with Apple.** `Tests/compare-foundation.py out` runs `test-apps/scripts/foundation-probe.swift` here and compares the text
  with what Apple's Foundation gave on a Mac. All but a handful of about 4,600 cases are the same; the rest are listed in the script.
- **Photos.** `_PhotosCore` has what Photos and PhotosUI share: one folder that stands for the device's library. It is the folder in
  `SIM_PHOTOS`, with folders inside it, and `add` saves into it. Without it, eight drawn pictures go into `Photos` in the app's home folder.
  `UIImagePickerController` and `UIImageWriteToSavedPhotosAlbum` use the same folder. Folders in it are albums; favorites and albums that the app makes
  are noted in `.tapsim-photos.json` there. `SIM_PHOTOS_ACCESS=allow|deny|limited` answers the question for access.
- **FileWrapper and counted words.** `FileWrapper` holds files, folders and links. `startAccessingSecurityScopedResource` always allows.
  `_Inflection` gives the English form in `^[3 song](inflect: true)`; SwiftUI's `Text` uses it, and other languages keep the word as it is.
- **Settings for FoundationAdditions.** `SIM_THERMAL_STATE=fair|serious|critical`, `SIM_LOW_POWER_MODE=1`, and
  `SIMULATOR_SHARED_CONTAINERS`, a folder for app groups that several apps share. Posting `SimulatorMemoryPressure` to the default
  notification center, with 1, 2 or 4 under "event", sets off memory pressure sources.
- **Permission.** The first time an app asks for location, contacts, calendars, reminders, photos, the camera, the microphone, music, tracking, speech, motion and fitness, or notifications,
  the system's question appears, with the reason from the app's Info.plist. The answer stays until the app is removed. The settings here answer
  without a question; `SIM_LOCATION` with a place means yes, also for later starts without it, and `SIM_LOCATION=deny` no, and `SIM_CAMERA=allow|deny` answers for the camera.
  Apps made only of SwiftUI can't show the question yet, and there the answer is yes.
- **Camera.** As in Apple's simulator there is none, unless `SIM_CAMERA=/path/to/file` names a picture or a video. A back and a front camera then
  see it, a video over and over: preview layers, frames, photos, movies, QR codes and barcodes (`AVCaptureMetadataOutput`, and VisionKit's `DataScannerViewController`) work with it. The file is what
  an upright phone sees, so 9:16 fits best; one of a very different shape is shown whole, on gray. Zoom works, and `tapsim rotate` turns the camera with the phone; light and focus change nothing.
  Set it while building too: files that use a camera are then built as for a device, because many apps leave theirs out of simulators.
- **Motion.** As in Apple's simulator there are no sensors, unless `SIM_MOTION=x,y,z` says which way is down, seen from the phone (`0,-1,0` is
  upright, `0,0,-1` flat on a table). It can also name a file with these three numbers, which is read again when it changes, so an app can be
  tilted while it runs. Accelerometer, gyroscope and device motion follow; the compass belongs to CoreLocation. With a `SIM_CAMERA` they work too, and follow
  `tapsim rotate`; `SIM_MOTION=none` turns that off.
- **Alarms.** An app's question for alarms is shown once; `SIM_ALARMS=allow` or `deny` answers it.
- **Microphone.** `SIM_MICROPHONE=allow|deny` answers the question. The microphone then hears silence. `SIM_MICROPHONE=/path/to/file` says yes
  and lets apps hear that sound file, from its start each time something begins to listen, and silence after it.
- **Music.** `SIM_MUSIC=allow|deny` answers the question for the music library, which is empty. `SIM_MUSIC=/path/to/folder` gives access to the user's music, which is then the sound files in that folder, with the titles, artists,
  albums and covers in them. MediaPlayer and MusicKit find and play them. There is no subscription, so songs from Apple Music fail as on a device
  without one. `SIM_MUSIC=authorized` gives access to an empty library and a subscription: songs from Apple Music count as played, without a sound.
- **Sound.** Everything that an app plays goes through `SimSound` (Sources/SimSound, a small C library that Objective-C code can use too;
  its header says how). One thread mixes it, 100 times a second, and sends it to the viewer, which plays it in the browser and puts it in
  recordings. Without the viewer, sounds take their time and nobody hears them. `Tests/Support/Ear.swift` listens in tests.
- **Passkeys.** `SIM_PASSKEYS=1` creates and uses passkeys without asking. They are in `Library/Passkeys.json` of the app.
- **Siri.** `SIM_SIRI=authorized|denied` answers the question for permission. `SIM_FOCUS=on|off` says whether a Focus is on, and lets the app know.
- **Taps.** `MTAudioProcessingTap` gets a film's sound before the player's volume, in an `AVAudioMix`: left and right as 32-bit floats at 48,000 a second.
  In a composition it gets all tracks at once. Readers and exports leave it out.
- **Calls and headphones.** `tapsim audio_event event=call_start` pauses players, films, engines and recorders, posts the audio session's interruption and
  keeps the app silent until `call_end`. `headphones_in` and `headphones_out` change the session's route, and taking them out pauses films.
- **Speech.** `SIM_SPEECH="open the door"` is what a listener hears, one word each fifth of a second once the app sends sound.
  `SIM_SPEECH=deny` refuses permission.
- **Sounds that apps recognize.** `SIM_SOUNDS="laughter@2-4:0.8,speech"` is what Sound Analysis hears: names, and if you like the seconds and how sure it is.
  Silence is recognized by itself, and an app's own model gets the real sound.
- **Captions.** `SIM_CAPTIONS=on|off|automatic`, and `SIM_CAPTION_STYLE=classic|large|outline|transparent` or
  `"size=2,color=FFFF00,background=000000,opacity=0.5,edge=dropShadow"`. `SIM_AUDIO_DESCRIPTIONS=1` asks for spoken descriptions.
- **Calendars.** `SIM_CALENDAR=allow|deny|write-only` answers the question for access.
- **Health.** An app's question for access is shown once; `SIM_HEALTH=allow` or `deny` answers it. `SIM_HEALTH_PROFILE="born=1990-05-04,sex=female,blood=O+,skin=2,wheelchair=no"` says who the person is, and what it leaves out isn't set. `deny` refuses what an app asks to write. As on a phone, the app isn't told what it may not read.
- **iCloud.** `SIM_ICLOUD=1` signs in to a stand-in that keeps its records in the app's `Library/Caches/CloudKit`, and
  `SIM_ICLOUD=<folder>` keeps them there, so that they outlive the app. Without it there is no account, as in a new simulator.
  iCloud Drive comes with it: `FileManager.url(forUbiquityContainerIdentifier:)`, documents that are there at once, and `NSMetadataQuery`.
- **Devices nearby.** All apps of one user on a machine are near each other. `SIM_NEARBY=<folder>` makes a group of its own, and
  `SIM_NEARBY=none` finds nobody.
- **Settings for the services.** `SIMULATOR_STOREKIT_CONFIG` names the `.storekit` file (without it, the one that the Xcode scheme names, or one inside the app), and `SIM_STOREKIT_PURCHASE=cancel|pending|fail`
  changes how a purchase ends. The first request for notifications asks the user, as on iOS; `SIM_NOTIFICATIONS=allow` or `deny` answers it without a question. `SIM_BIOMETRY=face|touch|none|unenrolled` and
  `SIM_AUTHENTICATION=succeed|fail|cancel|fallback` answer `LAContext`.
- **Contacts** live in a vCard file in the app's home folder. `SIMULATOR_CONTACTS` names a `.vcf` file to start with; otherwise there
  are none. `SIM_CONTACTS=allow|deny|limited` answers the question for access.
- **Language model.** `SIM_LANGUAGE_MODEL=sample` answers with values that fit what the app asked for. A `.json` file holds answers for a test:
  `{"answers": [{"when": "weather", "call": {"getWeather": {"city": "Rome"}}, "say": "Sunny"}], "otherwise": "Hello"}`, where `when` is part of the
  prompt, `call` runs a tool of the app first, and `"error": "guardrail"`, `"context"` or `"rate"` makes a request fail. An address such as
  `http://localhost:11434/v1` sends prompts to a server that speaks the chat completions protocol, with `SIM_LANGUAGE_MODEL_NAME` and `SIM_LANGUAGE_MODEL_KEY`.
- **Locale.** Linux Foundation always says `en_001`, which gives "18 Mar 2025". `scripts/build-foundation.sh out` builds one of its
  libraries again from the same source with `patches/swift-foundation-locale.patch`. Apps that find that copy first start in `en_US`, or in what
  `-AppleLocale` and `-AppleLanguages` or `SIM_LOCALE` and `SIM_LANGUAGES` (separated by commas) say. That copy can also compare texts without regard
  to case, accents or width when they hold letters outside ASCII, where Linux Foundation stops the program. `./tapsim setup` does this.
- **Services and the host.** These use the default notification center. The modules post `SimulatorNotificationPresented`,
  `SimulatorReviewRequested`, `SimulatorReviewAnswered` with "stars" and `SimulatorBackgroundTaskCompleted`. A host posts `SimulatorNotificationTapped` with "identifier", and maybe
  "action" and "text", and `SimulatorBackgroundTaskLaunch` or `SimulatorBackgroundTaskExpire`.
  A host in C looks these up with `dlsym`: `tapsim_set_location`, `tapsim_move` (with speed and course), `tapsim_set_heading`,
  `tapsim_follow_route`, `tapsim_is_loading` (what a picture of the screen should wait for), `tapsim_receive_push`, `tapsim_on_banner`, `tapsim_answer_banner`,
  `tapsim_answer_banner_text` and `tapsim_banner_details` (picture and actions, as JSON).
- **SwiftData** needs two more flags: `-plugin-path out/plugins` for its macros, and `-Xfrontend -enable-cross-import-overlays`, so that
  a file that imports SwiftUI too gets `@Query` and `.modelContainer`. The second flag also gives AppIntents `Button(intent:)`. Those are in modules of their own, made by
  `scripts/build-overlays.sh out <SwiftUI folder>`. Run that again after every build of SwiftUI.
- WebKit starts the Chromium that `$SIM_BROWSER` names, or Playwright's in `/opt/pw-browsers/chromium`, or `chromium`, `chromium-browser` or `google-chrome` on the `PATH`. Without one, a web view says so and loads fail
  with `NSURLErrorResourceUnavailable`. `SIM_WEB_LOG=1` prints what the two say to each other. Its data stays in the app's own `Library/WebKit`.
- `XCTestAdditions` has names that Linux's XCTest lacks: `XCTAttachment`, `XCTContext.runActivity`, `XCTIssue`, `measure(metrics:)`, which always measures time. `simbuild`
  adds it wherever a file imports XCTest. Set `SIM_TEST_ATTACHMENTS` to a folder to keep the attachments. `XCTExpectFailure` is missing.
  It also has XCUITest, for `./tapsim test <app folder>`: `XCUIApplication`, element queries, gestures, typing, waiting, screenshots, interruption monitors and `XCUIDevice`. A UI test runs in a process
  of its own beside the app, as on Apple, and reaches it through the viewer (`Driver.swift`). In a target of UI tests `XCTestCase` means `XCUITestCase`, because a test that ends at its first failure
  has to end its process on Linux; `XCUITestRunner` starts the next one for the remaining tests. Missing: the Home button and other apps than the project's own, keys with Command or Control, accessibility audits.
- Modules that need UIKit (WebKit, Photos and the UIKit half of PhotosUI, MediaPlayer, AuthenticationServices, SafariServices, QuickLook, MessageUI, AVFoundation, AVKit, SpriteKit, SceneKit, XCTestAdditions) are built by `scripts/build-on-uikit.sh <build folder of uikit-bridge>`,
  which `uikit-bridge/scripts/build.sh` runs at its end. `scripts/test-on-uikit.sh` with the same folder tests them.
- **SwiftData's store** is an SQLite file with a table for each model and a column for each property, not Apple's format. A fetch
  reads the whole table and applies the predicate in memory. A model's identifier is final when it is inserted, not when it is saved.
- **CoreData** reads the models that `simbuild` compiles (`contracts/compiled-data-models.md`). Its store is an SQLite file in a format
  of its own, not Apple's. Without Objective-C, properties and methods are written `@_NSManaged` and `@_NSManagedFunction`, which
  `simbuild` and `simrewrite` do by themselves, and a subclass that overrides `init(entity:insertInto:)` marks it `required`. Swift
  code needs `-plugin-path out/plugins`.
- **Limits of CoreData in Swift.** A computed property can't be read by name, so not in a predicate either. The controller that a
  fetched results delegate gets is equal to yours but not identical (`===`), and `as! NSFetchRequest<NSFetchRequestResult>` fails.
  A fetch may show newer values than Apple's for objects that the context already holds.
- **Darwin** is not in `out/` itself but in `out/darwin/include`. Packages that also support Linux ask `canImport(Darwin)` and would
  take the code meant for Apple. Add `-I out/darwin/include` only for a target that imports Darwin or MachO, and `-I out/objectivec/include` for ObjectiveC. It also needs the `os` module of
  `xcode-build/runtime/os`; if you have no copy, use the one in `out/darwin/os`.
- **sysctl.** `hw.machine` is this computer's own processor, as in Apple's simulator. The version comes from
  `SIMULATOR_RUNTIME_VERSION` and `SIMULATOR_RUNTIME_BUILD_VERSION`, or else is 18.0.
- **Swift Testing** imports `_Testing_CoreGraphics` by itself in files that import both Testing and CoreGraphics, and has others for CoreImage
  and UIKit. They let a test attach pictures, which Swift Testing turns off on Linux, with types of their own under Apple's names.
- **CoreGraphics.** This one is for everything built with stock Swift, Swift UIKit apps included: `Bridge.swift` hands paths, images
  and drawing contexts to and from the CoreGraphics in `uikit/`, which serves Objective-C apps.

## Third-party code

[swift-crypto](https://github.com/apple/swift-crypto) 5.4.0 (Apache 2.0), which contains BoringSSL (Apache 2.0 and others, see its
LICENSE) and XKCP. `scripts/crypto.sh` fetches it at a pinned commit. CryptoKit is swift-crypto's own source, compiled under
that name. CommonCrypto and Security link BoringSSL for ciphers, certificates and keys, with its symbols hidden.

## Widgets

On iOS an app's widgets are a program of their own, which the system asks for one widget at a time. Here that program opens a page with everything it has: each widget in every size
that it supports, its controls, and the Live Activities that the app has running. Build the extension's target and run it like an app:

```sh
./tapsim run MyApp --background
./tapsim widgets MyApp
./tapsim screenshot --session widgets
```

Widgets follow their timelines and get new ones when the app calls `WidgetCenter`. `tapsim widgets` gives them the app's home folder, so they see what it saves. Notifications of the Darwin center also reach programs with the same home folder. A tap opens the widget's link, and buttons run their intents.
`SIM_WIDGET=<kind>` shows one widget, `SIM_WIDGET_FAMILY=systemSmall,systemMedium` some sizes, and `SIM_WIDGETS_OUT=<folder>` writes each one as a picture at three times its size and ends.

## NFC tags

`SIM_NFC` holds a tag to the phone: an address, some words, or a file with an NDEF message (`.ndef`), which is written too when the app writes the tag.
`NFCNDEFReaderSession` and `NFCTagReaderSession` find it as an NTAG216 sticker, and an app can read, write and lock it, or send it the sticker's own commands.
Messages and records are packed as the NFC Forum's rules say. Without `SIM_NFC` the phone has no reader. Cards for payment, FeliCa and ISO 7816 are never found.

## Bluetooth devices

`SIM_BLUETOOTH` names a JSON file with the devices nearby. `SIM_BLUETOOTH=off` turns Bluetooth off, and `denied` refuses the app.

```json
{"devices": [{"name": "Strap", "rssi": -48, "manufacturer": "0x4C0001", "services": [
  {"uuid": "180D", "characteristics": [
    {"uuid": "2A37", "properties": ["notify"], "notifies": ["0x0048", "0x0049"], "every": 1, "descriptors": {"2901": "Heart Rate"}},
    {"uuid": "2A39", "properties": ["write", "notify"], "echoes": true}]},
  {"uuid": "180F", "characteristics": [{"uuid": "2A19", "value": 87}]}]}]}
```

- A value is bytes (`"0x01FF"`), text, or a number for one byte. `properties` are `read` (the default), `write`, `writeWithoutResponse`, `notify`, `indicate` and `broadcast`.
- `notifies` are sent in turn, one `every` so many seconds. With `echoes`, what the app writes comes back.
- A device can also have an `id`, `advertises` (its services, if left out), `serviceData`, and `"connectable": false`, which leaves the app waiting.

## CarPlay

```sh
SIM_CARPLAY=1 ./tapsim run MyApp
```

This connects a car: the app's scene for `CPTemplateApplicationSceneSessionRoleApplication` opens, and its templates are drawn as a car's display of 400 by 240 points in the middle of the phone's screen.
Lists, grids, information, tab bars, alerts, action sheets and what is playing are drawn and answer taps. Maps, points of interest, contacts, voice control and messages are not drawn yet.
The look follows iOS 18's from memory, not from pictures of Apple's simulator.

## Frameworks for things that are not here

Augmented reality, HomeKit and others need a sensor, a service of Apple or another device. `scripts/services.txt` lists them. Their files were made from the names in Apple's public documentation, and then changed by hand where an app waits for an answer. They follow these rules:

- `isSupported`, `isAvailable` and the like are false, lists are empty, and permissions are not determined.
- A function that throws, or that ends with an error, does so with `CocoaError(.featureUnsupported)`, or with the framework's own error where an app looks for it: an `ARSession` fails with `unsupportedConfiguration`, an NFC session without `SIM_NFC` with `readerErrorUnsupportedFeature`.
- Homes and rooms in HomeKit are kept while the app runs.
- Screen Time: after the user's permission, the picker offers Screen Time's categories, some apps that come with a phone, and websites. What an app shields or restricts, and the activities it monitors, are kept under their names. Nothing measures use or blocks anything: reports are empty and a monitor extension isn't called.
- VPN settings in NetworkExtension are kept in the app's folder, after asking. A connection fails as if the server didn't answer; with `SIM_VPN=connect` it goes through the states of a real one, but no traffic passes through it.
- A few functions have nothing to give back. They stop the app and say which one it was.

Some details are guesses, because the documentation doesn't say them: the raw values of enumerations and options follow the order in which it lists the cases, and the values of string constants are their names. A new framework goes on a line of `scripts/services.txt`. The modules of one line build at the same time and may use those of the lines before.
