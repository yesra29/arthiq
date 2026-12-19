package dev.arthiq.arthiq

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Entry point for capture sources (SMS receiver, notification listener).
 * Callers MUST apply the sender/package and content gates first: only
 * gate-passed messages may reach [onGatedEvent]. The durable write happens
 * before any best-effort notification of Dart.
 */
object Capture {
    @Volatile var liveApi: QueueFlutterApi? = null

    fun onGatedEvent(ctx: Context, source: String, sender: String?, packageName: String?, body: String) {
        CaptureQueue.get(ctx).enqueue(source, sender, packageName, body)
        val api = liveApi
        if (api != null) {
            CoroutineScope(Dispatchers.Main).launch {
                try { api.queueChanged() } catch (_: Exception) { /* best effort */ }
            }
        }
        DrainWorker.enqueue(ctx)
    }
}
