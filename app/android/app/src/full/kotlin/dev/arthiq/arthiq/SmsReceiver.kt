package dev.arthiq.arthiq

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/** `full` flavour only. Sender gate, then content gate, before anything is stored. */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        val gates = Capture.gates(context)
        // A long SMS arrives as several parts from the same sender.
        val grouped = LinkedHashMap<String, StringBuilder>()
        var at = System.currentTimeMillis()
        for (p in parts) {
            val from = p.originatingAddress ?: continue
            grouped.getOrPut(from) { StringBuilder() }.append(p.messageBody ?: "")
            at = p.timestampMillis
        }
        val pending = goAsync()
        Thread {
            try {
                for ((from, body) in grouped) {
                    val text = body.toString()
                    if (gates.checkSms(from, text) == GateDecision.ACCEPTED) {
                        Capture.onGatedEvent(context, "sms", from, null, text, at)
                    }
                }
            } finally {
                pending.finish()
            }
        }.start()
    }
}
