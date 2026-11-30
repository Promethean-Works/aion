package works.promethean.aion

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
    }
}
