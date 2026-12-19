package dev.arthiq.arthiq

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        QueueHostApi.setUp(messenger, QueueHost(applicationContext))
        Capture.liveApi = QueueFlutterApi(messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        Capture.liveApi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
