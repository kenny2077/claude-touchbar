import Foundation

var passed = 0, failed = 0
func check(_ ok: Bool, _ name: String) {
    if ok { passed += 1 } else { failed += 1; print("FAIL: \(name)") }
}

func testMoodCount() { check(Mood.allCases.count >= 30, "mood count") }

testMoodCount()
runActivityTests()
runDirectorTests()
runAppTests()
runWorldTests()

print("\(passed) passed, \(failed) failed")
exit(Int32(failed))
