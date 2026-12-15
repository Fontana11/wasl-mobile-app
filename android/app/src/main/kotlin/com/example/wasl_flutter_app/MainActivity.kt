/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/android/app/src/main/kotlin/com/example/wasl_flutter_app/MainActivity.kt
 * Exact Purpose: Native Android Kotlin bridge exposing MethodChannel
 *   "com.wasl.app/native_bridge" for real SmsManager SMS dispatch.
 * Connected Files & Dependencies: egypt_emergency_service.dart, AndroidManifest.xml.
 * Key Methods: sendSms(phone, message).
 * =============================================================================
 */

package com.example.wasl_flutter_app

import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.wasl.app/native_bridge"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "sendSms") {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")
                    if (phone.isNullOrBlank() || message.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "Phone and message required", null)
                        return@setMethodCallHandler
                    }
                    try {
                        @Suppress("DEPRECATION")
                        val smsManager = SmsManager.getDefault()
                        val parts = smsManager.divideMessage(message)
                        smsManager.sendMultipartTextMessage(phone, null, parts, null, null)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SMS_FAILED", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
