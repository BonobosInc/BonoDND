package com.bonobo.dnd

import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"com.bonobo.dnd/installer"
		).setMethodCallHandler { call, result ->
			when (call.method) {
				"getInstallerPackage" -> {
					try {
						val installer = applicationContext.packageManager
							.getInstallerPackageName(applicationContext.packageName)
						// Return empty string if null to avoid sending null across platform channel
						result.success(installer ?: "")
					} catch (e: Exception) {
						result.error("ERROR", "Failed to get installer: ${e.message}", null)
					}
				}
				"installApk" -> {
					val apkPath = call.argument<String>("apkPath")
					if (apkPath.isNullOrEmpty()) {
						result.error("installApk", "apkPath is null", null)
					} else {
						installApk(apkPath, result)
					}
				}
				else -> result.notImplemented()
			}
		}
	}

	private fun installApk(apkPath: String, result: MethodChannel.Result) {
		val apkFile = File(apkPath)
		if (!apkFile.exists() || apkFile.length() <= 0) {
			result.success(false)
			return
		}

		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
			!packageManager.canRequestPackageInstalls()
		) {
			result.error(
				"INSTALL_FAILED_PERMISSION_DENIED",
				"Permission to install unknown apps is required",
				null
			)
			return
		}

		try {
			val apkUri: Uri = FileProvider.getUriForFile(
				applicationContext,
				"$packageName.fileProvider",
				apkFile
			)
			val intent = Intent(Intent.ACTION_VIEW).apply {
				addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
				addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
				setDataAndType(apkUri, "application/vnd.android.package-archive")
			}
			startActivity(intent)
			result.success(true)
		} catch (e: Exception) {
			result.error("INSTALL_FAILED", e.message, null)
		}
	}
}
