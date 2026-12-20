package dev.arthiq.arthiq

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        current = this
    }

    override fun onDestroy() {
        if (current === this) current = null
        super.onDestroy()
    }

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

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_REQUEST) {
            val granted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingPermission?.invoke(granted)
            pendingPermission = null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == PICK_PDF) {
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            pendingPick?.invoke(uri)
            pendingPick = null
        }
    }

    companion object {
        const val PICK_PDF = 7002
        @Volatile var pendingPick: ((Uri?) -> Unit)? = null
        const val SMS_REQUEST = 7001
        @Volatile var current: MainActivity? = null
        @Volatile var pendingPermission: ((Boolean) -> Unit)? = null
    }
}
