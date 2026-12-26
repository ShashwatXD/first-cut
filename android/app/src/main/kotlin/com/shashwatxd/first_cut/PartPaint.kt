package com.shashwatxd.first_cut

import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.RgbMatrix

/**
 * Draws the effect of a part, and the transitions at its start and end. All times count in the
 * finished video. The numbers come from `PartEffect` and `PartTransition` in Dart.
 */
@OptIn(UnstableApi::class)
class PartPaint(
    private val startMs: Long,
    val endMs: Long,
    private val coverMs: Long,
    private val coverIn: Int,
    private val coverOut: Int,
    /** Three rows of three numbers. */
    private val colors: List<Float>,
) : RgbMatrix {
    val isVisible = coverIn != NONE || coverOut != NONE || colors != PLAIN

    override fun getMatrix(presentationTimeUs: Long, useHdr: Boolean): FloatArray {
        val timeMs = presentationTimeUs / 1000f
        val isStart = timeMs - startMs < endMs - timeMs
        val cover = if (isStart) coverIn else coverOut
        val distanceMs = if (isStart) timeMs - startMs else endMs - timeMs
        val picture = if (cover == NONE) 1f else (distanceMs / coverMs).coerceIn(0f, 1f)
        val light = if (cover == WHITE) 1f - picture else 0f

        // OpenGL wants the columns one after the other.
        val matrix = FloatArray(16)
        for (row in 0..2) {
            for (column in 0..2) {
                matrix[column * 4 + row] = colors[row * 3 + column] * picture
            }
            matrix[12 + row] = light
        }
        matrix[15] = 1f
        return matrix
    }

    private companion object {
        const val NONE = 0
        const val WHITE = 2
        val PLAIN = listOf(1f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 1f)
    }
}
