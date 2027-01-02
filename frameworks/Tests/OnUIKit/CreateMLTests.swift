import Combine
import CoreGraphics
import CoreImage
import CoreML
import CreateML
import NaturalLanguage
import SoundAnalysis
import TabularData
import UIKit

// Models that are trained here, saved, compiled and used
@main struct CreateMLTests {
  static func wait<T>(_ job: MLJob<T>) throws -> T {
    var found: Result<T, any Error>?, kept: [AnyCancellable] = []
    job.result.receive(on: DispatchQueue.main).sink { if case .failure(let error) = $0 { found = .failure(error) } } receiveValue: { found = .success($0) }.store(in: &kept)
    let until = Date(timeIntervalSinceNow: 60); while found == nil, Date() < until { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }; return try found!.get()
  }
  static func main() throws {
    let files = FileManager.default, folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString); try files.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? files.removeItem(at: folder) }
    var luck = SystemRandomNumberGenerator(); func any(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &luck) }

    // A line: rooms, distance and town make a price
    let towns = ["Bern": 50.0, "Genf": 90, "Zug": 120], rooms = (0..<300).map { _ in Int.random(in: 1...8) }, far = rooms.map { _ in any(0...20) }, town = rooms.map { _ in towns.keys.sorted().randomElement()! }
    var homes = DataFrame(); homes.append(column: Column(name: "rooms", contents: rooms)); homes.append(column: Column(name: "distance", contents: far)); homes.append(column: Column(name: "town", contents: town))
    homes.append(column: Column(name: "price", contents: rooms.indices.map { 30 * Double(rooms[$0]) - 2 * far[$0] + towns[town[$0]]! }))
    let line = try MLLinearRegressor(trainingData: homes, targetColumn: "price"); check(line.trainingMetrics.rootMeanSquaredError < 0.2, "the line fits: \(line.trainingMetrics)"); check(line.validationMetrics.isValid && line.validationMetrics.maximumError < 1, "also what it hasn't seen")
    let price: [String: Any] = ["rooms": 4, "distance": 5.0, "town": "Genf"]; check(abs(try line.model.prediction(from: MLDictionaryFeatureProvider(dictionary: price)).featureValue(for: "price")!.doubleValue - 200) < 0.5, "a price")
    let url = folder.appendingPathComponent("Price.mlmodel"); try line.write(to: url, metadata: MLModelMetadata(author: "Me", shortDescription: "Prices", version: "2")); let saved = try MLModel(contentsOf: MLModel.compileModel(at: url))
    check(abs(try saved.prediction(from: MLDictionaryFeatureProvider(dictionary: price)).featureValue(for: "price")!.doubleValue - 200) < 0.5, "from the file too"); same(saved.modelDescription.metadata[.author] as? String, "Me", "its author"); same(saved.modelDescription.metadata[.versionString] as? String, "2", "its version")
    same(Set(saved.modelDescription.inputDescriptionsByName.keys), ["rooms", "distance", "town"], "what goes in"); same(saved.modelDescription.inputDescriptionsByName["rooms"]?.type, .int64, "a whole number"); same(line.targetColumn, "price", "the column"); same(Set(line.featureColumns), ["rooms", "distance", "town"], "the others")
    for name in ["tree", "forest", "boosted"] {
      let (said, error): (AnyColumn, Double) = switch name {
      case "tree": try { let m = try MLDecisionTreeRegressor(trainingData: homes, targetColumn: "price", parameters: .init(validation: .none, maxDepth: 8)); return (try m.predictions(from: homes), m.trainingMetrics.rootMeanSquaredError) }()
      case "forest": try { let m = try MLRandomForestRegressor(trainingData: homes, targetColumn: "price", parameters: .init(validation: .none, maxDepth: 8, maxIterations: 20)); return (try m.predictions(from: homes), m.trainingMetrics.rootMeanSquaredError) }()
      default: try { let m = try MLBoostedTreeRegressor(trainingData: homes, targetColumn: "price", parameters: .init(validation: .split(strategy: .fixed(ratio: 0.2, seed: 1)), maxIterations: 50)); return (try m.predictions(from: homes), m.validationMetrics.rootMeanSquaredError) }()
      }
      same(said.count, 300, "\(name): a number for each"); check(error < (name == "tree" ? 12 : name == "forest" ? 20 : 14), "\(name): close: \(error)")
    }

    // Labels: two and three, texts and whole numbers
    let x = (0..<400).map { _ in any(-1...1) }, y = x.map { _ in any(-1...1) }; var points = DataFrame(); points.append(column: Column(name: "x", contents: x)); points.append(column: Column(name: "y", contents: y))
    points.append(column: Column(name: "side", contents: x.indices.map { x[$0] + y[$0] > 0.2 ? "up" : "down" })); points.append(column: Column(name: "ring", contents: x.indices.map { let r = (x[$0] * x[$0] + y[$0] * y[$0]).squareRoot(); return r < 0.5 ? 1 : r < 0.9 ? 2 : 3 }))
    let sides = try MLLogisticRegressionClassifier(trainingData: points, targetColumn: "side", featureColumns: ["x", "y"]); check(sides.trainingMetrics.classificationError < 0.03, "a straight border: \(sides.trainingMetrics.classificationError)")
    let out = try sides.model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": 0.9, "y": 0.9])); same(out.featureValue(for: "side")?.stringValue, "up", "a label"); check((out.featureValue(for: "sideProbability")?.dictionaryValue["up"]?.doubleValue ?? 0) > 0.95, "and how sure"); same(sides.model.modelDescription.classLabels as? [String], ["down", "up"], "its labels")
    let rings = try MLBoostedTreeClassifier(trainingData: points, targetColumn: "ring", featureColumns: ["x", "y"], parameters: .init(maxIterations: 40, rowSubsample: 0.9)); check(rings.validationMetrics.classificationError < 0.25 && rings.trainingMetrics.classificationError < 0.02, "rings: \(rings.trainingMetrics.classificationError), \(rings.validationMetrics.classificationError)")
    same(try rings.predictions(from: points)[0] as? Int, points["ring", Int.self][0], "a whole number as its label"); let straight = try MLLogisticRegressionClassifier(trainingData: points, targetColumn: "ring", featureColumns: ["x", "y"]); check(straight.trainingMetrics.classificationError > 0.2, "no straight border tells rings apart")
    check(try MLDecisionTreeClassifier(trainingData: points, targetColumn: "ring", featureColumns: ["x", "y"]).trainingMetrics.classificationError < 0.1, "a tree does"); check(try MLRandomForestClassifier(trainingData: points, targetColumn: "ring", featureColumns: ["x", "y"]).trainingMetrics.classificationError < 0.15, "and a forest")
    let found = rings.evaluation(on: points); same(found.confusionDataFrame.columns.map(\.name), ["True Label", "Predicted", "Count"], "what is confused"); same(found.precisionRecallDataFrame.rows.count, 3, "three labels"); check(!rings.evaluation(on: homes).isValid, "another table can't be judged")
    do { _ = try MLLinearRegressor(trainingData: homes, targetColumn: "rent"); check(false, "no such column") } catch { check("\(error)".contains("rent"), "says which column: \(error)") }

    // Jobs and sessions
    let session = MLTrainingSessionParameters(sessionDirectory: folder.appendingPathComponent("session"), reportInterval: 1, checkpointInterval: 10), job = try MLBoostedTreeClassifier.train(trainingData: points, targetColumn: "ring", featureColumns: ["x", "y"], parameters: .init(maxIterations: 30), sessionParameters: session)
    var phases: [MLPhase] = [], kept: [AnyCancellable] = []; job.phase.sink { phases.append($0) }.store(in: &kept); let trained = try wait(job)
    same(trained.targetColumn, "ring", "trained meanwhile"); same(phases.last, .evaluating, "the last phase"); let end = MLProgress(progress: job.progress)!; same(end.phase, .evaluating, "in its progress")
    let old = try MLBoostedTreeClassifier.restoreTrainingSession(sessionParameters: session); same(old.checkpoints.map(\.iteration), [10, 20, 30], "its checkpoints"); check((old.checkpoints[1].metrics[.accuracy] as? Double ?? 0) > 0.8, "how good it was"); same(old.phase, .training, "its phase")
    let early = try MLBoostedTreeClassifier(checkpoint: old.checkpoints[0]); check(early.evaluation(on: points).classificationError >= trained.evaluation(on: points).classificationError, "an earlier one isn't better"); same(try wait(MLBoostedTreeClassifier.resume(old)).targetColumn, "ring", "goes on")
    try old.removeCheckpoints { $0.iteration < 30 }; same(try MLBoostedTreeClassifier.restoreTrainingSession(sessionParameters: session).checkpoints.count, 1, "removed")
    let long = try MLBoostedTreeClassifier.train(trainingData: points, targetColumn: "ring", parameters: .init(maxDepth: 12, maxIterations: 100_000)); long.cancel(); check(long.isCanceled, "canceled"); do { _ = try wait(long); check(false, "no result") } catch { check({ if case MLCreateError.cancelled = error { true } else { false } }(), "says so: \(error)") }

    // Texts
    let good = ["I love this song", "What a wonderful day", "great food and friendly people", "this is the best film", "I am so happy today", "lovely place, great view", "the staff was wonderful", "best coffee in town"], bad = ["I hate this song", "what a terrible day", "awful food and rude people", "this is the worst film", "I am so sad today", "ugly place, awful view", "the staff was terrible", "worst coffee in town"]
    let moods = try MLTextClassifier(trainingData: ["good": good, "bad": bad], parameters: .init(validation: .none, language: .english)); same(moods.trainingMetrics.classificationError, 0, "knows its examples"); same(try moods.prediction(from: "a wonderful film, great music"), "good", "a new one"); same(try moods.prediction(from: "The worst, awful!"), "bad", "another")
    let moodFile = folder.appendingPathComponent("Mood.mlmodel"); try moods.write(to: moodFile, metadata: MLModelMetadata(author: "Me")); let reader = try NLModel(contentsOf: MLModel.compileModel(at: moodFile)); same(reader.predictedLabel(for: "such a lovely day"), "good", "read by Natural Language"); same(reader.configuration.language, .english, "its language"); same(reader.configuration.type, .classifier, "its type")
    let sure = reader.predictedLabelHypotheses(for: "terrible and ugly", maximumCount: 2); check((sure["bad"] ?? 0) > 0.6 && abs(sure.values.reduce(0, +) - 1) < 1e-6, "how sure: \(sure)"); same(try MLModel(contentsOf: MLModel.compileModel(at: moodFile)).prediction(from: MLDictionaryFeatureProvider(dictionary: ["text": "great view"])).featureValue(for: "label")?.stringValue, "good", "and by Core ML")
    let kinds = try MLTextClassifier(trainingData: ["ja": ["今日はいい天気です", "猫が好きです", "ありがとうございます"], "de": ["Das Wetter ist schön", "Ich mag Katzen", "Vielen Dank"], "fr": ["Il fait beau", "J'aime les chats", "Merci beaucoup"]], parameters: .init(validation: .none)); same(try kinds.predictions(from: ["好きです", "Ich mag das", "les chats"]), ["ja", "de", "fr"], "three languages")

    // Pictures: round and square things anywhere, in any color
    func draw(_ isRound: Bool, _ name: String) throws -> URL {
      let side = any(70...110), at = CGPoint(x: any(10...70), y: any(10...70)), image = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { c in
        UIColor(hue: any(0...1), saturation: 0.3, brightness: 1, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 200, height: 200)); UIColor(hue: any(0...1), saturation: 1, brightness: 0.5, alpha: 1).setFill(); let r = CGRect(origin: at, size: CGSize(width: side, height: side)); (isRound ? UIBezierPath(ovalIn: r) : UIBezierPath(rect: r)).fill()
      }
      let url = folder.appendingPathComponent(name); try files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true); try image.pngData()!.write(to: url); return url
    }
    for i in 0..<30 { _ = try draw(true, "shapes/round/\(i).png"); _ = try draw(false, "shapes/square/\(i).png") }
    let shapes = try MLImageClassifier(trainingData: .labeledDirectories(at: folder.appendingPathComponent("shapes")), parameters: .init(validation: .none, augmentationOptions: [.flip])); check(shapes.trainingMetrics.classificationError < 0.05, "shapes: \(shapes.trainingMetrics.classificationError)")
    let fresh = try ["round": (0..<10).map { try draw(true, "r\($0).png") }, "square": (0..<10).map { try draw(false, "s\($0).png") }], judged = shapes.evaluation(on: fresh); check(judged.isValid && judged.classificationError <= 0.2, "new shapes: \(judged)")
    let shapeFile = folder.appendingPathComponent("Shape.mlmodel"); try shapes.write(to: shapeFile); let one = UIImage(contentsOfFile: fresh["round"]![0].path)!.cgImage!; same(try MLModel(contentsOf: MLModel.compileModel(at: shapeFile)).prediction(from: MLDictionaryFeatureProvider(dictionary: ["image": MLFeatureValue(cgImage: one, pixelsWide: 299, pixelsHigh: 299, pixelFormatType: kCVPixelFormatType_32BGRA)])).featureValue(for: "classLabel")?.stringValue, try shapes.prediction(from: one), "the same from its file")
    let parts = try MLImageClassifier.DataSource.labeledDirectories(at: folder.appendingPathComponent("shapes")).stratifiedSplit(proportions: [0.8, 0.2], seed: 3); same(parts.map { $0["round"]!.count }, [24, 6], "split by label")

    // Sounds: low hums, high beeps that come and go, and noise
    func play(_ kind: String, _ name: String) throws -> URL {
      let rate = 22_050, count = rate * 2, pitch = kind == "hum" ? any(100...220) : any(1500...3000), loud = any(0.2...0.7)
      let samples = (0..<count).map { i -> Int16 in let t = Double(i) / Double(rate), x = kind == "noise" ? any(-1...1) : kind == "hum" ? sin(2 * .pi * pitch * t) : Int(t * 5) % 2 == 0 ? sin(2 * .pi * pitch * t) : 0; return Int16(x * loud * 32000) }
      func bytes<T: FixedWidthInteger>(_ v: T) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }; let data = samples.withUnsafeBytes { Data($0) }
      let wav = Data("RIFF".utf8) + bytes(UInt32(36 + data.count)) + Data("WAVEfmt ".utf8) + bytes(UInt32(16)) + bytes(UInt16(1)) + bytes(UInt16(1)) + bytes(UInt32(rate)) + bytes(UInt32(rate * 2)) + bytes(UInt16(2)) + bytes(UInt16(16)) + Data("data".utf8) + bytes(UInt32(data.count)) + data
      let url = folder.appendingPathComponent(name); try wav.write(to: url); return url
    }
    let sounds = ["hum", "beep", "noise"], heard = try MLSoundClassifier(trainingData: Dictionary(uniqueKeysWithValues: sounds.map { kind in (kind, try (0..<5).map { try play(kind, "\(kind)\($0).wav") }) }), parameters: .init(validation: .none)); same(heard.trainingMetrics.classificationError, 0, "sounds")
    same(try heard.predictions(from: sounds.map { try play($0, "new \($0).wav") }), sounds, "new sounds"); let soundFile = folder.appendingPathComponent("Sound.mlmodel"); try heard.write(to: soundFile); let listener = try SNClassifySoundRequest(mlModel: MLModel(contentsOf: MLModel.compileModel(at: soundFile))); same(listener.knownClassifications, sounds.sorted(), "its labels")
    final class Ear: NSObject, SNResultsObserving { var all: [String] = []; func request(_ request: any SNRequest, didProduce result: any SNResult) { if let first = (result as? SNClassificationResult)?.classifications.first { all.append(first.identifier) } } }
    let ear = Ear(), analyzer = try SNAudioFileAnalyzer(url: play("beep", "listen.wav")); try analyzer.add(listener, withObserver: ear); analyzer.analyze(); check(!ear.all.isEmpty && ear.all.allSatisfy { $0 == "beep" }, "heard by Sound Analysis: \(ear.all)")

    // Create ML's own tables
    var books = try MLDataTable(dictionary: ["title": ["Emma", "Ulysses", "Dune", "It"], "pages": [474, 730, 412, 1138], "price": [9.5, 12, 8, 11]]); same(books.size.rows, 4, "rows"); same(books.size.columns, 3, "columns"); same(books.columnTypes["pages"], .int, "a type")
    same(books["pages"].ints?.max(), 1138, "the longest"); same(books["price", Double.self]?.mean(), 10.125, "the mean"); let thick = books[books["pages"] > 500]; same(thick["title"].strings.map { ($0[0], $0[1]) }.map { [$0.0, $0.1] }, ["Ulysses", "It"], "thick ones"); same(books.sort(columnNamed: "pages")["title"][0].stringValue, "Dune", "sorted")
    books["cheap"] = MLUntypedColumn(books["price"].map { ($0.doubleValue ?? 0) < 10 ? 1 : 0 }); same(books["cheap"].ints?.sum(), 2, "a new column"); let (some, others) = books.randomSplit(by: 0.5, seed: 2); same([some.size.rows, others.size.rows], [2, 2], "split")
    let list = folder.appendingPathComponent("books.csv"); try books.writeCSV(to: list); let again = try MLDataTable(contentsOf: list); same(again.size.rows, 4, "from a file"); same(again["pages"][1].intValue, 730, "a value"); let sums = books.group(columnsNamed: "cheap", aggregators: [MLDataTable.Aggregator(operations: .mean, .count, of: "pages")]); same(sums.size.rows, 2, "groups"); same(sums["Count"].ints?.sum(), 4, "counted")
    let more = try MLDataTable(dictionary: ["title": ["Emma", "Dune"], "author": ["Austen", "Herbert"]]), joined = books.join(with: more, on: "title"); same(joined.size.rows, 2, "joined"); same(joined["author"][0].stringValue, "Austen", "with its author"); same(books.join(with: more, on: "title", type: .left).dropMissing().size.rows, 2, "missing ones dropped"); check(!books["isbn"].isValid, "no such column")
    finish("Create ML")
  }
}
