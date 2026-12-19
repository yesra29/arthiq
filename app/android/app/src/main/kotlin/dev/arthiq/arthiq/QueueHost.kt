package dev.arthiq.arthiq

import android.content.Context

/** Pigeon host implementation, registered in the main engine and in the headless worker engine. */
class QueueHost(private val ctx: Context) : QueueHostApi {
    private val queue get() = CaptureQueue.get(ctx)
    override fun fetchPending(limit: Long) = queue.fetch(limit.toInt())
    override fun ack(ids: List<Long>) = queue.ack(ids)
    override fun pendingCount() = queue.pending()
    override fun ingestDone(imported: Long) { DrainWorker.onDone?.invoke(imported) }
    override fun scheduleDrain() { DrainWorker.enqueue(ctx) }
}
