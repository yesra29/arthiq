package dev.arthiq.arthiq

import android.content.Context

/** `store` flavour: no SMS permissions and no SMS code. */
object SmsFeatures {
    const val available = false
    val permissions: Array<String> = emptyArray()
    fun backfill(ctx: Context, sinceMs: Long): Long = 0L
}
