package dev.arthiq.arthiq

/*
 * Capture gates (sender / package and transaction content). This is a port of
 * lib/domain/gates.dart and must stay in step with it: both are checked against
 * the shared corpus test/fixtures/gate_parity.json. Pure Kotlin on purpose (no
 * Android imports) so it is unit-testable on the JVM.
 *
 * Nothing here logs, prints or retains message text.
 */

enum class GateDecision { ACCEPTED, REJECTED_SENDER, REJECTED_PACKAGE, REJECTED_CONTENT }

enum class AppKind { PAYMENT, BANK, SMS }

data class NotificationApp(val packageName: String, val kind: AppKind, val enabled: Boolean = true)

/** A DLT SMS header such as `AX-HDFCBK-S`. */
class SenderHeader private constructor(val region: String, val header: String, val suffix: String) {
    /** Only service (S) and transactional (T) headers are acceptable. */
    val isTransactional: Boolean get() = suffix == "S" || suffix == "T"

    companion object {
        private val pattern = Regex("^([A-Z0-9]{2})-([A-Z0-9]{3,9})-([A-Z])$")

        fun tryParse(raw: String): SenderHeader? {
            val m = pattern.find(raw.trim().uppercase()) ?: return null
            return SenderHeader(m.groupValues[1], m.groupValues[2], m.groupValues[3])
        }
    }
}

/** User-editable gate configuration; Dart pushes it over Pigeon, these are the defaults. */
data class GateConfig(
    val senders: Set<String>,
    val apps: List<NotificationApp>,
    /**
     * When false (the product default) payment-app and bank-app notifications
     * need only amount + verb, because "Paid ₹250 to X" carries no account or
     * UPI ref. Raw SMS is never relaxed.
     */
    val requireAccountOrRefForPaymentApps: Boolean = false,
) {
    fun findApp(packageName: String): NotificationApp? = apps.firstOrNull { it.packageName == packageName }

    companion object {
        val DEFAULT_SENDERS = setOf(
            "HDFCBK", "HDFCBN", "SBIINB", "SBIUPI", "SBICRD", "SBIPSG", "ICICIB", "ICICIT",
            "AXISBK", "KOTAKB", "PNBSMS", "BOIIND", "CANBNK", "UNIONB", "IDFCFB", "INDBNK",
            "YESBNK", "PAYTMB",
        )
        val DEFAULT_APPS = listOf(
            NotificationApp("com.google.android.apps.nbu.paisa.user", AppKind.PAYMENT),
            NotificationApp("com.phonepe.app", AppKind.PAYMENT),
            NotificationApp("net.one97.paytm", AppKind.PAYMENT),
            NotificationApp("in.org.npci.upiapp", AppKind.PAYMENT),
            NotificationApp("com.dreamplug.androidapp", AppKind.PAYMENT),
            // UNVERIFIED bank-app package names: confirm on a device.
            NotificationApp("com.snapwork.hdfc", AppKind.BANK),
            NotificationApp("com.sbi.lotusintouch", AppKind.BANK),
            NotificationApp("com.csam.icici.bank.imobile", AppKind.BANK),
            NotificationApp("com.axis.mobile", AppKind.BANK),
            NotificationApp("com.msf.kbank.mobile", AppKind.BANK),
            NotificationApp("com.google.android.apps.messaging", AppKind.SMS),
            NotificationApp("com.samsung.android.messaging", AppKind.SMS),
        )

        fun defaults() = GateConfig(DEFAULT_SENDERS, DEFAULT_APPS)
    }
}

class CaptureGates(private val config: GateConfig) {

    /** Raw SMS and READ_SMS backfill. */
    fun checkSms(sender: String, body: String): GateDecision {
        if (!senderOk(sender)) return GateDecision.REJECTED_SENDER
        return if (passesContent(body, requireAccountOrRef = true)) GateDecision.ACCEPTED
        else GateDecision.REJECTED_CONTENT
    }

    /**
     * Notifications. SMS apps are validated by the original SMS header carried
     * in [title]; payment and bank apps by package name only.
     */
    fun checkNotification(packageName: String, title: String?, body: String): GateDecision {
        val app = config.findApp(packageName)
        if (app == null || !app.enabled) return GateDecision.REJECTED_PACKAGE
        if (app.kind == AppKind.SMS) {
            if (title == null || !senderOk(title)) return GateDecision.REJECTED_SENDER
            return if (passesContent(body, requireAccountOrRef = true)) GateDecision.ACCEPTED
            else GateDecision.REJECTED_CONTENT
        }
        return if (passesContent(body, requireAccountOrRef = config.requireAccountOrRefForPaymentApps))
            GateDecision.ACCEPTED else GateDecision.REJECTED_CONTENT
    }

    private fun senderOk(raw: String): Boolean {
        val h = SenderHeader.tryParse(raw) ?: return false
        if (!h.isTransactional) return false
        return config.senders.contains(h.header)
    }

    companion object {
        private val I = RegexOption.IGNORE_CASE

        private val amount = Regex("""(?:(?<![a-z])(?:rs\.?|inr)|₹)\s*\d""", I)
        private val verb = Regex(
            """\b(?:debited|debit|credited|credit|withdrawn|spent|sent|paid|received|deposited|refunded|purchased?|deducted)\b""", I,
        )
        private val account = Regex(
            """\b(?:a/?c(?:count)?|acct|card)\b\.?\s*(?:no\.?|number|ending(?:\s+with)?)?\s*[:.\-]?\s*(?:[x*]+\s*)?\d{3,4}(?!\d)""", I,
        )
        private val upiRef = Regex("""\b(?:upi|ref(?:erence)?|rrn)\b(?:[^\d\n]|P2[A-Z]){0,15}\d{6,}""", I)

        private val reject = listOf(
            Regex("""\botp\b""", I),
            Regex("""one[\s-]?time\s+(?:password|pin|passcode)""", I),
            Regex("""verification\s+code|security\s+code|\bcvv\b""", I),
            Regex("""\b(?:over)?due\b(?!\s+to\b)""", I),
            Regex("""\breminder\b""", I),
            Regex("""\boffers?\b""", I),
            Regex("""pre[\s-]?approved""", I),
            Regex("""statement\s+(?:is\s+)?ready""", I),
            Regex("""\b(?:will|to)\s+be\s+(?:debited|credited|charged|deducted)\b""", I),
            Regex("""\b(?:collect|payment|money)\s+requests?\b|\brequested\b""", I),
            Regex("""\b(?:failed|declined|unsuccessful)\b|not\s+successful|could\s+not\s+be\s+processed""", I),
        )

        /** The transaction content gate. */
        fun passesContent(body: String, requireAccountOrRef: Boolean): Boolean {
            if (body.isEmpty() || body.length > 2000) return false
            for (p in reject) if (p.containsMatchIn(body)) return false
            if (!amount.containsMatchIn(body)) return false
            if (!verb.containsMatchIn(body)) return false
            if (requireAccountOrRef && !(account.containsMatchIn(body) || upiRef.containsMatchIn(body))) return false
            return true
        }
    }
}
