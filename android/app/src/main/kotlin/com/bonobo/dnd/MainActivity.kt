package com.bonobo.dnd

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.Settings as AndroidSettings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
	private val folderExecutor = Executors.newSingleThreadExecutor()

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"com.bonobo.dnd/folder_store"
		).setMethodCallHandler { call, result ->
			val treeUriValue = call.argument<String>("treeUri")
			if (treeUriValue.isNullOrEmpty()) {
				result.error("invalid_args", "treeUri is required", null)
				return@setMethodCallHandler
			}
			val treeUri = Uri.parse(treeUriValue)
			val folderId = call.argument<String>("folderId")
			val fileId = call.argument<String>("fileId")
			folderExecutor.execute {
				try {
					val value: Any? = when (call.method) {
						"prepareManagedFolder" -> prepareManagedFolder(treeUri)
						"listFiles" -> listFolderFiles(treeUri, folderId)
						"writeFile" -> {
							val name = call.argument<String>("name")
							val bytes = call.argument<ByteArray>("bytes")
							if (folderId == null || name.isNullOrEmpty() || bytes == null) {
								throw IllegalArgumentException("folderId, name and bytes are required")
							}
							writeFolderFile(treeUri, folderId, name, bytes)
						}
						"readFile" -> {
							if (fileId == null) throw IllegalArgumentException("fileId is required")
							readFolderFile(treeUri, fileId)
						}
						"deleteFile" -> {
							if (fileId == null) throw IllegalArgumentException("fileId is required")
							deleteFolderFile(treeUri, fileId)
						}
						"releaseGrant" -> {
							try {
								contentResolver.releasePersistableUriPermission(
									treeUri,
									Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
								)
							} catch (_: SecurityException) {
							}
							true
						}
						else -> {
							runOnUiThread { result.notImplemented() }
							return@execute
						}
					}
					runOnUiThread { result.success(value) }
				} catch (error: SecurityException) {
					runOnUiThread {
						result.error("permission_denied", error.message ?: "Folder access was revoked", null)
					}
				} catch (error: FileNotFoundException) {
					runOnUiThread {
						result.error("not_found", error.message ?: "The selected folder is unavailable", null)
					}
				} catch (error: Exception) {
					runOnUiThread {
						result.error("io_error", error.message ?: "Folder operation failed", null)
					}
				}
			}
		}

		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"com.bonobo.dnd/device_info"
		).setMethodCallHandler { call, result ->
			when (call.method) {
				"getDeviceName" -> result.success(resolveDeviceName())
				else -> result.notImplemented()
			}
		}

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

	private data class SafChild(
		val id: String,
		val name: String,
		val mime: String,
		val size: Long?,
		val modifiedAt: Long?
	)

	private fun resolveDeviceName(): String {
		try {
			val configured = AndroidSettings.Global.getString(
				contentResolver,
				AndroidSettings.Global.DEVICE_NAME
			)
			if (!configured.isNullOrBlank()) return configured.trim()
		} catch (_: Exception) {
		}
		val manufacturer = Build.MANUFACTURER
			.orEmpty()
			.trim()
			.replaceFirstChar { it.uppercase() }
		val model = Build.MODEL.orEmpty().trim()
		return when {
			manufacturer.isEmpty() -> model.ifBlank { "Android" }
			model.isEmpty() -> manufacturer
			model.startsWith(manufacturer, ignoreCase = true) -> model
			else -> "$manufacturer $model"
		}
	}

	private fun prepareManagedFolder(treeUri: Uri): Map<String, Any> {
		try {
			contentResolver.takePersistableUriPermission(
				treeUri,
				Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
			)
		} catch (_: SecurityException) {
			// The picker may already have persisted the grant.
		}
		val rootId = DocumentsContract.getTreeDocumentId(treeUri)
		val rootName = displayName(treeUri, rootId) ?: "Folder"
		val folderId: String
		val parentLabel: String
		when {
			rootName.equals("Backups", ignoreCase = true) -> {
				// The user picked the managed folder itself; reuse it instead of
				// creating BonoDND/Backups/BonoDND/Backups.
				folderId = rootId
				parentLabel = "BonoDND"
			}
			rootName.equals("BonoDND", ignoreCase = true) -> {
				// The user picked the BonoDND folder; reuse/create its Backups child.
				folderId = ensureChildFolder(treeUri, rootId, "Backups")
				parentLabel = "BonoDND"
			}
			else -> {
				val bonoId = ensureChildFolder(treeUri, rootId, "BonoDND")
				folderId = ensureChildFolder(treeUri, bonoId, "Backups")
				parentLabel = rootName
			}
		}
		return mapOf("folderId" to folderId, "parentLabel" to parentLabel)
	}

	private fun ensureChildFolder(treeUri: Uri, parentId: String, name: String): String {
		val existing = queryChildren(treeUri, parentId).firstOrNull {
			it.name == name && it.mime == DocumentsContract.Document.MIME_TYPE_DIR
		}
		if (existing != null) return existing.id
		val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentId)
		val created = DocumentsContract.createDocument(
			contentResolver,
			parentUri,
			DocumentsContract.Document.MIME_TYPE_DIR,
			name
		) ?: throw IOException("Could not create folder $name")
		return DocumentsContract.getDocumentId(created)
	}

	private fun displayName(treeUri: Uri, documentId: String): String? {
		val uri = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId)
		contentResolver.query(
			uri,
			arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
			null,
			null,
			null
		)?.use { cursor ->
			if (cursor.moveToFirst()) {
				val index = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
				if (index >= 0 && !cursor.isNull(index)) return cursor.getString(index)
			}
		}
		return null
	}

	private fun queryChildren(treeUri: Uri, folderId: String): List<SafChild> {
		val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, folderId)
		val projection = arrayOf(
			DocumentsContract.Document.COLUMN_DOCUMENT_ID,
			DocumentsContract.Document.COLUMN_DISPLAY_NAME,
			DocumentsContract.Document.COLUMN_MIME_TYPE,
			DocumentsContract.Document.COLUMN_SIZE,
			DocumentsContract.Document.COLUMN_LAST_MODIFIED
		)
		val result = mutableListOf<SafChild>()
		contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
			val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
			val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
			val mimeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
			val sizeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
			val modifiedIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
			while (cursor.moveToNext()) {
				val id = if (idIndex >= 0) cursor.getString(idIndex) else continue
				val name = if (nameIndex >= 0) cursor.getString(nameIndex) else continue
				val mime = if (mimeIndex >= 0) cursor.getString(mimeIndex) ?: "" else ""
				val size = if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) cursor.getLong(sizeIndex) else null
				val modified = if (modifiedIndex >= 0 && !cursor.isNull(modifiedIndex)) cursor.getLong(modifiedIndex) else null
				result.add(SafChild(id, name, mime, size, modified))
			}
		}
		return result
	}

	private fun listFolderFiles(treeUri: Uri, folderId: String?): List<Map<String, Any?>> {
		if (folderId == null) throw IllegalArgumentException("folderId is required")
		return queryChildren(treeUri, folderId)
			.filter { it.mime != DocumentsContract.Document.MIME_TYPE_DIR }
			.map {
				mapOf(
					"id" to it.id,
					"name" to it.name,
					"size" to it.size,
					"modifiedAt" to it.modifiedAt
				)
			}
	}

	private fun writeFolderFile(
		treeUri: Uri,
		folderId: String,
		name: String,
		bytes: ByteArray
	): Map<String, Any> {
		val existing = queryChildren(treeUri, folderId).firstOrNull { it.name == name }
		if (existing != null) {
			val existingUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.id)
			try {
				DocumentsContract.deleteDocument(contentResolver, existingUri)
			} catch (_: FileNotFoundException) {
			}
		}
		val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, folderId)
		val mime = if (name.endsWith(".json")) "application/json" else "application/octet-stream"
		val created = DocumentsContract.createDocument(contentResolver, parentUri, mime, name)
			?: throw IOException("Could not create backup file $name")
		contentResolver.openOutputStream(created, "wt")?.use { stream ->
			stream.write(bytes)
			stream.flush()
		} ?: throw IOException("Could not open backup file $name for writing")
		return mapOf(
			"id" to DocumentsContract.getDocumentId(created),
			"name" to (displayName(treeUri, DocumentsContract.getDocumentId(created)) ?: name),
			"size" to bytes.size
		)
	}

	private fun readFolderFile(treeUri: Uri, fileId: String): ByteArray {
		val uri = DocumentsContract.buildDocumentUriUsingTree(treeUri, fileId)
		return contentResolver.openInputStream(uri)?.use { it.readBytes() }
			?: throw FileNotFoundException("Backup file is unavailable")
	}

	private fun deleteFolderFile(treeUri: Uri, fileId: String): Boolean {
		val uri = DocumentsContract.buildDocumentUriUsingTree(treeUri, fileId)
		return try {
			DocumentsContract.deleteDocument(contentResolver, uri)
		} catch (_: FileNotFoundException) {
			true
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
