import Foundation
import FoundationModels

typealias Payload = [String: Any]

@available(macOS 26, *)
@Generable
enum Navigation: String {
    case left, right, up, down, move_left, move_right, stack_above, stack_below, narrow, widen, toggle_full
    case toggle_pair, previous_display, next_display, send_previous, send_next, next_activity, previous_window
    case overview, undo, inspect, float, tile, scratch, recall, unsupported
}

func windowRequest(_ input: String, _ context: Payload) async -> Payload? {
    let request = input.trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: #"(?i)^(?:please |can you |could you |would you )+"#, with: "", options: .regularExpression)
        .replacingOccurrences(of: #"[?.!]+$"#, with: "", options: .regularExpression)
    let lower = request.lowercased()
    let windows = context["windows"] as? [Payload] ?? []
    let focused = context["focused"] as? Int ?? 0
    let profiles = context["profiles"] as? [String] ?? []
    let activities = (context["activities"] as? [Payload] ?? []).compactMap { $0["name"] as? String }
    let shortcuts = context["shortcuts"] as? [String:String] ?? [:]
    let actions = context["actions"] as? [String] ?? []
    func groups(_ pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: "^(?:" + pattern + ")$", options: .caseInsensitive),
              let match = regex.firstMatch(in: request, range: NSRange(request.startIndex..., in: request)) else { return nil }
        return (1..<match.numberOfRanges).map { i in
            guard let range = Range(match.range(at: i), in: request) else { return "" }
            return String(request[range]).trimmingCharacters(in: .whitespaces)
        }
    }
    func fail(_ message: String) -> Payload { ["error": message] }
    func operation(_ name: String, _ args: Payload, _ summary: String) -> Payload {
        ["operation": ["name":name, "arguments":args], "focused":focused, "summary":summary]
    }
    func unique(_ value: String, _ choices: [String]) -> String? {
        let hits = choices.filter { $0.caseInsensitiveCompare(value) == .orderedSame }
        return hits.count == 1 ? hits.first : nil
    }
    func selected(_ text: String, appOnly: Bool = false) -> [Payload] {
        let key = text.lowercased().replacingOccurrences(of: #"^(?:the )?window #?(?=\d+$)|^#(?=\d+$)"#, with:"", options:.regularExpression)
        if ["this", "it", "window", "this window", "current window", "the current window", "the focused window", "focused window", "this app", "current app"].contains(key) {
            return windows.filter { $0["id"] as? Int == focused }
        }
        let exact = windows.filter { w in
            if let id = Int(key) { return w["id"] as? Int == id }
            return ["app", "appID", "title"].contains { (w[$0] as? String)?.lowercased() == key }
        }
        let hits = exact.isEmpty && key.count >= 3 ? windows.filter { w in
            ["app","title"].contains { (w[$0] as? String)?.localizedCaseInsensitiveContains(key) == true }
        } : exact
        if appOnly && Set(hits.compactMap { $0["appID"] as? String }).count == 1 { return Array(hits.prefix(1)) }
        return hits
    }
    func target(_ text: String, appOnly: Bool = false, run: (Int, String, String) -> Payload) -> Payload {
        let hits = selected(text, appOnly:appOnly)
        guard hits.count == 1, let w = hits.first, let id = w["id"] as? Int, let app = w["appID"] as? String else {
            let choices = (hits.isEmpty ? windows : hits).prefix(12).map { "\($0["app"] ?? "Window")  #\($0["id"] ?? "?")" }
            return fail("Choose one window by number, for example Focus window 123.\n" + choices.joined(separator:"\n"))
        }
        var result = run(id, app, "\(w["app"] ?? app)  #\(id)")
        if result["operation"] != nil { result["targetID"] = id; result["targetApp"] = app }
        if (result["operation"] as? Payload)?["name"] as? String == "window_tools", lower.hasSuffix(" by title") { result["targetTitle"] = w["title"] }
        return result
    }
    func tools(_ action: String, _ args: Payload, _ text: String) -> Payload {
        operation("window_tools",args.merging(["action":action]) { _, value in value },text)
    }
    func command(_ action: String) -> Payload {
        let label = action.replacingOccurrences(of:"_",with:" ").capitalized
        if action == "inspect" { return tools("open",[:],"Open Window Inspector") }
        if action == "recall" { return tools("recall",[:],"Recall the stashed window") }
        if ["tile","float","scratch"].contains(action) {
            return target("window") { id,_,name in tools(action,["id":id],"\(action == "scratch" ? "Stash" : label) \(name)") }
        }
        guard actions.contains(action), !["quit","request_accessibility","toggle_wallpaper","choose_wallpaper"].contains(action) else { return fail("Unsupported window command.") }
        return operation("command",["action":action],label)
    }
    if groups(#".*\b(?:and then|followed by|then)\b.*"#) != nil { return fail("Preview one action at a time.") }
    if groups(#".*\b(?:don't|don’t|not|never|except|unless|without|instead of)\b.*"#) != nil {
        return fail("Describe one change directly. No action was selected.")
    }
    if ["help","window help","list windows","show windows","list activities","list layouts","list shortcuts"].contains(lower) {
        let lines = windows.prefix(40).map { "\($0["app"] ?? "Window")  #\($0["id"] ?? "?")    \($0["title"] ?? "")" }
        let detail = lower == "list shortcuts" ? shortcuts.keys.sorted().map { "\($0)    Hyper + \(shortcuts[$0] ?? "")" }.joined(separator:"\n") : lines.joined(separator:"\n")
        return fail("Try Focus Ardia, Pair with window 123, Save layout Work, Switch to activity Writing, or Set Ardia opacity to 65%.\nActivities: \(activities.joined(separator:", "))\nLayouts: \(profiles.joined(separator:", "))\n\(detail)")
    }
    let aliases = [
        "open window inspector":"inspect","open the window inspector":"inspect","open inspector":"inspect","inspect windows":"inspect",
        "recall window":"recall","recall the window":"recall","show scratchpad":"recall","toggle scratchpad":"scratchpad",
        "focus previous":"left","focus next":"right","focus left":"left","focus right":"right","focus up":"up","focus down":"down",
        "move window left":"move_left","move window right":"move_right","stack below":"stack_below","stack above":"stack_above",
        "narrow window":"narrow","widen window":"widen","toggle fill":"toggle_full","maximize window":"toggle_full",
        "send window to previous display":"send_previous","send window to next display":"send_next",
        "open overview":"overview","show overview":"overview","send window to next activity":"send_next_activity",
        "create activity":"new_activity","undo layout":"undo","undo layout change":"undo","restore windows":"restore",
        "toggle transparency":"toggle_glass","toggle native transparency":"toggle_native_opacity","toggle hyper guide":"toggle_guide"
    ]
    let phrase = lower.replacingOccurrences(of:#"\b(?:this|the|my|current|focused|a) +"#,with:"",options:.regularExpression)
    if let action = aliases[lower] ?? aliases[phrase] { return command(action) }
    if let m = groups(#"(focus|move|shift|switch to|go to|select) (?:the |this |current |focused |my )*(?:window |tile |column )?(?:to |on )?(?:the )?(left|right|up|down)(?: window| tile| column)?"#) {
        let direction = m[1].lowercased()
        if ["move","shift"].contains(m[0].lowercased()) {
            if direction == "up" || direction == "down" { return command(direction == "up" ? "stack_above":"stack_below") }
            return command("move_" + direction)
        }
        return command(direction)
    }
    if let m = groups(#"(?:make|grow|shrink) (?:the |this |current |focused |my )*(?:window|tile|column|it) (?:a bit |a little |slightly )?(wider|narrower|smaller|larger)"#) {
        return command(["wider","larger"].contains(m[0].lowercased()) ? "widen":"narrow")
    }
    if let m = groups(#"(?:switch to|go to|focus|show) (?:the )?(next|previous) (display|monitor|activity|window)"#) {
        let next = m[0].lowercased() == "next"
        switch m[1].lowercased() {
        case "window": return command(next ? "right":"previous_window")
        case "activity":
            if next { return command("next_activity") }
            let rows = context["activities"] as? [Payload] ?? []
            guard let i = rows.firstIndex(where:{ $0["active"] as? Bool == true }), !activities.isEmpty else { return fail("No active activity.") }
            let name = activities[(i+activities.count-1)%activities.count]
            return operation("switch_activity",["name":name],"Switch to activity “\(name)”")
        default: return command(next ? "next_display":"previous_display")
        }
    }
    if let m = groups(#"(?:move|send) (?:the |this |current |focused |my )*(?:window|tile|it) to (?:the )?(next|previous) (?:monitor|display|screen)"#) {
        return command(m[0].lowercased() == "next" ? "send_next":"send_previous")
    }
    if let m = groups(#"(?:go to|switch to|open) (.+)"#),let name = unique(m[0],activities) {
        return operation("switch_activity",["name":name],"Switch to activity “\(name)”")
    }
    if ["list rules","list window rules"].contains(lower) {
        let names = context["rules"] as? [String] ?? []
        return fail(names.isEmpty ? "No saved window rules." : names.prefix(40).joined(separator:"\n"))
    }
    let direct = lower.replacingOccurrences(of:" ",with:"_")
    if actions.contains(direct) { return command(direct) }
    if ["pause bloodpane","resume bloodpane","pause window management","resume window management"].contains(lower) {
        let paused = context["paused"] as? Bool ?? false
        if paused == lower.hasPrefix("pause") { return fail("Already in the requested state.") }
        var result = operation("command",["action":"toggle_pause"],request)
        result["guardKey"] = "paused"
        result["guardValue"] = paused
        return result
    }
    if let m = groups(#"(enable|disable|turn on|turn off) (?:the )?(native (?:opacity|transparency)|drag reorder|drag to reorder|transparency|hyper guide|live background|carousel|pinch|reverse scroll|reverse swipe)"#) {
        let on = ["enable","turn on"].contains(m[0].lowercased())
        let key = m[1].lowercased()
        if key.hasPrefix("drag") { return tools("drag_reorder",["enabled":on],request) }
        let pairs = ["native opacity":("preferNativeOpacity","toggle_native_opacity"),"native transparency":("preferNativeOpacity","toggle_native_opacity"),"transparency":("glass","toggle_glass"),"hyper guide":("guide","toggle_guide"),"live background":("liveBackground","toggle_live_background"),"carousel":("defaultCarousel","toggle_default_carousel"),"pinch":("pinch","toggle_pinch"),"reverse scroll":("reverseScroll","toggle_reverse_scroll"),"reverse swipe":("reverseSwipe","toggle_reverse_swipe")]
        guard let (field, action) = pairs[key],let old = context[field] as? Bool else { return fail("Setting unavailable.") }
        if old == on { return fail("Already \(on ? "enabled" : "disabled").") }
        var result = operation("command",["action":action],request)
        result["guardKey"] = field
        result["guardValue"] = old
        return result
    }
    if let m = groups(#"(?:set )?(?:pair )?split(?: to)? (\d+)%?(?:[/ :]+(\d+)%?)?"#),let n = Int(m[0]) {
        guard (20...80).contains(n), n%5 == 0, m[1].isEmpty || Int(m[1]) == 100-n else { return fail("Choose a 20–80% split in steps of five.") }
        return operation("set_pair_split",["percent":n],"Pair split   \(n)% / \(100-n)%")
    }
    func adjust(_ selector:String, _ action:String) -> Payload {
        target(selector) { id,_,label in
            if let status = windows.first(where:{ $0["id"] as? Int == id })?["status"] as? String, status != "Tiled" { return fail("Tile this window first.") }
            if action.hasPrefix("send_") && (context["displays"] as? [Payload] ?? []).count < 2 { return fail("Connect a second display.") }
            let change = ["widen":"widen its column","narrow":"narrow its column","move_left":"move it left","move_right":"move it right","stack_above":"stack it above","stack_below":"stack it below","send_previous":"send it to the previous display","send_next":"send it to the next display","toggle_full":"toggle full width","toggle_pair":"toggle pairing"][action] ?? action
            return tools("adjust",["id":id,"adjustment":action],"Focus \(label) and \(change).")
        }
    }
    if let m = groups(#"(?:move|shift) (.+?) (?:to the )?(left|right)"#) {
        return adjust(m[0],"move_" + m[1].lowercased())
    }
    if let m = groups(#"stack (.+?) (above|below)"#) { return adjust(m[0],"stack_" + m[1].lowercased()) }
    if let m = groups(#"(widen|narrow|toggle fill for|toggle pair for) (.+)"#) {
        return adjust(m[1],m[0].lowercased().replacingOccurrences(of:" for",with:"").replacingOccurrences(of:" ",with:"_"))
    }
    if let m = groups(#"make (.+?) (?:a bit |a little )?(wider|narrower)"#) { return adjust(m[0],m[1].lowercased() == "wider" ? "widen":"narrow") }
    if let m = groups(#"(?:send|move) (.+?) to (?:the )?(next|previous) (?:monitor|screen|display)"#) { return adjust(m[0],"send_" + m[1].lowercased()) }
    if let m = groups(#"(?:create|new|switch to|open|delete|rename) activity (.+)"#) {
        let verb = String(lower.split(separator:" ")[0])
        if ["create","new"].contains(verb) { return operation("create_activity",["name":m[0]],"Create activity “\(m[0])”") }
        if verb == "rename", let names = groups(#"rename activity (.+?) to (.+)"#),let old = unique(names[0],activities) {
            return operation("rename_activity",["name":old,"new_name":names[1]],"Rename activity “\(old)” to “\(names[1])”")
        }
        guard verb != "rename",let name = unique(m[0],activities) else { return fail("Choose an activity from \(activities.joined(separator:", ")).") }
        return operation(verb == "delete" ? "delete_activity":"switch_activity",["name":name],request)
    }
    if let m = groups(#"(?:send|move) (.+?) to activity (.+)"#) {
        guard let name = unique(m[1],activities) else { return fail("Unknown activity. Ask to list activities.") }
        return target(m[0]) { id,_,label in operation("send_to_activity",["name":name,"window_id":id],"Send \(label) to “\(name)”") }
    }
    if let m = groups(#"(save|restore|load|delete) (?:layout|profile)(?: as)? (.+)"#) {
        let verb = m[0].lowercased()
        let old = unique(m[1],profiles)
        if verb != "save" && old == nil { return fail("Unknown layout. Ask to list layouts.") }
        let name = old ?? m[1]
        let action = verb == "save" ? "save_profile" : verb == "delete" ? "delete_profile" : "restore_profile"
        return tools(action,["name":name],verb == "save" && old != nil ? "Replace saved layout “\(name)”" : request)
    }
    if let m = groups(#"set (?:layout|profile) (.+?) trigger to (manual|displays|wi-fi|wifi)"#),let name = unique(m[0],profiles) {
        return tools("set_trigger",["name":name,"trigger":m[1].lowercased().replacingOccurrences(of:"-",with:"")],request)
    }
    if let m = groups(#"(?:set|bind) shortcut (.+?) to (?:hyper[ +]+)?(.+)"#) {
        guard let action = unique(m[0].replacingOccurrences(of:" ",with:"_"),Array(shortcuts.keys)) else { return fail("Ask to list shortcuts, then select an action.") }
        return operation("set_shortcut",["action":action,"key":m[1]],"Change \(action) from Hyper + \(shortcuts[action] ?? "") to Hyper + \(m[1]). A conflicting key will swap.")
    }
    if let m = groups(#"(exclude|allow|pass through) (?:shortcut )?(.+?) (?:in|for) (.+)"#),let action = unique(m[1].replacingOccurrences(of:" ",with:"_"),Array(shortcuts.keys)) {
        return target(m[2],appOnly:true) { id,app,_ in tools(m[0].lowercased()=="allow" ? "allow":"exclude",["id":id,"shortcut":action],request + "\nApp: " + app) }
    }
    if let m = groups(#"set (?:the )?(?:swipe gesture|swipe fingers) to (three|four|off|3|4)(?: fingers)?"#) {
        return operation("set_swipe_gesture",["fingers":["3":"three","4":"four"][m[0]] ?? m[0].lowercased()],request)
    }
    if let m = groups(#"set mouse hyper to (off|back|forward)"#) { return operation("set_mouse_hyper",["button":m[0].lowercased()],request) }
    if let m = groups(#"set (.+?)(?:'s|’s)? (opacity|width|display) to (.+)"#), !["column","window","inactive window","default","new column"].contains(m[0].lowercased()) {
        let field = m[1].lowercased()
        let value:Any
        if m[2].lowercased() == "default" { value = NSNull() }
        else if field == "display" {
            let displays = context["displays"] as? [Payload] ?? []
            let hits = displays.filter { ($0["name"] as? String)?.lowercased() == m[2].lowercased() || $0["id"] as? String == m[2] }
            guard hits.count == 1,let id = hits[0]["id"] else { return fail("Choose a connected display by name or ID.") }
            value = id
        } else {
            guard let n = Int(m[2].trimmingCharacters(in:CharacterSet(charactersIn:"%"))), n%5 == 0, (field == "width" ? 35...95 : 0...100).contains(n) else { return fail("Use steps of five. Width ranges from 35 to 95 and opacity from 0 to 100.") }
            value = n
        }
        return target(m[0],appOnly:true) { _,app,_ in operation("set_app_rule",["app":app,field:value],request + "\nApp: " + app) }
    }
    if let m = groups(#"always (tile|float) (.+?) by (title|role|type)"#) {
        return target(m[1]) { id,_,name in tools("save_rule",["mode":m[0].lowercased(),"match":m[2].lowercased()=="title" ? "title":"type","id":id],"\(request)\n\(name)") }
    }
    if let m = groups(#"remove window rule (.+)"#), let name = unique(m[0],context["rules"] as? [String] ?? []) { return tools("remove_rule",["name":name],request) }
    if let m = groups(#"always (tile|float) (.+)"#) {
        return target(m[1],appOnly:true) { _,app,_ in operation("set_app_rule",["app":app,"floating":m[0].lowercased()=="float"],request + "\nApp: " + app) }
    }
    if let m = groups(#"(focus|switch to|pair with|pair this window with|float|tile|stash|inspect|bring up|bring to front|jump to|go to) (.+?)(?: to the front)?"#) {
        return target(m[1]) { id,_,name in
            let verb = m[0].lowercased()
            if verb.hasPrefix("pair") || ["focus","switch to","bring up","bring to front","jump to","go to"].contains(verb) {
                if verb.hasPrefix("pair") && id == focused { return fail("Choose a different window to pair with.") }
                return operation(verb.hasPrefix("pair") ? "pair_with":"focus",["window_id":id],"\(verb.capitalized) \(name)")
            }
            return tools(verb == "inspect" ? "open" : verb == "stash" ? "scratch" : verb,["id":id],"\(verb.capitalized) \(name)")
        }
    }
    if groups(#".*\b(?:window|windows|stack|pair|display|activity|layout|workspace|tile|float|wider|narrower|scratchpad|inspector|shortcut|focus|reorder|rule)\b.*"#) != nil && groups(#".*\b(?:width|opacity|animation|scroll sensitivity)\b.*"#) == nil {
        if groups(#".*\b(?:delete|remove|create|save|rename|always|exclude|allow|set|bind|and|then|rule|shortcut|profile)\b.*"#) != nil {
            return fail("Use one explicit command. Try “Save layout Work”, “Create activity Writing” or “List shortcuts”.")
        }
        if #available(macOS 26, *), SystemLanguageModel.default.isAvailable {
            let session = LanguageModelSession(instructions:"Choose one window navigation action only when the request clearly specifies it. For multiple actions, named targets, settings, negations, or uncertainty select unsupported. Never guess.")
            if let result = try? await session.respond(to:request,generating:Navigation.self,options:.init(samplingMode:.greedy)), result.content != .unsupported {
                return command(result.content.rawValue)
            }
        }
        return fail("Ask for window help to see available targets and examples.")
    }
    return nil
}
