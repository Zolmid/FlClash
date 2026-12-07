package com.zolmid.zolnit

import android.content.Intent
import android.os.Build
import android.provider.DocumentsContract
import androidx.activity.result.contract.ActivityResultContracts
import androidx.lifecycle.lifecycleScope
import android.view.WindowManager
import com.zolmid.zolnit.plugins.AppPlugin
import com.zolmid.zolnit.plugins.BatteryPlugin
import com.zolmid.zolnit.plugins.ServicePlugin
import com.zolmid.zolnit.plugins.TilePlugin
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : FlutterFragmentActivity() {
    private var replayVisibility: MethodChannel? = null
    private var passkeys: PasskeyBridge? = null
    private var replayResumed = false
    private var replayArmed = false

    private var releaseExport: Pair<File, MethodChannel.Result>? = null
    private val releaseDestination =
        registerForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri ->
            val pending = releaseExport ?: return@registerForActivityResult
            if (uri == null) {
                releaseExport = null
                pending.second.success(false)
                return@registerForActivityResult
            }
            lifecycleScope.launch {
                val saved = withContext(Dispatchers.IO) {
                    try {
                        checkNotNull(contentResolver.openOutputStream(uri, "wt")).use { output ->
                            pending.first.inputStream().use { input -> input.copyTo(output) }
                        }
                        true
                    } catch (_: Exception) {
                        runCatching { DocumentsContract.deleteDocument(contentResolver, uri) }
                        false
                    }
                }
                if (releaseExport !== pending) return@launch
                releaseExport = null
                if (saved) {
                    pending.second.success(true)
                } else {
                    pending.second.error("export_failed", null, null)
                }
            }
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        passkeys = PasskeyBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        replayVisibility = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, "com.zolmid.zolnit/replay_visibility",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "visible") {
                    val secure = window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE != 0
                    val visible = replayResumed && hasWindowFocus() && !secure && !isFinishing && !isDestroyed
                    replayArmed = visible
                    result.success(visible)
                } else {
                    result.notImplemented()
                }
            }
        }
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zolmid.zolnit/web_session")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> {
                        val code = call.argument<String>("code")
                        val destination = call.argument<String>("destination")
                        if (Build.VERSION.SDK_INT < 28 || code == null || !Regex("^[A-Za-z0-9_-]{43}$").matches(code) || destination !in WebSessionActivity.destinations) {
                            result.success(false)
                        } else {
                            if (WebSessionService.activeId != null || WebSessionService.pending != null) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            val id = UUID.randomUUID().toString()
                            WebSessionService.activeId = id
                            WebSessionService.pending = WebSessionService.Companion.Pending(id, code, destination!!, result)
                            try {
                                startActivity(Intent(this, WebSessionActivity::class.java).putExtra("id", id))
                            } catch (_: Exception) {
                                WebSessionService.pending = null
                                WebSessionService.activeId = null
                                result.success(false)
                            }
                        }
                    }
                    "close" -> WebSessionService.close(result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zolmid.zolnit/release_export")
            .setMethodCallHandler { call, result ->
                if (call.method != "save") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val path = call.arguments as? String
                    val file = path?.let { File(it).canonicalFile }
                    val folder = file?.parentFile
                    if (releaseExport != null || file == null || folder == null ||
                        folder.parentFile != cacheDir.canonicalFile ||
                        !folder.name.startsWith("zolnit-manual-") || !file.isFile
                    ) {
                        result.error("export_unavailable", null, null)
                        return@setMethodCallHandler
                    }
                    releaseExport = file to result
                    try {
                        releaseDestination.launch(file.name)
                    } catch (_: Exception) {
                        releaseExport = null
                        result.error("export_unavailable", null, null)
                    }
                } catch (_: java.io.IOException) {
                    result.error("export_unavailable", null, null)
                }
            }
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        releaseExport?.second?.error("export_unavailable", null, null)
        releaseExport = null
        passkeys?.close()
        passkeys = null
        replayVisibility?.setMethodCallHandler(null)
        replayVisibility = null
        WebSessionService.close()
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }

    override fun onResume() {
        super.onResume()
        replayResumed = true
    }

    override fun onPause() {
        replayResumed = false
        revokeReplayIfArmed()
        super.onPause()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) revokeReplayIfArmed()
    }

    private fun revokeReplayIfArmed() {
        if (!replayArmed) return
        replayArmed = false
        replayVisibility?.invokeMethod("revoke", null)
    }
}
