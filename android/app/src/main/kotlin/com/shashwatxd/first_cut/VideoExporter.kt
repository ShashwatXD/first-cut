package com.shashwatxd.first_cut

import android.content.ContentValues
import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.annotation.RequiresApi
import androidx.media3.common.C
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

@OptIn(UnstableApi::class)
class VideoExporter(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private class Job(val transformer: Transformer, val output: File, val result: MethodChannel.Result)

    private val channel = MethodChannel(messenger, "first_cut/video_export")
    private val mainThread = Handler(Looper.getMainLooper())
    private val exportFolder = File(context.cacheDir, "exports")
    private var job: Job? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        cancel()
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "export" -> export(
                call.argument("path")!!,
                call.argument("parts")!!,
                call.argument<Number>("coverMs")!!.toLong(),
                result,
            )
            "cancel" -> {
                cancel()
                result.success(null)
            }
            "saveToGallery" -> saveToGallery(File(call.argument<String>("path")!!), result)
            else -> result.notImplemented()
        }
    }

    private fun export(
        path: String,
        parts: List<Map<String, Any>>,
        coverMs: Long,
        result: MethodChannel.Result,
    ) {
        cancel()
        exportFolder.deleteRecursively()
        exportFolder.mkdirs()
        val output = File(exportFolder, "first-cut-${System.currentTimeMillis()}.mp4")

        val paths = parts.map { it.getValue("path") as String }
        // Videos of another size are made to fit the first video of the project.
        val fit = if (paths.all { it == path }) null else fitInto(path)
        var partStartMs = 0L
        val items = parts.zip(paths) { part, partPath ->
            fun number(key: String) = part.getValue(key) as Number
            val startMs = number("startMs").toLong()
            val endMs = number("endMs").toLong()
            val clip = MediaItem.ClippingConfiguration.Builder()
                .setStartPositionMs(startMs)
                .setEndPositionMs(endMs)
                .build()
            val source = MediaItem.Builder()
                .setUri(Uri.fromFile(File(partPath)))
                .setClippingConfiguration(clip)
                .build()
            val paint = PartPaint(
                startMs = partStartMs,
                endMs = partStartMs + endMs - startMs,
                coverMs = coverMs,
                coverIn = number("coverIn").toInt(),
                coverOut = number("coverOut").toInt(),
                colors = (part.getValue("colors") as List<*>).map { (it as Number).toFloat() },
            )
            partStartMs = paint.endMs
            val pictureEffects = listOfNotNull<Effect>(fit, paint.takeIf { it.isVisible })
            EditedMediaItem.Builder(source).setEffects(Effects(emptyList(), pictureEffects)).build()
        }
        // A silent video next to one with sound gets silence of its own.
        val hasSound = paths.distinct().any { read(it) { hasSound() } }
        val tracks = if (hasSound) setOf(C.TRACK_TYPE_VIDEO, C.TRACK_TYPE_AUDIO) else setOf(C.TRACK_TYPE_VIDEO)
        val sequence = EditedMediaItemSequence.Builder(tracks).addItems(items).build()
        val composition = Composition.Builder(sequence).build()
        val transformer = Transformer.Builder(context).addListener(
            object : Transformer.Listener {
                override fun onCompleted(composition: Composition, exportResult: ExportResult) = finish()

                override fun onError(
                    composition: Composition,
                    exportResult: ExportResult,
                    exportException: ExportException,
                ) = fail(exportException)
            },
        ).build()

        job = Job(transformer, output, result)
        transformer.start(composition, output.path)
        reportProgress()
    }

    private fun reportProgress() {
        val job = job ?: return
        val progress = ProgressHolder()
        if (job.transformer.getProgress(progress) == Transformer.PROGRESS_STATE_AVAILABLE) {
            channel.invokeMethod("progress", progress.progress / 100.0)
        }
        mainThread.postDelayed(::reportProgress, PROGRESS_INTERVAL_MS)
    }

    private fun finish() {
        val job = takeJob() ?: return
        runInBackground(job.result) { describe(job.output) }
    }

    private fun fail(error: ExportException) {
        val job = takeJob() ?: return
        job.output.delete()
        val code = when {
            exportFolder.usableSpace < LOW_SPACE_BYTES -> "no_space"
            error.errorCode in UNSUPPORTED_ERRORS -> "unsupported"
            else -> "failed"
        }
        job.result.error(code, error.errorCodeName, null)
    }

    private fun cancel() {
        val job = takeJob() ?: return
        job.transformer.cancel()
        job.output.delete()
        job.result.error("cancelled", null, null)
    }

    private fun takeJob(): Job? {
        mainThread.removeCallbacksAndMessages(null)
        return job.also { job = null }
    }

    private fun fitInto(path: String): Presentation {
        val (width, height) = read(path) { uprightSize() }
        return Presentation.createForWidthAndHeight(width, height, Presentation.LAYOUT_SCALE_TO_FIT)
    }

    private fun describe(video: File): Map<String, Any> {
        val (width, height) = read(video.path) { uprightSize() }
        return mapOf(
            "path" to video.path,
            "width" to width,
            "height" to height,
            "bytes" to video.length(),
            "canSaveToGallery" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q),
        )
    }

    private fun <T> read(path: String, value: MediaMetadataRetriever.() -> T): T {
        val metadata = MediaMetadataRetriever()
        try {
            metadata.setDataSource(path)
            return metadata.value()
        } finally {
            metadata.release()
        }
    }

    private fun MediaMetadataRetriever.hasSound() =
        extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) != null

    private fun MediaMetadataRetriever.uprightSize(): Pair<Int, Int> {
        fun number(key: Int) = extractMetadata(key)?.toInt() ?: 0
        val width = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
        val height = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
        val isTurned = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180 != 0
        return if (isTurned) height to width else width to height
    }

    private fun saveToGallery(video: File, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error("unsupported", "Needs Android 10", null)
            return
        }
        runInBackground(result) {
            copyToGallery(video)
            null
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun copyToGallery(video: File) {
        val gallery = context.contentResolver
        val details = ContentValues().apply {
            put(MediaStore.Video.Media.DISPLAY_NAME, video.name)
            put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
            put(MediaStore.Video.Media.RELATIVE_PATH, "${Environment.DIRECTORY_MOVIES}/First Cut")
            put(MediaStore.Video.Media.IS_PENDING, 1)
        }
        val collection = MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val entry = gallery.insert(collection, details) ?: throw IOException("The gallery refused the video")
        try {
            val target = gallery.openOutputStream(entry) ?: throw IOException("The gallery did not open")
            target.use { video.inputStream().use { source -> source.copyTo(it) } }
            details.clear()
            details.put(MediaStore.Video.Media.IS_PENDING, 0)
            gallery.update(entry, details, null, null)
        } catch (error: Exception) {
            gallery.delete(entry, null, null)
            throw error
        }
    }

    private fun runInBackground(result: MethodChannel.Result, work: () -> Any?) {
        // A handler of its own, because takeJob clears the queue of mainThread.
        val answers = Handler(Looper.getMainLooper())
        thread {
            try {
                val value = work()
                answers.post { result.success(value) }
            } catch (error: Exception) {
                answers.post { result.error("failed", error.message, null) }
            }
        }
    }

    private companion object {
        const val PROGRESS_INTERVAL_MS = 200L
        const val LOW_SPACE_BYTES = 50L * 1024 * 1024
        val UNSUPPORTED_ERRORS = setOf(
            ExportException.ERROR_CODE_DECODER_INIT_FAILED,
            ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
            ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
            ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
        )
    }
}
