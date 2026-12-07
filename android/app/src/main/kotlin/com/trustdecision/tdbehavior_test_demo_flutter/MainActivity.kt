package com.TrustDecision.TDBehaviorTestDemoFlutter

import android.os.Debug
import android.os.Process
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "tdbehavior_test_demo/native"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startReplayHook" -> {
                    VideoOutputHook.startHook(this)
                    result.success(null)
                }
                "stopReplayHook" -> {
                    VideoOutputHook.stopHook()
                    result.success(null)
                }
                "cpuTimeMs" -> result.success(Process.getElapsedCpuTime())
                "pssKb" -> result.success(Debug.getPss())
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        VideoOutputHook.stopHook()
        super.onDestroy()
    }
}
