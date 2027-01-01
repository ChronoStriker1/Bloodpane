import Foundation
import FoundationModels

@available(macOS 26, *)
@Generable
enum Setting {
    case opacity, columnWidth, animationMilliseconds, scrollSensitivity, wallpaperVolume
    case macOSAccent, ardiaTheme, terminalTheme, zellijTheme, sharedPalette, t3CodeTheme
    case hermesTheme, tmuxTheme, legcordTheme, braveTheme, chromiumTheme, zedTheme, sketchyTheme, paneruTheme
    case battery, fullscreen, accent, sceneFPS, guideAccent, pickerAccent, overviewAccent
}

@available(macOS 26, *)
@Generable
struct Change {
    var setting: Setting
    @Guide(description: "For switches use 1 to turn on or 0 to turn off. For other settings use the requested integer.")
    var value: Int
}

@available(macOS 26, *)
@Generable
struct Proposal {
    @Guide(description: "Only changes explicitly requested. Return an empty array if unsupported.", .maximumCount(12))
    var changes: [Change]
}

@main
struct Assistant {
    static func main() async {
        guard #available(macOS 26, *), SystemLanguageModel.default.isAvailable else {
            print("{\"error\":\"Apple Intelligence is unavailable on this Mac.\"}")
            return
        }
        let session = LanguageModelSession(instructions: """
        Interpret Bloodpane window manager and wallpaper preferences. Only propose explicit requested settings.
        Opacity, column width, scroll sensitivity and wallpaper volume use percent. Animation duration uses milliseconds.
        Scene FPS accepts 30 or 60. All other settings are switches. Battery and fullscreen mean pause wallpaper in that condition.
        T3 Code is t3CodeTheme. Ghostty and cmux are terminalTheme. Brave is braveTheme. Legcord is legcordTheme. Shared palette is wal. Accent is Bloodpane wallpaper color.
        """)
        do {
            let request = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
            let apps = ["zed":"zedTheme", "sketchybar":"sketchyTheme", "paneru":"paneruTheme", "t3 code":"t3Theme", "ghostty":"terminalTheme", "cmux":"terminalTheme", "tmux":"tmuxTheme", "legcord":"legcordTheme", "brave":"braveTheme", "ardia":"ardiaTheme", "zellij":"zellijTheme", "hermes":"hermesTheme", "helium":"chromiumTheme", "vs code":"sharedPalette", "visual studio code":"sharedPalette", "macos":"macOSAccent"]
            let named = Set(apps.compactMap { request.localizedCaseInsensitiveContains($0.key) ? $0.value : nil })
            let reply = try await session.respond(to: request, generating: Proposal.self, options: .init(samplingMode: .greedy))
            var result: [String: Int] = [:]
            for item in reply.content.changes { result[item.setting == .t3CodeTheme ? "t3Theme" : String(describing: item.setting)] = item.value }
            let themeKeys = Set(apps.values)
            let predicted = result.filter { themeKeys.contains($0.key) }
            if named.count == 1, let key = named.first, predicted.count == 1, let value = predicted.values.first {
                result = result.filter { !themeKeys.contains($0.key) }
                result[key] = value
            } else if !named.isEmpty && Set(predicted.keys) != named {
                print("{\"error\":\"Please request one app theme at a time.\"}")
                return
            }
            FileHandle.standardOutput.write(try JSONEncoder().encode(result))
        } catch {
            print("{\"error\":\"Could not interpret this request. Try a specific setting and value.\"}")
        }
    }
}
