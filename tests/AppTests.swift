import Foundation

func testJumpURLFallback() {
    check(ottyURL(paneId: "1a15b4f10d4_3")?.absoluteString == "otty://pane/p_1a15b4f10d4_3", "otty pane url")
    check(ottyURL(paneId: "") == nil, "empty pane id -> nil")
    check(ottyURL(paneId: nil) == nil, "missing pane id -> nil")
    check(ottyURL(paneId: "a/b?c") == nil, "unsafe pane id -> nil")
}

func runAppTests() { testJumpURLFallback(); testStepAsideOnlyForActiveScreenshotUI(); testBurnInShift(); testFrameRate(); testJournalLines(); testDiaryLine() }

func testBurnInShift() {
    // OLED care: the whole world drifts a point at a time, never more than 2 pt, every few minutes.
    var seen = Set<CGFloat>(), last = burnInShift(0), maxStep: CGFloat = 0
    for t in stride(from: 0.0, through: 7200, by: 10) {
        let s = burnInShift(t); seen.insert(s); maxStep = max(maxStep, abs(s - last)); last = s
    }
    check(seen.count >= 5 && seen.allSatisfy { abs($0) <= 2 }, "drifts over -2 ... 2 pt (\(seen.sorted()))")
    check(maxStep <= 1, "one point at a time")
    check(burnInShift(0) == burnInShift(100), "holds still for minutes, not every frame")
}
func testFrameRate() {
    check(framesPerSecond(screensAsleep: true, visible: true, idle: false, touchedAgo: 0) == 0, "screen asleep: no drawing")
    check(framesPerSecond(screensAsleep: false, visible: false, idle: true, touchedAgo: 99) == 0, "bar hidden: no drawing")
    check(framesPerSecond(screensAsleep: false, visible: true, idle: true, touchedAgo: 99) == 30, "idle: 30 fps")
    check(framesPerSecond(screensAsleep: false, visible: true, idle: true, touchedAgo: 0.5) == 60, "being touched: 60 fps")
    check(framesPerSecond(screensAsleep: false, visible: true, idle: false, touchedAgo: 99) == 60, "working: 60 fps")
}

func testStepAsideOnlyForActiveScreenshotUI() {
    check(shouldStepAside(frontmost: "com.apple.screencaptureui"), "screenshot UI active -> step aside")
    check(!shouldStepAside(frontmost: "io.appmakes.otty"), "other app active -> stay")
    check(!shouldStepAside(frontmost: nil), "unknown -> stay")
}

func testJournalLines() {
    let lines = journalLines(["Minnow": 3, "Koi": 1])
    check(lines.count == Fish.allCases.count && lines[0] == "Minnow  ×3" && lines[4] == "Koi  ×1" && lines[1] == "???",
          "journal: every kind listed, unknown as ??? (\(lines))")
}

func testDiaryLine() {
    check(diaryLine(fish: 0, marshmallows: 0, workSeconds: 30) == "Today: a quiet day so far", "quiet day")
    check(diaryLine(fish: 3, marshmallows: 1, workSeconds: 7500) == "Today: 3 fish · 1 marshmallow · 2 h 5 min at work", "busy day")
    var all: [String: Int] = [:]
    for f in Fish.allCases { all[f.name] = 1 }
    check(journalLines(all).first == "🏆 All seven caught!", "a trophy once all seven are caught")
}
