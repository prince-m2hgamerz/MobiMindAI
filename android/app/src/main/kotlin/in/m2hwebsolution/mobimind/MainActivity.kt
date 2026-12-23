package `in`.m2hwebsolution.mobimind

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "in.m2hwebsolution.mobimind/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceProfile" -> {
                        try {
                            result.success(collectDeviceProfile())
                        } catch (e: Exception) {
                            result.error("DEVICE_INFO_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun collectDeviceProfile(): Map<String, Any?> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)

        val statFs = StatFs(filesDir.absolutePath)
        val thermalStatus: Int? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            powerManager.currentThermalStatus
        } else {
            null
        }

        val socModel = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Build.SOC_MODEL
        } else {
            Build.HARDWARE
        }

        val abis = Build.SUPPORTED_ABIS?.toList() ?: emptyList()

        return mapOf(
            "totalRamBytes" to memoryInfo.totalMem,
            "availableRamBytes" to memoryInfo.availMem,
            "lowRamDevice" to activityManager.isLowRamDevice,
            "sdkInt" to Build.VERSION.SDK_INT,
            "abi" to (abis.firstOrNull() ?: "unknown"),
            "supportedAbis" to abis,
            "cpuCores" to Runtime.getRuntime().availableProcessors(),
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "socModel" to socModel,
            "hardware" to Build.HARDWARE,
            "totalStorageBytes" to statFs.totalBytes,
            "freeStorageBytes" to statFs.availableBytes,
            "thermalStatus" to thermalStatus,
            "glEsVersion" to activityManager.deviceConfigurationInfo.glEsVersion
        )
    }
}
