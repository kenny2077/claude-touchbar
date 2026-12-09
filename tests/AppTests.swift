import Foundation

func testJumpURLFallback() {
    check(ottyURL(paneId: "1a15b4f10d4_3")?.absoluteString == "otty://pane/p_1a15b4f10d4_3", "otty pane url")
    check(ottyURL(paneId: "") == nil, "empty pane id -> nil")
    check(ottyURL(paneId: nil) == nil, "missing pane id -> nil")
    check(ottyURL(paneId: "a/b?c") == nil, "unsafe pane id -> nil")
}

func runAppTests() { testJumpURLFallback(); testStepAsideOnlyForActiveScreenshotUI() }

func testStepAsideOnlyForActiveScreenshotUI() {
    check(shouldStepAside(frontmost: "com.apple.screencaptureui"), "screenshot UI active -> step aside")
    check(!shouldStepAside(frontmost: "io.appmakes.otty"), "other app active -> stay")
    check(!shouldStepAside(frontmost: nil), "unknown -> stay")
}
