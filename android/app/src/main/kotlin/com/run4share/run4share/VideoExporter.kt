package com.run4share.run4share

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.OverlaySettings
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.Crop
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.StaticOverlaySettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.concurrent.thread

/**
 * Part of a clip, cropped to the format, with transparent pictures (the
 * stickers, drawn by Flutter) over it: an H.264 MP4 at 30 fps in
 * SDR, made on the phone. iPhone's twin is ios/Runner/VideoExporter.swift;
 * both answer the channel in lib/features/video/video_exporter.dart.
 */
@OptIn(UnstableApi::class)
class VideoExporter(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "run4share/video")
    private val main = Handler(Looper.getMainLooper())
    private var transformer: Transformer? = null
    private var pending: MethodChannel.Result? = null
    private var output: File? = null

    /** Frames drawn by Flutter; used only on [frameThread]. */
    private var frames: FrameWriter? = null
    private val frameThread = Executors.newSingleThreadExecutor()

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> info(call.argument<String>("path")!!, result)
                "thumbnails" -> thumbnails(call, result)
                "export" -> export(call, result)
                "framesStart" -> onFrames(result) {
                    frames?.cancel()
                    frames = FrameWriter(
                        File(call.argument<String>("output")!!),
                        call.argument<Int>("width")!!,
                        call.argument<Int>("height")!!,
                        BIT_RATE,
                    )
                }
                "frame" -> {
                    val rgba = call.arguments as ByteArray
                    onFrames(result) { frames!!.add(rgba) }
                }
                "framesEnd" -> onFrames(result) {
                    frames!!.finish()
                    frames = null
                }
                "framesCancel" -> onFrames(result) {
                    frames?.cancel()
                    frames = null
                }
                "cancel" -> {
                    cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun onFrames(result: MethodChannel.Result, work: () -> Unit) {
        frameThread.execute {
            val done = runCatching(work)
            main.post {
                done.fold(
                    { result.success(null) },
                    { result.error("failed", it.toString(), null) },
                )
            }
        }
    }

    /** The app is closing: nothing more will be asked. */
    fun close() {
        cancel()
        frameThread.execute {
            frames?.cancel()
            frames = null
        }
        frameThread.shutdown()
    }

    /** Stops a running export, whose caller gets "cancelled". */
    fun cancel() {
        transformer?.cancel()
        finish { it.error("cancelled", null, null) }
    }

    private fun info(path: String, result: MethodChannel.Result) {
        thread {
            val answer = runCatching { read(path) }
            main.post {
                answer.fold(
                    { result.success(it) },
                    { result.error("unreadable", it.message, null) },
                )
            }
        }
    }

    private fun thumbnails(call: MethodCall, result: MethodChannel.Result) {
        thread {
            val answer = runCatching {
                pictures(
                    call.argument<String>("path")!!,
                    call.argument<List<Number>>("timesMs")!!.map { it.toLong() },
                    call.argument<Int>("height")!!,
                    call.argument<Boolean>("exact")!!,
                )
            }
            main.post {
                answer.fold(
                    { result.success(it) },
                    { result.error("unreadable", it.message, null) },
                )
            }
        }
    }

    /**
     * Upright JPEGs at [times] (ms), at most [height] high. A frame that
     * can't be read repeats the one before it. [exact] gives the very
     * frame; otherwise the nearest key frame, much faster.
     */
    private fun pictures(
        path: String,
        times: List<Long>,
        height: Int,
        exact: Boolean,
    ): List<ByteArray> {
        val meta = MediaMetadataRetriever()
        try {
            meta.setDataSource(path)
            val option = if (exact) {
                MediaMetadataRetriever.OPTION_CLOSEST
            } else {
                MediaMetadataRetriever.OPTION_CLOSEST_SYNC
            }
            val made = mutableListOf<ByteArray?>()
            for (time in times) {
                val frame = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                    // Keeps the shape; wide enough for any clip.
                    meta.getScaledFrameAtTime(time * 1000, option, height * 4, height)
                } else {
                    meta.getFrameAtTime(time * 1000, option)?.let {
                        val width = (it.width * height / it.height).coerceAtLeast(1)
                        Bitmap.createScaledBitmap(it, width, height, true)
                    }
                }
                val jpeg = frame?.let {
                    ByteArrayOutputStream().use { out ->
                        it.compress(Bitmap.CompressFormat.JPEG, 85, out)
                        out.toByteArray()
                    }
                }
                made += jpeg ?: made.lastOrNull()
            }
            val first = requireNotNull(made.firstNotNullOfOrNull { it }) { "no frame" }
            return made.map { it ?: first }
        } finally {
            meta.release()
        }
    }

    /** The clip as it is seen: upright size, length, HDR or not, sound. */
    private fun read(path: String): Map<String, Any?> {
        val meta = MediaMetadataRetriever()
        val extractor = MediaExtractor()
        try {
            meta.setDataSource(path)
            fun number(key: Int) = meta.extractMetadata(key)?.toIntOrNull() ?: 0
            val width = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
            val height = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
            require(width > 0 && height > 0) { "no video" }
            val turned =
                number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180 != 0
            extractor.setDataSource(path)
            val video = (0 until extractor.trackCount)
                .map { extractor.getTrackFormat(it) }
                .first { it.getString(MediaFormat.KEY_MIME)!!.startsWith("video/") }
            val transfer =
                if (video.containsKey(MediaFormat.KEY_COLOR_TRANSFER)) {
                    video.getInteger(MediaFormat.KEY_COLOR_TRANSFER)
                } else {
                    0
                }
            return mapOf(
                "width" to if (turned) height else width,
                "height" to if (turned) width else height,
                "durationMs" to number(MediaMetadataRetriever.METADATA_KEY_DURATION),
                "frameRate" to frameRate(meta, video),
                "hdr" to (
                    transfer == MediaFormat.COLOR_TRANSFER_HLG ||
                        transfer == MediaFormat.COLOR_TRANSFER_ST2084
                    ),
                "sound" to
                    (meta.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) != null),
            )
        } finally {
            extractor.release()
            meta.release()
        }
    }

    /** Frames over length where the phone counts them, else what it says. */
    private fun frameRate(meta: MediaMetadataRetriever, video: MediaFormat): Double {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val frames = meta
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_FRAME_COUNT)
                ?.toDoubleOrNull()
            val ms = meta
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toDoubleOrNull()
            if (frames != null && ms != null && ms > 0) return frames * 1000 / ms
        }
        return if (video.containsKey(MediaFormat.KEY_FRAME_RATE)) {
            video.getInteger(MediaFormat.KEY_FRAME_RATE).toDouble()
        } else {
            0.0
        }
    }

    private fun export(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", null, null)
            return
        }
        pending = result
        thread {
            val rate = runCatching {
                read(call.argument<String>("input")!!)["frameRate"] as Double
            }
            main.post {
                // Cancelled meanwhile: already answered.
                if (pending !== result) return@post
                rate.fold(
                    { start(call, it) },
                    { e -> finish { it.error("unreadable", e.message, null) } },
                )
            }
        }
    }

    private fun start(call: MethodCall, sourceRate: Double) {
        val overlays = call.argument<List<String>>("overlays")!!
        if (overlays.isEmpty() || !overlays.all { File(it).exists() }) {
            finish { it.error("unreadable", "overlay", null) }
            return
        }
        val stickers = Stickers(
            overlays,
            call.argument<List<Number>>("overlayStartsMs")!!.map { it.toLong() * 1000 },
            call.argument<Int>("fadeMs")!! * 1000L,
        )
        val width = call.argument<Int>("width")!!
        val height = call.argument<Int>("height")!!
        val left = call.argument<Double>("left")!!.toFloat()
        val top = call.argument<Double>("top")!!.toFloat()
        val right = left + call.argument<Double>("cropWidth")!!.toFloat()
        val bottom = top + call.argument<Double>("cropHeight")!!.toFloat()
        val file = File(call.argument<String>("output")!!)
        file.delete()

        val clip = MediaItem.Builder()
            .setUri(Uri.fromFile(File(call.argument<String>("input")!!)))
            .setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionMs(call.argument<Int>("startMs")!!.toLong())
                    .setEndPositionMs(call.argument<Int>("endMs")!!.toLong())
                    .build(),
            )
            .build()
        val item = EditedMediaItem.Builder(clip)
            .setRemoveAudio(!call.argument<Boolean>("sound")!!)
            .setEffects(
                Effects(
                    emptyList(),
                    listOfNotNull(
                        // Only for faster clips (60 fps...): a 30 fps clip
                        // keeps every frame.
                        if (sourceRate > FRAME_RATE * 1.3) {
                            FrameDropEffect.createDefaultFrameDropEffect(FRAME_RATE)
                        } else {
                            null
                        },
                        // From -1 to 1 on both axes, up is positive.
                        Crop(left * 2 - 1, right * 2 - 1, 1 - bottom * 2, 1 - top * 2),
                        Presentation.createForWidthAndHeight(
                            width,
                            height,
                            Presentation.LAYOUT_STRETCH_TO_FIT,
                        ),
                        if (call.argument<Boolean>("behindClouds")!!) {
                            BehindClouds(stickers)
                        } else {
                            OverlayEffect(listOf(StickerOverlay(stickers)))
                        },
                    ),
                ),
            )
            .build()
        val composition = Composition.Builder(
            EditedMediaItemSequence.Builder(item).build(),
        )
            .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL)
            .build()
        val bitRate = (BIT_RATE.toLong() * width * height / (1080 * 1920)).toInt()
        val job = Transformer.Builder(context)
            .setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC)
            .setEncoderFactory(
                DefaultEncoderFactory.Builder(context)
                    .setRequestedVideoEncoderSettings(
                        VideoEncoderSettings.Builder().setBitrate(bitRate).build(),
                    )
                    .build(),
            )
            .addListener(
                object : Transformer.Listener {
                    override fun onCompleted(
                        composition: Composition,
                        exportResult: ExportResult,
                    ) {
                        output = null
                        finish { it.success(null) }
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException,
                    ) = finish {
                        it.error(
                            "failed",
                            "${exportException.errorCodeName}: ${exportException.cause}",
                            null,
                        )
                    }
                },
            )
            .build()
        output = file
        transformer = job
        job.start(composition, file.path)
        main.post(progress)
    }

    private val progress = object : Runnable {
        private val holder = ProgressHolder()

        override fun run() {
            val job = transformer ?: return
            if (job.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) {
                channel.invokeMethod("progress", holder.progress / 100.0)
            }
            main.postDelayed(this, 200)
        }
    }

    /** Answers the waiting call once; an unfinished file is deleted. */
    private fun finish(answer: (MethodChannel.Result) -> Unit) {
        transformer = null
        output?.delete()
        output = null
        val waiting = pending ?: return
        pending = null
        answer(waiting)
    }

    /** The stickers, over the whole picture. */
    private class StickerOverlay(private val stickers: Stickers) : BitmapOverlay() {
        override fun getBitmap(presentationTimeUs: Long) = stickers.at(presentationTimeUs)

        override fun getOverlaySettings(presentationTimeUs: Long): OverlaySettings =
            StaticOverlaySettings.Builder()
                .setAlphaScale(stickers.visible(presentationTimeUs))
                .build()
    }

    private companion object {
        const val FRAME_RATE = 30f

        /** At 1080 x 1920; other sizes in proportion. */
        const val BIT_RATE = 10_000_000
    }
}
