package com.run4share.run4share

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.opengl.GLES20
import androidx.annotation.OptIn
import androidx.media3.common.VideoFrameProcessingException
import androidx.media3.common.util.GlProgram
import androidx.media3.common.util.GlUtil
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BaseGlShaderProgram
import androidx.media3.effect.GlEffect

/**
 * The sticker pictures, each from its start until the next one's and the
 * last one until the end. They take [fadeUs] to become visible. Only the
 * current one is kept: each is 8 MB.
 */
class Stickers(
    private val files: List<String>,
    private val startsUs: List<Long>,
    private val fadeUs: Long,
) {
    private var index = -1
    private lateinit var picture: Bitmap

    fun at(timeUs: Long): Bitmap {
        // Frame times are rounded: one a hair early belongs to the next.
        val wanted = startsUs.indexOfLast { it <= timeUs + SLACK_US }.coerceAtLeast(0)
        if (wanted != index) {
            // Media3 multiplies by the transparency itself; done twice,
            // shadows and glows get a dark edge.
            val options = BitmapFactory.Options().apply { inPremultiplied = false }
            picture = checkNotNull(BitmapFactory.decodeFile(files[wanted], options)) {
                "overlay"
            }
            index = wanted
        }
        return picture
    }

    /** 0 before the first one's turn, 1 once they have faded in. */
    fun visible(timeUs: Long): Float {
        val since = timeUs - startsUs.first()
        return when {
            since + SLACK_US < 0 -> 0f
            fadeUs == 0L -> 1f
            else -> (since.toFloat() / fadeUs).coerceIn(0f, 1f)
        }
    }

    private companion object {
        const val SLACK_US = 1000L
    }
}

/**
 * The stickers with bright, pale parts of the clip in front of them. The
 * same numbers as in lib/features/video/video_motion.dart.
 */
@OptIn(UnstableApi::class)
class BehindClouds(private val stickers: Stickers) : GlEffect {
    override fun toGlShaderProgram(context: Context, useHdr: Boolean): BaseGlShaderProgram =
        Program(stickers, useHdr)

    private class Program(private val stickers: Stickers, useHdr: Boolean) :
        BaseGlShaderProgram(useHdr, 1) {
        private val program = GlProgram(VERTEX, FRAGMENT)
        private val texture = GlUtil.generateTexture()
        private var shown: Bitmap? = null

        init {
            program.setBufferAttribute(
                "aPosition",
                GlUtil.getNormalizedCoordinateBounds(),
                GlUtil.HOMOGENEOUS_COORDINATE_VECTOR_SIZE,
            )
        }

        override fun configure(inputWidth: Int, inputHeight: Int) = Size(inputWidth, inputHeight)

        override fun drawFrame(inputTexId: Int, presentationTimeUs: Long) {
            try {
                val picture = stickers.at(presentationTimeUs)
                if (picture !== shown) {
                    GlUtil.setTexture(texture, picture)
                    shown = picture
                }
                program.use()
                program.setSamplerTexIdUniform("uClip", inputTexId, 0)
                program.setSamplerTexIdUniform("uStickers", texture, 1)
                program.setFloatUniform("uVisible", stickers.visible(presentationTimeUs))
                program.bindAttributesAndUniforms()
                GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
                GlUtil.checkGlError()
            } catch (e: GlUtil.GlException) {
                throw VideoFrameProcessingException(e, presentationTimeUs)
            }
        }

        override fun release() {
            super.release()
            try {
                program.delete()
                GlUtil.deleteTexture(texture)
            } catch (e: GlUtil.GlException) {
                throw VideoFrameProcessingException(e)
            }
        }
    }

    private companion object {
        const val VERTEX = """
            attribute vec4 aPosition;
            varying vec2 vAt;
            void main() {
              gl_Position = aPosition;
              vAt = aPosition.xy * 0.5 + 0.5;
            }
        """

        /** Bitmaps start at the top, the clip at the bottom. */
        const val FRAGMENT = """
            precision highp float;
            uniform sampler2D uClip;
            uniform sampler2D uStickers;
            uniform float uVisible;
            varying vec2 vAt;
            void main() {
              vec4 clip = texture2D(uClip, vAt);
              vec4 sticker = texture2D(uStickers, vec2(vAt.x, 1.0 - vAt.y));
              float pale = dot(clip.rgb, vec3(0.5, 0.2, 0.3));
              float front = clamp((pale - 0.74) / (0.92 - 0.74), 0.0, 1.0);
              float seen = sticker.a * uVisible * (1.0 - front);
              gl_FragColor = vec4(mix(clip.rgb, sticker.rgb, seen), clip.a);
            }
        """
    }
}
