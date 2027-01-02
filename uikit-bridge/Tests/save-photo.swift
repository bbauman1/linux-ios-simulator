import Photos
import UIKit

// Saving a picture asks for permission first, and the Photos framework knows the answer
@_silgen_name("tapsim_on_question") func onQuestion(_ handler: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void)?)
@_silgen_name("tapsim_answer_question") func answerQuestion(_ identifier: UnsafePointer<CChar>, _ allowed: Int32)
nonisolated(unsafe) var asked: [String] = [], allows: Int32 = 0
@main class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?, error: Error?, answers = 0, failures = 0
    func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
        Task { await run() }
        return true
    }
    @objc func saved(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer) { self.error = error; answers += 1 }
    func save() async {
        let before = answers, image = UIGraphicsImageRenderer(size: CGSize(width: 9, height: 9)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 9, height: 9)) }
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(saved(_:didFinishSavingWithError:contextInfo:)), nil)
        for _ in 0..<100 where answers == before { try? await Task.sleep(nanoseconds: 30_000_000) }
        check("answered once", answers == before + 1, answers)
    }
    func run() async {
        let folder = NSHomeDirectory() + "/Photos", count = { (try? FileManager.default.contentsOfDirectory(atPath: folder).filter { $0.hasSuffix(".PNG") }.count) ?? 0 }
        onQuestion { id, _, _, _, _ in asked.append(String(cString: id)); answerQuestion(id, allows) }
        await save()
        check("refused", error != nil && PHPhotoLibrary.authorizationStatus(for: .addOnly) == .denied && asked.count == 1, asked)
        UserDefaults.standard.removeObject(forKey: "SimulatorPhotosAccess\(PHAccessLevel.addOnly.rawValue)"); allows = 1
        let before = count()
        await save(); await save()
        check("saved", error == nil && PHPhotoLibrary.authorizationStatus(for: .addOnly) == .authorized && asked.count == 2 && count() >= before + 2, "\(asked) \(String(describing: error)) \(count() - before)")
        check("reading is another question", PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined)
        print(failures == 0 ? "all passed" : "\(failures) FAILED"); exit(failures == 0 ? 0 : 1)
    }
}
