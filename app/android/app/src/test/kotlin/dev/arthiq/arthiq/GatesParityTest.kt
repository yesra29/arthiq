package dev.arthiq.arthiq

import java.io.File
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Runs the Kotlin gates over the corpus the Dart gates produced (test/fixtures/gate_parity.json). */
class GatesParityTest {
    private fun name(d: GateDecision) = when (d) {
        GateDecision.ACCEPTED -> "accepted"
        GateDecision.REJECTED_SENDER -> "rejectedSender"
        GateDecision.REJECTED_PACKAGE -> "rejectedPackage"
        GateDecision.REJECTED_CONTENT -> "rejectedContent"
    }

    @Test
    fun matchesDartGatesOnWholeCorpus() {
        val file = listOf("../../test/fixtures/gate_parity.json", "test/fixtures/gate_parity.json")
            .map { File(it) }.first { it.exists() }
        val cases = JSONObject(file.readText()).getJSONArray("cases")
        val strict = CaptureGates(GateConfig.defaults().copy(requireAccountOrRefForPaymentApps = true))
        val relaxed = CaptureGates(GateConfig.defaults().copy(requireAccountOrRefForPaymentApps = false))
        assertTrue(cases.length() > 500)
        var mismatches = 0
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            for ((gates, key) in listOf(strict to "strict", relaxed to "relaxed")) {
                val got = if (c.getString("kind") == "sms") {
                    gates.checkSms(c.getString("sender"), c.getString("body"))
                } else {
                    gates.checkNotification(
                        c.getString("package"),
                        if (c.isNull("title")) null else c.getString("title"),
                        c.getString("body"),
                    )
                }
                if (name(got) != c.getString(key)) mismatches++
            }
        }
        assertEquals("gate decisions differing from Dart", 0, mismatches)
    }
}
