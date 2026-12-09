import Foundation

private let now = 10_000.0
private func rec(_ id: String, _ state: String, since: Double = now - 1, work: Double = now - 5,
                 updated: Double = now - 1, tool: String = "-", agents: Int = 0) -> SessionRecord {
    SessionRecord(id: id, state: state, since: since, workStart: work, updated: updated, tool: tool, agents: agents)
}
private func act(_ s: [SessionRecord], interrupted: Set<String> = []) -> (activity: Activity, focus: String?) {
    reduceActivity(s, now: now, interrupted: { interrupted.contains($0) })
}

func testParseSixFields() {
    let r = SessionRecord.parse(id: "a", line: "working 1 2 3 read 2\n")
    check(r == SessionRecord(id: "a", state: "working", since: 1, workStart: 2, updated: 3, tool: "read", agents: 2), "parse six fields")
}
func testParseOldFiveFieldLine() {
    check(SessionRecord.parse(id: "a", line: "done 1 2 3 Bash")?.agents == 0, "parse old five-field line")
}
func testParseRejectsGarbage() {
    check(SessionRecord.parse(id: "a", line: "hello world") == nil, "parse rejects garbage")
}
func testPriorityNeedsYouWins() {
    let r = act([rec("w", "working", tool: "read"), rec("q", "waiting", tool: "permission")])
    check(r.activity == .needsYou(question: false) && r.focus == "q", "needsYou wins")
}
func testQuestion() {
    check(act([rec("q", "waiting", tool: "question")]).activity == .needsYou(question: true), "question")
}
func testToolKind() {
    check(act([rec("a", "working", tool: "test")]).activity == .working(.test), "tool kind test")
    check(act([rec("a", "working", tool: "weird")]).activity == .working(.other), "unknown tool kind -> other")
}
func testSubagents() {
    check(act([rec("a", "thinking", agents: 2)]).activity == .working(.agent), "subagents")
}
func testDoneExpires() {
    check(act([rec("a", "done", since: now - 9)]).activity == .idle, "done expires after 8 s")
}
func testDoneTurn() {
    check(act([rec("a", "done", since: now - 1, work: now - 61)]).activity == .done(turn: 60), "done turn length")
}
func testOopsShort() {
    check(act([rec("a", "oops", since: now - 4)]).activity == .thinking, "oops lasts 3 s")
    check(act([rec("a", "oops", since: now - 1)]).activity == .oops, "oops shown first")
}
func testErrorBeatsWorking() {
    check(act([rec("a", "working", tool: "read"), rec("b", "broken")]).activity == .error, "error beats working")
}
func testStaleWorkingIsIdle() {
    check(act([rec("a", "working", updated: now - 1201, tool: "read")]).activity == .idle, "stale working is idle")
}
func testInterruptedTranscriptIsIdle() {
    check(act([rec("a", "working", tool: "read")], interrupted: ["a"]).activity == .idle, "interrupted -> idle")
}
func testTranscriptTail() {
    let p = NSTemporaryDirectory() + "tb-\(getpid()).jsonl"
    try? "{\"type\":\"assistant\"}\n{\"type\":\"user\",\"message\":{\"content\":\"[Request interrupted by user]\"}}\n"
        .write(toFile: p, atomically: true, encoding: .utf8)
    check(Transcript.endsInterrupted(path: p), "transcript interrupted")
    try? "{\"type\":\"user\",\"message\":{\"content\":\"[Request interrupted by user]\"}}\n{\"type\":\"assistant\"}\n"
        .write(toFile: p, atomically: true, encoding: .utf8)
    check(!Transcript.endsInterrupted(path: p), "transcript continues after interrupt")
    check(!Transcript.endsInterrupted(path: p + ".missing"), "missing transcript")
}

func testTranscriptMarkerFollowedByMetadata() {
    // Real layout: Claude Code appends metadata lines after the interrupt marker.
    let p = NSTemporaryDirectory() + "tb-meta-\(getpid()).jsonl"
    let lines = [
        "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\",\"id\":\"t1\"}]}}",
        "{\"type\":\"user\",\"message\":{\"content\":[{\"type\":\"text\",\"text\":\"[Request interrupted by user for tool use]\"}]}}",
        "{\"type\":\"last-prompt\",\"lastPrompt\":\"" + String(repeating: "x", count: 20000) + "\"}",
        "{\"type\":\"ai-title\",\"title\":\"t\"}",
        "{\"type\":\"cost-state\"}",
    ]
    try? (lines.joined(separator: "\n") + "\n").write(toFile: p, atomically: true, encoding: .utf8)
    check(Transcript.endsInterrupted(path: p), "marker followed by metadata lines")
}
func testTranscriptMarkerTextInsideToolInput() {
    let p = NSTemporaryDirectory() + "tb-grep-\(getpid()).jsonl"
    try? "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\",\"input\":{\"pattern\":\"[Request interrupted by user\"}}]}}\n"
        .write(toFile: p, atomically: true, encoding: .utf8)
    check(!Transcript.endsInterrupted(path: p), "marker text inside a tool call is not an interrupt")
}
func testWaitingGoesStaleAfterTwoHours() {
    check(act([rec("q", "waiting", since: now - 7201, updated: now - 7201, tool: "permission")]).activity == .idle,
          "waiting older than 2 h is idle")
    check(act([rec("q", "waiting", since: now - 3600, updated: now - 3600, tool: "permission")]).activity == .needsYou(question: false),
          "waiting 1 h still needs you")
}

func runActivityTests() {
    testTranscriptMarkerFollowedByMetadata(); testTranscriptMarkerTextInsideToolInput(); testWaitingGoesStaleAfterTwoHours()
    testParseSixFields(); testParseOldFiveFieldLine(); testParseRejectsGarbage(); testPriorityNeedsYouWins()
    testQuestion(); testToolKind(); testSubagents(); testDoneExpires(); testDoneTurn(); testOopsShort()
    testErrorBeatsWorking(); testStaleWorkingIsIdle(); testInterruptedTranscriptIsIdle(); testTranscriptTail()
}
