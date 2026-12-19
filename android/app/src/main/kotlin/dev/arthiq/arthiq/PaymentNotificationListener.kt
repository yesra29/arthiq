package dev.arthiq.arthiq

import android.app.Notification
import android.content.ComponentName
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Reads notifications ONLY from allowlisted, enabled apps. A notification from
 * any other app is dropped before its content is even read. Everything that
 * is read still has to pass the transaction content gate.
 */
class PaymentNotificationListener : NotificationListenerService() {

    override fun onListenerDisconnected() {
        // Ask the system to bind us again after it unbinds the listener.
        requestRebind(ComponentName(this, PaymentNotificationListener::class.java))
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val config = GateConfigStore.load(this)
        val app = config.findApp(sbn.packageName)
        if (app == null || !app.enabled) return // never read other apps
        val n = sbn.notification
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = n.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val body = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: return

        val decision = CaptureGates(config).checkNotification(sbn.packageName, title, body)
        if (decision != GateDecision.ACCEPTED) return

        Capture.onGatedEvent(
            this,
            source = "notification",
            sender = if (app.kind == AppKind.SMS) title else null,
            packageName = sbn.packageName,
            body = body,
            receivedAt = sbn.postTime,
        )
    }
}
