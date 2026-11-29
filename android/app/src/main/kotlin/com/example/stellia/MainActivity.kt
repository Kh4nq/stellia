package com.example.stellia

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import kotlin.math.atan2
import kotlin.math.hypot

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val sensors = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "stellia/ticket_motion")
            .setStreamHandler(object : EventChannel.StreamHandler, SensorEventListener {
                private var sink: EventChannel.EventSink? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    val sensor = sensors.getDefaultSensor(Sensor.TYPE_GRAVITY)
                        ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                    if (sensor == null || !sensors.registerListener(this, sensor, 33000)) {
                        events.error("unavailable", "No gravity sensor", null)
                        return
                    }
                    sink = events
                }

                override fun onCancel(arguments: Any?) {
                    sensors.unregisterListener(this)
                    sink = null
                }

                override fun onSensorChanged(event: SensorEvent) {
                    val (x, y, z) = event.values
                    if (hypot(x, hypot(y, z)) < 1f) return
                    @Suppress("DEPRECATION")
                    val rotation = when (windowManager.defaultDisplay.rotation) {
                        Surface.ROTATION_90 -> 90
                        Surface.ROTATION_180 -> 180
                        Surface.ROTATION_270 -> 270
                        else -> 0
                    }
                    sink?.success(listOf(
                        Math.toDegrees(atan2(x, hypot(y, z)).toDouble()),
                        Math.toDegrees(atan2(y, z).toDouble()),
                        rotation
                    ))
                }

                override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
            })
    }
}
