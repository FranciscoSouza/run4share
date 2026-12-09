package com.run4share.run4share

import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File

/**
 * Pictures drawn by Flutter (the video templates), one after another, into
 * an H.264 MP4 at 30 fps. iPhone's twin is ios/Runner/FrameWriter.swift.
 * Use from one thread.
 */
class FrameWriter(
    private val file: File,
    private val width: Int,
    private val height: Int,
    bitRate: Int,
) {
    private val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
    private val muxer: MediaMuxer
    private val info = MediaCodec.BufferInfo()
    private var track = -1
    private var count = 0L

    // One row or half row at a time: much faster than a byte at a time.
    private val lumaRow = ByteArray(width)
    private var chromaRow = ByteArray(0)

    init {
        file.delete()
        muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            codec.configure(
                MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height).apply {
                    setInteger(
                        MediaFormat.KEY_COLOR_FORMAT,
                        MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
                    )
                    setInteger(
                        MediaFormat.KEY_BIT_RATE,
                        (bitRate.toLong() * width * height / (1080 * 1920)).toInt(),
                    )
                    setInteger(MediaFormat.KEY_FRAME_RATE, FRAME_RATE)
                    setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
                    setInteger(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT709)
                    setInteger(MediaFormat.KEY_COLOR_RANGE, MediaFormat.COLOR_RANGE_LIMITED)
                    setInteger(
                        MediaFormat.KEY_COLOR_TRANSFER,
                        MediaFormat.COLOR_TRANSFER_SDR_VIDEO,
                    )
                },
                null,
                null,
                MediaCodec.CONFIGURE_FLAG_ENCODE,
            )
            codec.start()
        } catch (e: Exception) {
            cancel()
            throw e
        }
    }

    /** Returns once the encoder has taken the frame. */
    fun add(rgba: ByteArray) {
        require(rgba.size == width * height * 4) { "frame size" }
        val index = input()
        val image = codec.getInputImage(index) ?: error("no input image")
        fill(image, rgba)
        codec.queueInputBuffer(index, 0, width * height * 3 / 2, time(count), 0)
        count++
        drain(end = false)
    }

    fun finish() {
        codec.queueInputBuffer(input(), 0, 0, time(count), MediaCodec.BUFFER_FLAG_END_OF_STREAM)
        drain(end = true)
        codec.stop()
        codec.release()
        muxer.stop()
        muxer.release()
    }

    /** Stops and deletes the unfinished file. */
    fun cancel() {
        runCatching { codec.release() }
        runCatching { muxer.release() }
        file.delete()
    }

    private fun time(frame: Long) = frame * 1_000_000 / FRAME_RATE

    private fun input(): Int {
        repeat(500) {
            val index = codec.dequeueInputBuffer(10_000)
            if (index >= 0) return index
            drain(end = false)
        }
        error("encoder stuck")
    }

    private fun drain(end: Boolean) {
        var waits = 0
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (end) 10_000 else 0)
            when {
                index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                }
                index >= 0 -> {
                    waits = 0
                    val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    if (info.size > 0 && !config) {
                        muxer.writeSampleData(track, codec.getOutputBuffer(index)!!, info)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                }
                index == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                    if (!end) return
                    check(++waits < 500) { "encoder stuck" }
                }
            }
        }
    }

    /** RGBA to the encoder's YUV 4:2:0: Rec. 709, video range. */
    private fun fill(image: Image, rgba: ByteArray) {
        val (luma, blue, red) = image.planes
        for (y in 0 until height) {
            var i = y * width * 4
            for (x in 0 until width) {
                val r = rgba[i].toInt() and 255
                val g = rgba[i + 1].toInt() and 255
                val b = rgba[i + 2].toInt() and 255
                lumaRow[x] = (((11966 * r + 40254 * g + 4064 * b + 32768) shr 16) + 16).toByte()
                i += 4
            }
            luma.buffer.position(y * luma.rowStride)
            luma.buffer.put(lumaRow)
        }
        chroma(blue, rgba, -6596, -22189, 28784)
        chroma(red, rgba, 28784, -26145, -2639)
    }

    private fun chroma(plane: Image.Plane, rgba: ByteArray, kr: Int, kg: Int, kb: Int) {
        val step = plane.pixelStride
        val buffer = plane.buffer
        val length = (width / 2 - 1) * step + 1
        if (chromaRow.size != length) chromaRow = ByteArray(length)
        for (y in 0 until height / 2) {
            val start = y * plane.rowStride
            // Interleaved planes share the row: keep the other one's bytes.
            if (step > 1) {
                buffer.position(start)
                buffer.get(chromaRow)
            }
            var i = y * 2 * width * 4
            for (x in 0 until width / 2) {
                // The four pixels together; the mean comes with the shift.
                val j = i + width * 4
                val r =
                    (rgba[i].toInt() and 255) + (rgba[i + 4].toInt() and 255) +
                    (rgba[j].toInt() and 255) + (rgba[j + 4].toInt() and 255)
                val g =
                    (rgba[i + 1].toInt() and 255) + (rgba[i + 5].toInt() and 255) +
                    (rgba[j + 1].toInt() and 255) + (rgba[j + 5].toInt() and 255)
                val b =
                    (rgba[i + 2].toInt() and 255) + (rgba[i + 6].toInt() and 255) +
                    (rgba[j + 2].toInt() and 255) + (rgba[j + 6].toInt() and 255)
                chromaRow[x * step] =
                    (((kr * r + kg * g + kb * b + 131072) shr 18) + 128).toByte()
                i += 8
            }
            buffer.position(start)
            buffer.put(chromaRow)
        }
    }

    private companion object {
        const val FRAME_RATE = 30
    }
}
