package works.promethean.aion

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.DocumentsContract
import android.app.Activity
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SAF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFolder" -> pickFolder(result)
                    "grantedFolders" -> result.success(
                        contentResolver.persistedUriPermissions
                            .filter { it.isReadPermission }
                            .map { it.uri.toString() }
                    )
                    "listFiles" -> {
                        val tree = call.argument<String>("treeUri")
                        if (tree == null) {
                            result.error("bad_args", "treeUri is required", null)
                        } else {
                            Thread {
                                try {
                                    val files = listFiles(Uri.parse(tree))
                                    runOnUiThread { result.success(files) }
                                } catch (e: Exception) {
                                    runOnUiThread { result.error("list_failed", e.message, null) }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EMULATOR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPackageInstalled" -> {
                        val name = call.argument<String>("packageName")
                        if (name == null) {
                            result.error("bad_args", "packageName is required", null)
                        } else {
                            result.success(isPackageInstalled(name))
                        }
                    }
                    "startIntent" -> {
                        try {
                            startActivity(buildIntent(call.arguments as Map<*, *>))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("launch_failed", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A folder pick is already in progress", null)
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
        )
        startActivityForResult(intent, PICK_FOLDER)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_FOLDER) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode == Activity.RESULT_OK && uri != null) {
            contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            result.success(uri.toString())
        } else {
            result.success(null)
        }
    }

    private fun listFiles(tree: Uri): List<Map<String, String>> {
        val out = mutableListOf<Map<String, String>>()
        val rootId = DocumentsContract.getTreeDocumentId(tree)
        fun walk(docId: String, prefix: String) {
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, docId)
            val cols = arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            )
            contentResolver.query(children, cols, null, null, null)?.use { c ->
                while (c.moveToNext()) {
                    val id = c.getString(0)
                    val name = c.getString(1)
                    val rel = if (prefix.isEmpty()) name else "$prefix/$name"
                    if (c.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) {
                        walk(id, rel)
                    } else {
                        out.add(mapOf(
                            "uri" to DocumentsContract.buildDocumentUriUsingTree(tree, id).toString(),
                            "relativePath" to rel,
                        ))
                    }
                }
            }
        }
        walk(rootId, "")
        return out
    }

    private fun isPackageInstalled(packageName: String): Boolean =
        try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }

    private fun buildIntent(args: Map<*, *>): Intent {
        val intent = Intent(args["action"] as? String ?: Intent.ACTION_MAIN)
        val data = args["data"] as? String
        val mime = args["mimeType"] as? String
        if (data != null && mime != null) intent.setDataAndType(Uri.parse(data), mime)
        else if (data != null) intent.data = Uri.parse(data)
        else if (mime != null) intent.type = mime
        (args["package"] as? String)?.let { intent.setPackage(it) }
        (args["component"] as? String)?.let {
            val (pkg, cls) = it.split("/", limit = 2)
            intent.component = ComponentName(pkg, cls)
        }
        (args["extras"] as? Map<*, *>)?.forEach { (k, v) ->
            intent.putExtra(k as String, v as String)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return intent
    }

    private companion object {
        const val EMULATOR_CHANNEL = "works.promethean.aion/emulators"
        const val SAF_CHANNEL = "works.promethean.aion/saf"
        const val PICK_FOLDER = 4201
    }
}
