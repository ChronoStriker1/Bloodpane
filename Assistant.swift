import Foundation
import FoundationModels

@available(macOS 26, *)
@Generable
enum Setting {
    case opacity, columnWidth, animationMilliseconds, scrollSensitivity, wallpaperVolume
    case macOSAccent, ardiaTheme, terminalTheme, zellijTheme, sharedPalette, t3CodeTheme
    case hermesTheme, tmuxTheme, legcordTheme, braveTheme, chromiumTheme, zedTheme, sketchyTheme, paneruTheme, claudeTheme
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
        let args = CommandLine.arguments
        if args.count == 4 && args[1] == "--claude-theme" {
            let file = URL(fileURLWithPath: args[2])
            do {
                guard ["light", "dark"].contains(args[3]),
                      try file.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink == false else { exit(2) }
                let original = try Data(contentsOf: file)
                guard var object = try JSONSerialization.jsonObject(with: original) as? [String: Any],
                      let mode = object["theme"] as? String, ["light", "dark"].contains(mode) else { exit(2) }
                if mode == args[3] { return }
                object["theme"] = args[3]
                let text = String(decoding: original, as: UTF8.self)
                let matches = text.matches(of: #/"theme"\s*:\s*"(light|dark)"/#)
                guard matches.count == 1 else { exit(2) }
                var edited = text
                edited.replaceSubrange(matches[0].output.1.startIndex..<matches[0].output.1.endIndex, with: args[3])
                let data = Data(edited.utf8)
                guard let parsed = try JSONSerialization.jsonObject(with: data) as? NSDictionary,
                      parsed.isEqual(to: object), try Data(contentsOf: file) == original else { exit(2) }
                umask(0o077)
                try data.write(to: file, options: .atomic)
            } catch { exit(2) }
            return
        }
        let request = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
        let phrase = request.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { !["please", "the", "this", "my", "current", "focused", "a", "to"].contains($0) }.joined(separator: " ")
        let commands = [
            "open window inspector":"inspectWindows", "open inspector":"inspectWindows", "inspect windows":"inspectWindows",
            "float window":"floatWindow", "tile window":"tileWindow", "stash window":"stashWindow", "recall window":"recallWindow",
            "move window left":"moveLeft", "move window right":"moveRight", "stack below":"stackBelow", "stack above":"stackAbove",
            "toggle pair":"togglePair", "narrow window":"narrowWindow", "widen window":"widenWindow", "toggle fill":"toggleFill",
            "toggle carousel":"toggleCarousel", "previous display":"previousDisplay", "next display":"nextDisplay",
            "send window previous display":"sendPrevious", "send window next display":"sendNext", "open overview":"overview",
            "previous window":"previousWindow", "next activity":"nextActivity", "send window next activity":"sendNextActivity",
            "new activity":"newActivity", "create activity":"newActivity", "undo layout":"undoLayout", "undo layout change":"undoLayout"
        ]
        if let command = commands[phrase] {
            FileHandle.standardOutput.write(try! JSONEncoder().encode([command: 1]))
            return
        }
        if phrase.split(separator: " ").contains(where: { ["move", "tile", "float", "stash", "recall", "inspector", "pair", "stack", "activity", "undo", "overview"].contains($0) }) {
            print(#"{"error":"Use one command, such as Move window left, Float window, Open window inspector or Undo layout."}"#)
            return
        }
        guard #available(macOS 26, *), SystemLanguageModel.default.isAvailable else {
            print("{\"error\":\"Apple Intelligence is unavailable on this Mac.\"}")
            return
        }
        let session = LanguageModelSession(instructions: """
        Interpret Bloodpane window manager and wallpaper preferences. Only propose explicit requested settings.
        Opacity, column width, scroll sensitivity and wallpaper volume use percent. Animation duration uses milliseconds.
        T3 Code is t3CodeTheme. Ghostty and cmux are terminalTheme. Brave is braveTheme. Legcord is legcordTheme. Shared palette is wal. Accent is Bloodpane wallpaper color.
        """)
        do {
            let apps = ["claude code":"claudeTheme", "zed":"zedTheme", "sketchybar":"sketchyTheme", "paneru":"paneruTheme", "t3 code":"t3Theme", "ghostty":"terminalTheme", "cmux":"terminalTheme", "tmux":"tmuxTheme", "legcord":"legcordTheme", "brave":"braveTheme", "ardia":"ardiaTheme", "zellij":"zellijTheme", "hermes":"hermesTheme", "helium":"chromiumTheme", "vs code":"sharedPalette", "visual studio code":"sharedPalette", "macos":"macOSAccent"]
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
