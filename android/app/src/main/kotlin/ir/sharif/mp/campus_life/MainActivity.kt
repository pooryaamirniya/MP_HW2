package ir.sharif.mp.s401170518

import android.app.Activity
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/** Android's document picker provides backup files without storage permissions. */
class MainActivity : FlutterActivity() {
    companion object {
        private const val FILE_CHANNEL = "campuslife/files"
        private const val EXPORT_REQUEST = 49101
        private const val IMPORT_REQUEST = 49102
        private const val MAX_BACKUP_BYTES = 5 * 1024 * 1024
        private const val REMINDER_PERMISSION = 49103
    }

    private var pendingResult: MethodChannel.Result? = null
    private var pendingExport: String? = null
    private var notificationPermissionResult: MethodChannel.Result? = null
    private var biometricInProgress = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        configureReminders(flutterEngine)
        configureBiometrics(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "exportJson" && call.method != "importJson") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pendingResult != null) {
                    result.error("picker_busy", "Another file operation is already open.", null)
                    return@setMethodCallHandler
                }

                try {
                    if (call.method == "exportJson") {
                        val json = call.arguments as? String
                        if (json == null || json.toByteArray(Charsets.UTF_8).size > MAX_BACKUP_BYTES) {
                            result.error("invalid_backup", "Expected JSON text no larger than 5 MB.", null)
                            return@setMethodCallHandler
                        }
                        pendingResult = result
                        pendingExport = json
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, "CampusLife-401170518.json")
                        }
                        startActivityForResult(intent, EXPORT_REQUEST)
                    } else {
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain", "text/json"))
                        }
                        startActivityForResult(intent, IMPORT_REQUEST)
                    }
                } catch (error: Exception) {
                    pendingResult = null
                    pendingExport = null
                    result.error("picker_unavailable", error.message ?: "The document picker could not open.", null)
                }
            }
    }

    private fun configureBiometrics(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "campuslife/biometrics")
            .setMethodCallHandler { call, result ->
                val available = Build.VERSION.SDK_INT >= 30 &&
                    getSystemService(BiometricManager::class.java).canAuthenticate(
                        BiometricManager.Authenticators.BIOMETRIC_STRONG
                    ) == BiometricManager.BIOMETRIC_SUCCESS
                when (call.method) {
                    "available" -> result.success(available)
                    "authenticate" -> {
                        if (!available || biometricInProgress || Build.VERSION.SDK_INT < 30) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        biometricInProgress = true
                        fun finish(authenticated: Boolean) {
                            if (!biometricInProgress) return
                            biometricInProgress = false
                            result.success(authenticated)
                        }
                        try {
                            val labels = call.arguments as? Map<*, *>
                            BiometricPrompt.Builder(this)
                                .setTitle(labels?.get("title") as? String ?: "Unlock CampusLife")
                                .setNegativeButton(labels?.get("cancel") as? String ?: "Use PIN", mainExecutor) { _, _ ->
                                    finish(false)
                                }
                                .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                                .build()
                                .authenticate(CancellationSignal(), mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                                    override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                                        finish(true)
                                    }
                                    override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                                        finish(false)
                                    }
                                })
                        } catch (_: Exception) {
                            finish(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun configureReminders(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "campuslife/reminders")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "replace", "restore" -> try {
                        ReminderReceiver.replace(this, call.arguments as String, call.method == "restore")
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("schedule_failed", error.message, null)
                    }
                    "requestPermission" -> when {
                        ReminderReceiver.canNotify(this) -> result.success(true)
                        Build.VERSION.SDK_INT < 33 ||
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED -> result.success(false)
                        notificationPermissionResult != null -> result.success(false)
                        else -> {
                            notificationPermissionResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS), REMINDER_PERMISSION
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REMINDER_PERMISSION) {
            notificationPermissionResult?.success(ReminderReceiver.canNotify(this))
            notificationPermissionResult = null
        }
    }

    @Deprecated("Android document picker compatibility callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != EXPORT_REQUEST && requestCode != IMPORT_REQUEST) return
        val result = pendingResult ?: return
        val json = pendingExport
        // Keep the pending slot occupied during IO to prevent overlapping operations.
        val uri: Uri? = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pendingResult = null
            pendingExport = null
            result.success(if (requestCode == EXPORT_REQUEST) false else null)
            return
        }
        Thread {
            try {
                val response: Any? = if (requestCode == EXPORT_REQUEST) {
                    val payload = json ?: throw IllegalStateException("Backup content is missing.")
                    val stream = contentResolver.openOutputStream(uri, "wt")
                        ?: throw IllegalStateException("The selected file could not be opened.")
                    stream.use { it.write(payload.toByteArray(Charsets.UTF_8)) }
                    true
                } else {
                    val stream = contentResolver.openInputStream(uri)
                        ?: throw IllegalStateException("The selected file could not be opened.")
                    stream.use { input ->
                        val bytes = ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            if (bytes.size() + count > MAX_BACKUP_BYTES) {
                                throw IllegalArgumentException("Backup files must be no larger than 5 MB.")
                            }
                            bytes.write(buffer, 0, count)
                        }
                        bytes.toString(Charsets.UTF_8.name())
                    }
                }
                runOnUiThread {
                    pendingResult = null
                    pendingExport = null
                    result.success(response)
                }
            } catch (error: Exception) {
                runOnUiThread {
                    pendingResult = null
                    pendingExport = null
                    result.error("file_operation_failed", error.message ?: "The backup file operation failed.", null)
                }
            }
        }.start()
    }
}
