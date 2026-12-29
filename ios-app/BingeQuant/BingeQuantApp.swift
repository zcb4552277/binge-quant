import SwiftUI
import AVFoundation

@main
struct BingeQuantApp: App {
    init() {
        // 网页音乐后台/锁屏播放尽量不断（需 Info.plist UIBackgroundModes audio）
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
