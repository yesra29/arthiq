package dev.arthiq.arthiq

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * DEBUG BUILDS ONLY. Injects a fake SMS from a bank header (the gates still
 * apply) to exercise the queue and worker without a real SMS:
 * adb shell am broadcast -a dev.arthiq.arthiq.DEBUG_INJECT -n dev.arthiq.arthiq/.DebugInjectReceiver --es body "fake text"
 */
class DebugInjectReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val body = intent.getStringExtra("body") ?: return
        if (Capture.gates(context).checkSms("AX-HDFCBK-S", body) == GateDecision.ACCEPTED) {
            Capture.onGatedEvent(context, "sms", "AX-HDFCBK-S", null, body)
        }
    }
}
