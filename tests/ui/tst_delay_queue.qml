import QtQuick
import QtTest
import "../../src/qml"

// Library.afterMs runs callbacks later. A callback that schedules another
// one (a "check again shortly" loop) must not lose it: that dropped the
// EPUB cover queue's recheck, so shared EPUB covers never loaded.
Item {
    id: root

    Library {
        id: lib
    }

    TestCase {
        name: "DelayQueue"

        function test_call_scheduled_from_a_delayed_call_runs() {
            var ran = []
            lib.afterMs(10, function () {
                ran.push("first")
                lib.afterMs(10, function () {
                    ran.push("second")
                    lib.afterMs(10, function () { ran.push("third") })
                })
            })
            lib.afterMs(10, function () { ran.push("sibling") })
            tryVerify(function () { return ran.indexOf("third") >= 0 }, 3000,
                      "a chain of delayed calls runs to the end")
            compare(ran.indexOf("sibling") >= 0, true, "a call due at the same time still runs")
        }

        function test_a_failing_call_does_not_stop_the_others() {
            var ran = false
            lib.afterMs(5, function () { throw new Error("boom") })
            lib.afterMs(5, function () { ran = true })
            tryVerify(function () { return ran }, 3000)
        }
    }
}
