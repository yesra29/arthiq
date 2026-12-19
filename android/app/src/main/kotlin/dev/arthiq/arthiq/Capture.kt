package dev.arthiq.arthiq

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Single funnel for capture sources (SMS receiver, notification listener,
 * backfill). Every source applies the gates first: only gate-passed messages
 * may reach [onGatedEvent]. The durable write happens before any best-effort
 * nudge of Dart. Nothing here logs message text.
 */
object Capture {
    @Volatile var liveApi: QueueFlutterApi? = null

    // Re-posted notifications (updates to the same message) are collapsed
    // within two minutes. Only hashes are kept, never text.
    private const val DEDUP_MS = 2 * 60 * 1000L
    private val recent = LinkedHashMap<Int, Long>()

    @Synchronized
    private fun isRepeat(key: Int, now: Long): Boolean {
        val it = recent.entries.iterator()
        while (it.hasNext()) if (now - it.next().value > DEDUP_MS) it.remove()
        if (recent.containsKey(key)) return true
        recent[key] = now
        return false
    }

    fun gates(ctx: Context) = CaptureGates(GateConfigStore.load(ctx))

    /** Returns true when a row was queued. */
    fun onGatedEvent(
        ctx: Context,
        source: String,
        sender: String?,
        packageName: String?,
        body: String,
        receivedAt: Long = System.currentTimeMillis(),
        notify: Boolean = true,
    ): Boolean {
        val key = listOf(source, sender, packageName, body).hashCode()
        if (source == "notification" && isRepeat(key, System.currentTimeMillis())) return false
        CaptureQueue.get(ctx).enqueue(source, sender, packageName, body, receivedAt)
        if (notify) nudge(ctx)
        return true
    }

    /** Tell a live engine, and schedule a best-effort background drain. */
    fun nudge(ctx: Context) {
        val api = liveApi
        if (api != null) {
            CoroutineScope(Dispatchers.Main).launch {
                try { api.queueChanged() } catch (_: Exception) { /* best effort */ }
            }
        }
        DrainWorker.enqueue(ctx)
    }
}
