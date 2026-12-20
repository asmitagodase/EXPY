package com.expy.expy

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val UPI_CHANNEL = "com.expy.expy/upi"
        private const val UPI_PAYMENT_REQUEST_CODE = 4401
    }

    private var pendingPaymentResult: MethodChannel.Result? = null
    private var pendingTxnRef: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPI_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInstalledUpiApps" -> {
                        result.success(queryInstalledUpiApps())
                    }

                    "launchUpiApp" -> {
                        val uriString = call.argument<String>("uri")
                        val packageName = call.argument<String>("packageName")
                        val txnRef = call.argument<String>("txnRef")
                        if (uriString.isNullOrBlank()) {
                            result.success(
                                mapOf(
                                    "launched" to false,
                                    "errorMessage" to "Invalid UPI payment URI."
                                )
                            )
                            return@setMethodCallHandler
                        }
                        launchUpiApp(uriString, packageName, txnRef, result)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun queryInstalledUpiApps(): List<Map<String, String>> {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse("upi://pay"))
        val pm = packageManager
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong())
            )
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
        }

        val seen = mutableSetOf<String>()
        val apps = mutableListOf<Map<String, String>>()
        for (info in resolveInfos) {
            val pkg = info.activityInfo.packageName
            if (seen.add(pkg)) {
                val label = info.loadLabel(pm).toString()
                apps.add(
                    mapOf(
                        "packageName" to pkg,
                        "appName" to label
                    )
                )
            }
        }
        return apps
    }

    private fun launchUpiApp(
        uriString: String,
        packageName: String?,
        txnRef: String?,
        result: MethodChannel.Result
    ) {
        if (pendingPaymentResult != null) {
            result.success(
                mapOf(
                    "launched" to false,
                    "errorMessage" to "Another UPI payment request is already in progress."
                )
            )
            return
        }

        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uriString)).apply {
            if (!packageName.isNullOrBlank()) {
                setPackage(packageName)
            }
        }

        if (intent.resolveActivity(packageManager) == null) {
            result.success(
                mapOf(
                    "launched" to false,
                    "errorMessage" to "Selected UPI app is not installed on this device."
                )
            )
            return
        }

        try {
            pendingPaymentResult = result
            pendingTxnRef = txnRef
            @Suppress("DEPRECATION")
            startActivityForResult(intent, UPI_PAYMENT_REQUEST_CODE)
        } catch (ex: Exception) {
            pendingPaymentResult = null
            pendingTxnRef = null
            result.success(
                mapOf(
                    "launched" to false,
                    "errorMessage" to (ex.message ?: "Failed to launch UPI app.")
                )
            )
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode != UPI_PAYMENT_REQUEST_CODE) return

        val callback = pendingPaymentResult ?: return
        val txnRef = pendingTxnRef
        pendingPaymentResult = null
        pendingTxnRef = null

        val rawResponse = data?.getStringExtra("response")
        val parsed = parseUpiResponse(rawResponse)

        callback.success(
            mapOf(
                "launched" to true,
                "rawResponse" to rawResponse,
                "status" to (parsed["status"] ?: if (resultCode == Activity.RESULT_OK) "SUBMITTED" else ""),
                "responseCode" to parsed["responsecode"],
                "approvalRefNo" to parsed["approvalrefno"],
                "txnRef" to (parsed["txnref"] ?: txnRef)
            )
        )
    }

    private fun parseUpiResponse(raw: String?): Map<String, String> {
        if (raw.isNullOrBlank()) return emptyMap()
        val result = mutableMapOf<String, String>()
        raw.split("&").forEach { pair ->
            val idx = pair.indexOf('=')
            if (idx > 0) {
                val key = pair.substring(0, idx).trim().lowercase()
                val value = pair.substring(idx + 1).trim()
                result[key] = value
            }
        }
        return result
    }
}
