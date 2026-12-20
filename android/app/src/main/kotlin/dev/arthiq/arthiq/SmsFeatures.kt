package dev.arthiq.arthiq

import android.Manifest
import android.content.Context
import android.net.Uri

/** RECEIVE_SMS capture plus the user-triggered READ_SMS backfill. Same in every flavour. */
object SmsFeatures {
    const val available = true
    val permissions: Array<String> = arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS)

    /**
     * One-time, user-triggered. Every message goes through the same sender and
     * content gates as live SMS; rejected messages are dropped in memory.
     */
    fun backfill(ctx: Context, sinceMs: Long): Long {
        val gates = Capture.gates(ctx)
        var queued = 0L
        val cols = arrayOf("address", "body", "date")
        ctx.contentResolver.query(
            Uri.parse("content://sms/inbox"), cols, "date >= ?", arrayOf(sinceMs.toString()), "date ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                val address = c.getString(0) ?: continue
                val body = c.getString(1) ?: continue
                if (gates.checkSms(address, body) != GateDecision.ACCEPTED) continue
                if (Capture.onGatedEvent(ctx, "sms", address, null, body, c.getLong(2), notify = false)) queued++
            }
        }
        if (queued > 0) Capture.nudge(ctx)
        return queued
    }
}
