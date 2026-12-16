package com.asimptot.yazimi_karistirilan_kelimeler

import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.asimptot.dogru_yazim/update"
        private const val UPDATE_REQUEST_CODE = 4201
    }

    private var channel: MethodChannel? = null
    private var appUpdateManager: AppUpdateManager? = null
    private var installListener: InstallStateUpdatedListener? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val manager = AppUpdateManagerFactory.create(this)
        appUpdateManager = manager

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = ch

        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkForUpdate" -> {
                    manager.appUpdateInfo
                        .addOnSuccessListener { info ->
                            val available =
                                info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                                    info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                            result.success(available)
                        }
                        .addOnFailureListener {
                            result.success(false)
                        }
                }
                "startFlexibleUpdate" -> {
                    registerInstallListener(manager, ch)
                    manager.appUpdateInfo
                        .addOnSuccessListener { info ->
                            if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                                info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                            ) {
                                @Suppress("DEPRECATION")
                                manager.startUpdateFlowForResult(
                                    info,
                                    this,
                                    AppUpdateOptions.defaultOptions(AppUpdateType.FLEXIBLE),
                                    UPDATE_REQUEST_CODE,
                                )
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        }
                        .addOnFailureListener {
                            result.success(false)
                        }
                }
                "completeUpdate" -> {
                    manager.completeUpdate()
                        .addOnSuccessListener { result.success(true) }
                        .addOnFailureListener { result.success(false) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun registerInstallListener(manager: AppUpdateManager, ch: MethodChannel) {
        if (installListener != null) return
        val listener = InstallStateUpdatedListener { state ->
            if (state.installStatus() == InstallStatus.DOWNLOADED) {
                ch.invokeMethod("onUpdateDownloaded", null)
            }
        }
        installListener = listener
        manager.registerListener(listener)
    }

    override fun onResume() {
        super.onResume()
        val manager = appUpdateManager ?: return
        val ch = channel ?: return
        manager.appUpdateInfo.addOnSuccessListener { info ->
            if (info.installStatus() == InstallStatus.DOWNLOADED) {
                ch.invokeMethod("onUpdateDownloaded", null)
            }
        }
    }

    override fun onDestroy() {
        val listener = installListener
        if (listener != null) {
            appUpdateManager?.unregisterListener(listener)
            installListener = null
        }
        super.onDestroy()
    }
}
