package cz.m.slajd

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Jas a zhasinani displeje pri prehravani.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "slajd/screen").setMethodCallHandler { call, result ->
            val on = call.arguments as? Boolean ?: false
            when (call.method) {
                "keepAwake" -> {
                    if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    result.success(null)
                }
                "maxBrightness" -> {
                    val a = window.attributes
                    a.screenBrightness = if (on) 1f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                    window.attributes = a
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
