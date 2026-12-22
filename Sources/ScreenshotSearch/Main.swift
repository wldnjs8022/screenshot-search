import AppKit
import ShotCore

@main enum Main {
    static func main() {
        // 같은 실행 파일이 글자 읽기 전용 프로세스로도 쓰인다.
        if CommandLine.arguments.dropFirst().first == WorkerProcess.argument { WorkerProcess.run() }
        CloudFile.neverDownload()
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            if CommandLine.arguments.contains("--self-test") { exit(SelfTest.run(Array(CommandLine.arguments.dropFirst()))) }
            app.setActivationPolicy(.accessory)
            let delegate = AppDelegate()
            app.delegate = delegate
            withExtendedLifetime(delegate) { app.run() }
        }
    }
}
