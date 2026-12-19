package dev.arthiq.arthiq

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * DEBUG BUILDS ONLY. Bypasses the capture gates to exercise the queue and
 * worker on a device:
 * adb shell am broadcast -a dev.arthiq.arthiq.DEBUG_INJECT -n dev.arthiq.arthiq/.DebugInjectReceiver --es body "fake text"
 */
class DebugInjectReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Capture.onGatedEvent(context, "sms", "XX-FAKEBK-S", null, intent.getStringExtra("body") ?: "debug")
    }
}
