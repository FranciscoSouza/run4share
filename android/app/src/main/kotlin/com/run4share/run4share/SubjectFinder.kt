package com.run4share.run4share

import android.content.Context
import android.graphics.Bitmap
import com.google.android.gms.common.moduleinstall.InstallStatusListener
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.android.gms.common.moduleinstall.ModuleInstallStatusUpdate.InstallState
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation
import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.util.concurrent.Executors

/**
 * Finds who or what stands out in a picture, with ML Kit on the phone
 * (Depth). Answers lib/features/depth/subject_segmenter.dart; the iPhone's
 * twin is SubjectFinder.swift.
 */
class SubjectFinder(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "run4share/subject")
    private val worker = Executors.newSingleThreadExecutor()
    private val segmenter = lazy {
        SubjectSegmentation.getClient(
            SubjectSegmenterOptions.Builder().enableForegroundConfidenceMask().build(),
        )
    }

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "find") find(call, result) else result.notImplemented()
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
        if (segmenter.isInitialized()) segmenter.value.close()
    }

    private fun find(call: MethodCall, result: MethodChannel.Result) {
        val rgba = call.argument<ByteArray>("rgba")
        val width = call.argument<Int>("width") ?: 0
        val height = call.argument<Int>("height") ?: 0
        if (rgba == null || width <= 0 || rgba.size != width * height * 4) {
            result.error("failed", "arguments", null)
            return
        }
        withModel(
            ready = {
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(rgba))
                segmenter.value.process(InputImage.fromBitmap(bitmap, 0))
                    // Off the main thread: two million numbers.
                    .continueWith(worker) { task ->
                        val mask = task.result.foregroundConfidenceMask ?: return@continueWith null
                        mask.rewind()
                        var covered = 0.0
                        val bytes = ByteArray(width * height) {
                            val sure = mask.get().coerceIn(0f, 1f)
                            covered += sure
                            (sure * 255).toInt().toByte()
                        }
                        // Less than this is noise, not a subject.
                        if (covered < width * height * LEAST) null else bytes
                    }
                    // Back on the main thread, where results belong.
                    .addOnSuccessListener { result.success(it) }
                    .addOnFailureListener { result.error("failed", it.message, null) }
            },
            missing = { result.error("unavailable", it, null) },
        )
    }

    /** Runs [ready] once Google Play services has the model. */
    private fun withModel(ready: () -> Unit, missing: (String?) -> Unit) {
        val modules = ModuleInstall.getClient(context)
        var answered = false
        fun once(answer: () -> Unit) {
            if (!answered) {
                answered = true
                answer()
            }
        }
        val listener = object : InstallStatusListener {
            override fun onInstallStatusUpdated(
                update: com.google.android.gms.common.moduleinstall.ModuleInstallStatusUpdate,
            ) {
                when (update.installState) {
                    InstallState.STATE_COMPLETED -> once(ready)
                    InstallState.STATE_FAILED, InstallState.STATE_CANCELED ->
                        once { missing("model ${update.errorCode}") }
                    else -> return
                }
                modules.unregisterListener(this)
            }
        }
        modules.installModules(
            ModuleInstallRequest.newBuilder().addApi(segmenter.value).setListener(listener).build(),
        )
            .addOnSuccessListener {
                if (it.areModulesAlreadyInstalled()) {
                    modules.unregisterListener(listener)
                    once(ready)
                }
            }
            .addOnFailureListener { error -> once { missing(error.message) } }
    }

    private companion object {
        const val LEAST = 0.003
    }
}
