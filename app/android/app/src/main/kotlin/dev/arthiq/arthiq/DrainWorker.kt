package dev.arthiq.arthiq

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.concurrent.futures.CallbackToFutureAdapter
import androidx.work.ExistingWorkPolicy
import androidx.work.ListenableWorker
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * Best-effort background ingestion: boots a headless Flutter engine and runs
 * the Dart `ingestMain` entrypoint, which imports the queue into Drift.
 * Not verified on a device (see README).
 */
class DrainWorker(ctx: Context, params: WorkerParameters) : ListenableWorker(ctx, params) {

    override fun startWork(): ListenableFuture<Result> =
        CallbackToFutureAdapter.getFuture { completer ->
            val main = Handler(Looper.getMainLooper())
            var engine: FlutterEngine? = null
            var finished = false
            fun finish(result: Result) {
                if (finished) return
                finished = true
                onDone = null
                engine?.destroy()
                completer.set(result)
            }
            main.post {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(applicationContext)
                loader.ensureInitializationCompleteAsync(applicationContext, null, main) {
                    val e = FlutterEngine(applicationContext) // registers generated plugins
                    engine = e
                    QueueHostApi.setUp(e.dartExecutor.binaryMessenger, QueueHost(applicationContext))
                    onDone = { main.post { finish(Result.success()) } }
                    main.postDelayed({ finish(Result.retry()) }, TIMEOUT_MS)
                    e.dartExecutor.executeDartEntrypoint(
                        DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "ingestMain")
                    )
                }
            }
            "arthiq-drain"
        }

    companion object {
        private const val TIMEOUT_MS = 30_000L
        @Volatile var onDone: ((Long) -> Unit)? = null

        fun enqueue(ctx: Context) {
            val request = OneTimeWorkRequestBuilder<DrainWorker>()
                .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
                .build()
            WorkManager.getInstance(ctx)
                .enqueueUniqueWork("arthiq-drain", ExistingWorkPolicy.APPEND_OR_REPLACE, request)
        }
    }
}
