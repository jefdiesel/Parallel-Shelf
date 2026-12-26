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

        function waiting() {
            var q = lib._delayQ
            return q.size === undefined ? q.length : q.size
        }

        // Each call to the core has a watch of its own, for when it is never answered. (The watch holds
        // what was sent: a megabyte of a book, at times.)
        function test_an_answered_call_leaves_nothing_waiting() {
            tryVerify(function () { return waiting() === 0 }, 3000)
            var answers = 0
            for (var i = 0; i < 20; i++)
                lib.callVia("parallel_shelf_core", "fileMeta", ["x"], function () { answers++ }, 20000)
            verify(waiting() > 0, "watched while they are out")
            tryVerify(function () { return answers === 20 }, 3000)
            compare(waiting(), 0)
        }

        // It wakes for the call that is due, not ten times a second for as long as one waits.
        function test_it_sleeps_until_a_call_is_due() {
            tryVerify(function () { return waiting() === 0 }, 3000)
            var tick = null, woken = 0, ran = []
            for (var i = 0; i < lib.data.length; i++)
                if (lib.data[i] && lib.data[i].objectName === "delay") tick = lib.data[i]
            verify(tick, "the timer of the queue")
            function count() { woken++ }
            tick.triggered.connect(count)
            lib.afterMs(900, function () { ran.push("late") })
            lib.afterMs(300, function () { ran.push("early") })
            tryVerify(function () { return ran.length === 2 }, 3000)
            tick.triggered.disconnect(count)
            compare(ran, ["early", "late"], "a nearer call is not held up by a later one")
            verify(woken <= 4, "woken " + woken + " times for two calls")
        }

        // The timer stands still while the computer sleeps: a long wait is looked at in between.
        function test_a_long_wait_is_looked_at_in_between() {
            tryVerify(function () { return waiting() === 0 }, 3000)
            var tick = null
            for (var i = 0; i < lib.data.length; i++)
                if (lib.data[i] && lib.data[i].objectName === "delay") tick = lib.data[i]
            var one = lib.afterMs(60000, function () {})
            verify(tick.running && tick.interval <= 5000, "asleep for " + tick.interval)
            lib.dropDelayed(one)
            verify(!tick.running, "nothing waits, nothing runs")
        }

        function test_a_failing_call_does_not_stop_the_others() {
            var ran = false
            lib.afterMs(5, function () { throw new Error("boom") })
            lib.afterMs(5, function () { ran = true })
            tryVerify(function () { return ran }, 3000)
        }
    }
}
