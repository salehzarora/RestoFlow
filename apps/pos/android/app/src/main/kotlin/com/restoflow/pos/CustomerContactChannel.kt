package com.restoflow.pos

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground, staff-initiated handoff only. No address book, call permission,
 * browser fallback or arbitrary intents. A successful launch is not delivery.
 */
internal class CustomerContactChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "restoflow.pos/customer_contact")

    init {
        channel.setMethodCallHandler { call, result ->
            val phone = call.argument<String>("phone")
            if (phone == null || !Regex("""\+[1-9][0-9]{7,14}""").matches(phone) ||
                activity.isFinishing || activity.isDestroyed || !activity.hasWindowFocus()
            ) {
                result.success(false)
            } else {
                when (call.method) {
                    "dial" -> result.success(open(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", phone, null))))
                    "whatsApp" -> {
                        val text = call.argument<String>("message").orEmpty()
                        val link = Uri.Builder().scheme("https").authority("wa.me")
                            .appendPath(phone.drop(1))
                        if (text.isNotEmpty()) link.appendQueryParameter("text", text)
                        // If both apps are present, hand off to the business client.
                        val uri = link.build()
                        result.success(
                            text.length <= 8192 && listOf("com.whatsapp.w4b", "com.whatsapp").any {
                                open(Intent(Intent.ACTION_VIEW, uri).setPackage(it))
                            },
                        )
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun open(intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (_: ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        false
    }

    fun detach() = channel.setMethodCallHandler(null)
}
