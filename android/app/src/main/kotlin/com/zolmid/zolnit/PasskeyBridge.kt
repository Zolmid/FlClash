package com.zolmid.zolnit

import android.os.Build
import androidx.credentials.CredentialManager
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetPublicKeyCredentialOption
import androidx.credentials.PublicKeyCredential
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.json.JSONObject

internal class PasskeyBridge(private val activity: MainActivity, messenger: BinaryMessenger) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val channel = MethodChannel(messenger, "com.zolmid.zolnit/passkey")
    private var request: Job? = null
    private val available: Boolean
        get() = Build.VERSION.SDK_INT >= 28 && activity.packageName == "com.zolmid.zolnit"

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(available)
                "get" -> authorize(call.arguments as? String, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun authorize(raw: String?, result: MethodChannel.Result) {
        if (!available || request?.isActive == true || activity.isFinishing ||
            activity.isDestroyed || !activity.hasWindowFocus() || raw.isNullOrEmpty() || raw.length > 8192
        ) {
            result.error("unavailable", null, null)
            return
        }
        val options = runCatching { JSONObject(raw) }.getOrNull()
        if (options == null || options.optString("rpId") != "link.zolmid.com" ||
            options.optString("userVerification") != "required" ||
            !Regex("^[A-Za-z0-9_-]{43}$").matches(options.optString("challenge"))
        ) {
            result.error("unavailable", null, null)
            return
        }
        request = scope.launch {
            try {
                val credential = CredentialManager.create(activity).getCredential(
                    context = activity,
                    request = GetCredentialRequest(listOf(GetPublicKeyCredentialOption(raw))),
                ).credential as? PublicKeyCredential
                if (credential == null) result.error("unavailable", null, null)
                else result.success(credential.authenticationResponseJson)
            } catch (_: GetCredentialCancellationException) {
                result.error("cancelled", null, null)
            } catch (_: GetCredentialException) {
                result.error("unavailable", null, null)
            } catch (_: IllegalArgumentException) {
                result.error("unavailable", null, null)
            }
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        scope.cancel()
    }
}
