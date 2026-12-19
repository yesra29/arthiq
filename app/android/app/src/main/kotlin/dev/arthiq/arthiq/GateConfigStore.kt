package dev.arthiq.arthiq

import android.content.Context

/**
 * Persists the gate configuration Dart last pushed, so capture works while the
 * Flutter engine is not running. Holds only package names and sender headers.
 */
object GateConfigStore {
    private const val FILE = "arthiq_gates"

    @Volatile private var cached: GateConfig? = null

    fun load(ctx: Context): GateConfig {
        cached?.let { return it }
        val p = ctx.applicationContext.getSharedPreferences(FILE, Context.MODE_PRIVATE)
        val cfg = if (!p.contains("senders")) {
            GateConfig.defaults()
        } else {
            GateConfig(
                senders = p.getStringSet("senders", emptySet())!!.toSet(),
                apps = (p.getStringSet("apps", emptySet()) ?: emptySet()).mapNotNull { parseApp(it) },
                requireAccountOrRefForPaymentApps = p.getBoolean("requireRef", false),
            )
        }
        cached = cfg
        return cfg
    }

    fun save(ctx: Context, cfg: GateConfig) {
        ctx.applicationContext.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit()
            .putStringSet("senders", cfg.senders)
            .putStringSet("apps", cfg.apps.map { "${it.packageName}|${it.kind.name}|${it.enabled}" }.toSet())
            .putBoolean("requireRef", cfg.requireAccountOrRefForPaymentApps)
            .apply()
        cached = cfg
    }

    private fun parseApp(s: String): NotificationApp? {
        val parts = s.split('|')
        if (parts.size != 3) return null
        val kind = runCatching { AppKind.valueOf(parts[1]) }.getOrNull() ?: return null
        return NotificationApp(parts[0], kind, parts[2].toBoolean())
    }
}
