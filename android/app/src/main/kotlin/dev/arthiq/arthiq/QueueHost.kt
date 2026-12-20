package dev.arthiq.arthiq

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/** Pigeon host implementation, registered in the main engine and in the headless worker engine. */
class QueueHost(private val ctx: Context) : QueueHostApi {
    private val queue get() = CaptureQueue.get(ctx)

    override fun fetchPending(limit: Long) = queue.fetch(limit.toInt())
    override fun ack(ids: List<Long>) = queue.ack(ids)
    override fun pendingCount() = queue.pending()
    override fun ingestDone(imported: Long) { DrainWorker.onDone?.invoke(imported) }
    override fun scheduleDrain() { DrainWorker.enqueue(ctx) }

    override fun setGateConfig(config: GateConfigMessage) {
        GateConfigStore.save(
            ctx,
            GateConfig(
                senders = config.senders.map { it.trim().uppercase() }.toSet(),
                apps = config.apps.mapNotNull { a ->
                    val kind = when (a.kind) {
                        "payment" -> AppKind.PAYMENT
                        "bank" -> AppKind.BANK
                        else -> return@mapNotNull null
                    }
                    NotificationApp(a.packageName, kind, a.enabled)
                },
                requireAccountOrRefForPaymentApps = config.requireAccountOrRefForPaymentApps,
            ),
        )
    }

    override fun captureStatus() = CaptureStatus(
        notificationAccessEnabled = NotificationManagerCompat.getEnabledListenerPackages(ctx).contains(ctx.packageName),
        smsCaptureAvailable = SmsFeatures.available,
        smsPermissionGranted = SmsFeatures.available && SmsFeatures.permissions.all {
            ctx.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
        },
        pending = queue.pending(),
    )

    override fun openNotificationAccessSettings() {
        ctx.startActivity(
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    override fun installedPackages(packageNames: List<String>): List<String> =
        packageNames.filter {
            try {
                ctx.packageManager.getPackageInfo(it, 0)
                true
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
        }

    override suspend fun requestSmsPermission(): Boolean {
        if (!SmsFeatures.available) return false
        if (SmsFeatures.permissions.all { ctx.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }) return true
        val activity = MainActivity.current ?: return false
        return suspendCancellableCoroutine { cont ->
            MainActivity.pendingPermission = { granted -> if (cont.isActive) cont.resume(granted) }
            activity.requestPermissions(SmsFeatures.permissions, MainActivity.SMS_REQUEST)
        }
    }

    override suspend fun pickStatementPdf(maxBytes: Long): PickedPdf? {
        val activity = MainActivity.current ?: return null
        val uri = suspendCancellableCoroutine<android.net.Uri?> { cont ->
            MainActivity.pendingPick = { u -> if (cont.isActive) cont.resume(u) }
            cont.invokeOnCancellation { MainActivity.pendingPick = null }
            @Suppress("DEPRECATION")
            activity.startActivityForResult(
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "application/pdf"
                },
                MainActivity.PICK_PDF,
            )
        } ?: return null
        return kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            try {
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    val out = java.io.ByteArrayOutputStream()
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        total += n
                        if (total > maxBytes) return@use PickedPdf(error = "too_large")
                        out.write(buf, 0, n)
                    }
                    PickedPdf(bytes = out.toByteArray())
                } ?: PickedPdf(error = "read_failed")
            } catch (e: Exception) {
                PickedPdf(error = "read_failed")
            }
        }
    }

    override suspend fun backfillSms(sinceMs: Long): Long {
        if (!SmsFeatures.available) return 0L
        return kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
            SmsFeatures.backfill(ctx, sinceMs)
        }
    }
}
