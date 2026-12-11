import Foundation

// MARK: - What Claude Code is doing (read from the files hooks/claudebar-hook.sh writes)

enum ToolKind: String { case read, search, web, edit, bash, test, install, ship, build, plan, agent, mcp, other }

enum Activity: Equatable {
    case idle, thinking, working(ToolKind), needsYou(question: Bool), oops, denied, compacting, done(turn: Double), error
}

/// One line of ~/.claude/claudebar/sessions/<id>: `state since workStart updated tool agents`.
struct SessionRecord: Equatable {
    let id: String
    let state: String
    let since, workStart, updated: Double
    let tool: String
    let agents: Int

    static func parse(id: String, line: String) -> SessionRecord? {
        let p = line.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ").map(String.init)
        guard p.count >= 4, let since = Double(p[1]), let work = Double(p[2]), let updated = Double(p[3]) else { return nil }
        return SessionRecord(id: id, state: p[0], since: since, workStart: work, updated: updated,
                             tool: p.count > 4 ? p[4] : "-", agents: p.count > 5 ? Int(p[5]) ?? 0 : 0)
    }
}

enum ActivityTiming {
    static let staleWorking = 1200.0   // no hook for 20 min while busy: the terminal is probably gone
    static let doneHold = 8.0          // celebrate this long, then idle
    static let blip = 3.0              // oops / denied flash, then back to thinking
    static let errorHold = 60.0
    static let staleWaiting = 7200.0
}

/// What one session shows right now and how urgent it is (higher wins); nil when it has nothing to show.
private func classify(_ r: SessionRecord, now: Double, interrupted: (String) -> Bool) -> (Activity, Int)? {
    let age = now - r.since
    switch r.state {
    case "waiting":   // a prompt may wait a while, but not past 2 h (pane closed without SessionEnd)
        if now - r.updated > ActivityTiming.staleWaiting || interrupted(r.id) { return nil }
        return (.needsYou(question: r.tool == "question"), 5)
    case "broken":
        return age < ActivityTiming.errorHold ? (.error, 4) : nil
    case "done":
        return age < ActivityTiming.doneHold ? (.done(turn: max(0, r.since - r.workStart)), 1) : nil
    case "oops", "denied", "thinking", "working", "compacting":
        if now - r.updated > ActivityTiming.staleWorking || interrupted(r.id) { return nil }
        if r.state == "oops" && age < ActivityTiming.blip { return (.oops, 3) }
        if r.state == "denied" && age < ActivityTiming.blip { return (.denied, 3) }
        if r.state == "working" { return (.working(ToolKind(rawValue: r.tool) ?? .other), 2) }
        if r.state == "compacting" { return (.compacting, 2) }
        return (r.agents > 0 ? .working(.agent) : .thinking, 2)
    default:
        return nil
    }
}

/// Reduces every live session to the one activity the bar shows, plus the session it came from.
func reduceActivity(_ sessions: [SessionRecord], now: Double, interrupted: (String) -> Bool) -> (activity: Activity, focus: String?) {
    var best: (Activity, Int, SessionRecord)?
    for r in sessions {
        guard let (a, rank) = classify(r, now: now, interrupted: interrupted) else { continue }
        if best == nil || rank > best!.1 || (rank == best!.1 && r.updated > best!.2.updated) { best = (a, rank, r) }
    }
    if let best { return (best.0, best.2.id) }
    return (.idle, sessions.max { $0.updated < $1.updated }?.id)
}

enum Transcript {
    static let marker = "[Request interrupted by user"

    /// True when the last conversation message (user / assistant) is Claude Code's interrupt marker (Esc, or a
    /// rejected permission prompt): those end a turn without any hook. Metadata lines Claude Code appends after it
    /// (last-prompt, ai-title, cost-state, ...) are skipped.
    static func endsInterrupted(path: String) -> Bool {
        guard let fh = FileHandle(forReadingAtPath: path) else { return false }
        defer { try? fh.close() }
        let size = (try? fh.seekToEnd()) ?? 0
        try? fh.seek(toOffset: size > 65536 ? size - 65536 : 0)   // last-prompt lines repeat the whole prompt
        let data = fh.readDataToEndOfFile()
        for line in data.split(separator: UInt8(ascii: "\n")).reversed() {
            guard let o = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any],
                  let type = o["type"] as? String else { continue }   // the first line of the tail may be cut
            guard type == "user" || type == "assistant" else { continue }
            guard type == "user", let msg = o["message"] as? [String: Any] else { return false }
            if let text = msg["content"] as? String { return text.hasPrefix(marker) }
            let blocks = msg["content"] as? [[String: Any]] ?? []
            return blocks.contains { $0["type"] as? String == "text" && ($0["text"] as? String ?? "").hasPrefix(marker) }
        }
        return false
    }
}

/// Reads the hook's files: ~/.claude/claudebar/sessions/<id> and meta/<id> (transcript, cwd, Otty pane id).
final class SessionStore {
    let base: URL
    init(base: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/claudebar")) {
        self.base = base
    }

    private func meta(_ id: String) -> [String] {
        let url = base.appendingPathComponent("meta").appendingPathComponent(id)
        return (try? String(contentsOf: url, encoding: .utf8))?.components(separatedBy: "\n") ?? []
    }

    func poll(now: Double) -> (activity: Activity, focus: String?, paneId: String?, since: Double?, agents: Int) {
        let fm = FileManager.default
        let dir = base.appendingPathComponent("sessions")
        var records: [SessionRecord] = []
        for name in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where !name.hasPrefix(".") && !name.contains(".") {
            let url = dir.appendingPathComponent(name)
            guard let line = try? String(contentsOf: url, encoding: .utf8),
                  let r = SessionRecord.parse(id: name, line: line) else { continue }
            if now - r.updated > 12 * 3600 {   // abandoned session
                try? fm.removeItem(at: url)
                try? fm.removeItem(at: base.appendingPathComponent("meta").appendingPathComponent(name))
                continue
            }
            records.append(r)
        }
        let (a, focus) = reduceActivity(records, now: now) { id in
            let m = self.meta(id)
            return !m.isEmpty && !m[0].isEmpty && Transcript.endsInterrupted(path: m[0])
        }
        let pane = focus.map { meta($0) }.flatMap { $0.count > 2 ? $0[2] : nil }
        let r = records.first { $0.id == focus }
        return (a, focus, pane, r?.since, r?.agents ?? 0)
    }
}
