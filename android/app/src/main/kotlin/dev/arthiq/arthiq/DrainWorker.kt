package dev.arthiq.arthiq

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull

/**
 * Best-effort background ingestion: boots a headless Flutter engine and runs
 * the Dart `ingestMain` entrypoint, which imports the queue into Drift and
 * then calls `ingestDone`. Not verified on a device (see README).
 */
class DrainWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {

    override suspend fun doWork(): Result {
        val done = CompletableDeferred<Unit>()
        var engine: FlutterEngine? = null
        try {
            withContext(Dispatchers.Main) {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(applicationContext)
                val ready = CompletableDeferred<Unit>()
                loader.ensureInitializationCompleteAsync(
                    applicationContext, null, Handler(Looper.getMainLooper())
                ) { ready.complete(Unit) }
                ready.await()

                val e = FlutterEngine(applicationContext) // registers generated plugins
                engine = e
                QueueHostApi.setUp(e.dartExecutor.binaryMessenger, QueueHost(applicationContext))
                onDone = { _ -> done.complete(Unit) }
                e.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "ingestMain")
                )
            }
            val finished = withTimeoutOrNull(TIMEOUT_MS) { done.await() } != null
            return if (finished) Result.success() else Result.retry()
        } finally {
            onDone = null
            withContext(Dispatchers.Main) { engine?.destroy() }
        }
    }

    companion object {
        private const val TIMEOUT_MS = 30_000L
        @Volatile var onDone: ((Long) -> Unit)? = null

        fun enqueue(ctx: Context) {
            val request = OneTimeWorkRequestBuilder<DrainWorker>().build()
            WorkManager.getInstance(ctx)
                .enqueueUniqueWork("arthiq-drain", ExistingWorkPolicy.APPEND_OR_REPLACE, request)
        }
    }
}
