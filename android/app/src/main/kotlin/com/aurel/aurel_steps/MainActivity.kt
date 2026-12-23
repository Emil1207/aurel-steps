package com.aurel.aurel_steps

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity(), SensorEventListener {
    private val methodChannelName = "com.aurel.steps/native"
    private val eventChannelName = "com.aurel.steps/sensor"
    private val permissionReqCode = 1042

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var sensorSink: EventChannel.EventSink? = null
    private var sensorManager: SensorManager? = null
    private var stepSensor: Sensor? = null
    private var lastCounterValue: Int? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences(AurelWidgetRenderer.PREFS_NAME, Context.MODE_PRIVATE)
                when (call.method) {
                    "loadState" -> {
                        result.success(prefs.getString("state_json", null))
                    }
                    "syncState" -> {
                        val editor = prefs.edit()
                        call.argument<String>("json")?.let { editor.putString("state_json", it) }
                        call.argument<Int>("steps")?.let { editor.putInt("steps", it) }
                        call.argument<Int>("goal")?.let { editor.putInt("goal", it) }
                        call.argument<Int>("pct")?.let { editor.putInt("pct", it) }
                        call.argument<String>("distance")?.let { editor.putString("distance", it) }
                        call.argument<String>("energy")?.let { editor.putString("energy", it) }
                        call.argument<String>("activeMin")?.let { editor.putString("activeMin", it) }
                        call.argument<String>("streak")?.let { editor.putString("streak", it) }
                        call.argument<String>("accentHex")?.let { editor.putString("accentHex", it) }
                        call.argument<String>("brightHex")?.let { editor.putString("brightHex", it) }
                        call.argument<String>("deepHex")?.let { editor.putString("deepHex", it) }
                        call.argument<String>("widgetTheme")?.let { editor.putString("widgetTheme", it) }
                        editor.apply()
                        AurelWidgetRenderer.updateAll(this)
                        result.success(true)
                    }
                    "pinWidget" -> {
                        val kind = call.argument<String>("kind") ?: "small"
                        val cls = if (kind == "medium") {
                            AurelMediumWidgetProvider::class.java
                        } else {
                            AurelSmallWidgetProvider::class.java
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val mgr = AppWidgetManager.getInstance(this)
                            val provider = ComponentName(this, cls)
                            if (mgr.isRequestPinAppWidgetSupported) {
                                result.success(mgr.requestPinAppWidget(provider, null, null))
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "hasStepSensor" -> {
                        result.success(stepSensor != null)
                    }
                    "requestActivityPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.ACTIVITY_RECOGNITION
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                startSensorListening()
                                result.success(true)
                            } else {
                                pendingPermissionResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                                    permissionReqCode
                                )
                            }
                        } else {
                            startSensorListening()
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sensorSink = events
                    startSensorListening()
                }

                override fun onCancel(arguments: Any?) {
                    sensorSink = null
                    stopSensorListening()
                }
            })
    }

    private fun startSensorListening() {
        val sensor = stepSensor ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }
        sensorManager?.unregisterListener(this)
        sensorManager?.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    private fun stopSensorListening() {
        sensorManager?.unregisterListener(this)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionReqCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                startSensorListening()
            }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type != Sensor.TYPE_STEP_COUNTER) return
        val total = event.values[0].toInt()
        val prev = lastCounterValue
        lastCounterValue = total
        if (prev != null && total > prev) {
            sensorSink?.success(total - prev)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onDestroy() {
        stopSensorListening()
        super.onDestroy()
    }
}
