package com.TrustDecision.TDBehaviorTestDemoFlutter

import android.app.Activity
import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.hardware.Camera
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import com.trustdecision.liveness.cw.st.widget.camera.SenseCamera
import com.trustdecision.liveness.cw.st.widget.camera.SenseCameraPreview
import java.lang.ref.WeakReference
import java.lang.reflect.Method
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.max

/**
 * Demo-only replay hook matching the iOS VideoOutputHook behavior.
 *
 * The SDK camera remains open so its Activity lifecycle is unchanged, while its preview callback is
 * replaced. Every decoded MP4 frame is both rendered over the SDK camera preview and converted to
 * the 640x480 NV21 buffer expected by the liveness detector.
 */
internal object VideoOutputHook : Application.ActivityLifecycleCallbacks {
    private const val TAG = "TDVideoOutputHook"
    private const val PREVIEW_WIDTH = 640
    private const val PREVIEW_HEIGHT = 480
    private const val FRAME_INTERVAL_MS = 33L
    private const val ATTACH_RETRY_MS = 100L
    private const val MAX_ATTACH_RETRIES = 30
    private const val LIVENESS_ACTIVITY_CLASS =
        "com.trustdecision.liveness.cw.st.module.TDLivenessActivity"

    private val mainHandler = Handler(Looper.getMainLooper())
    private val generation = AtomicLong(0L)

    @Volatile
    private var enabled = false
    private var application: Application? = null
    private var session: ReplaySession? = null

    fun startHook(activity: Activity) {
        runOnMain {
            stopSession()
            enabled = true
            if (application == null) {
                application = activity.application
                activity.application.registerActivityLifecycleCallbacks(this)
            }
            Log.d(TAG, "Replay hook enabled")
        }
    }

    fun stopHook() {
        runOnMain {
            enabled = false
            stopSession()
            application?.unregisterActivityLifecycleCallbacks(this)
            application = null
            Log.d(TAG, "Replay hook disabled")
        }
    }

    override fun onActivityResumed(activity: Activity) {
        if (enabled && activity.javaClass.name == LIVENESS_ACTIVITY_CLASS) {
            attachWhenReady(activity, 0)
        }
    }

    override fun onActivityDestroyed(activity: Activity) {
        if (session?.activity?.get() === activity) {
            stopSession()
        }
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

    private fun attachWhenReady(activity: Activity, attempt: Int) {
        mainHandler.postDelayed({
            if (!enabled || activity.isFinishing || activity.isDestroyed) return@postDelayed

            val senseCamera = readField(activity, "mSenseCamera") as? SenseCamera
            val preview = findViewOfType(activity.window.decorView, SenseCameraPreview::class.java)
            if (senseCamera == null || preview == null) {
                if (attempt < MAX_ATTACH_RETRIES) {
                    attachWhenReady(activity, attempt + 1)
                } else {
                    Log.e(TAG, "Unable to attach to the liveness camera")
                }
                return@postDelayed
            }

            startSession(activity, senseCamera, preview)
        }, if (attempt == 0) 0L else ATTACH_RETRY_MS)
    }

    private fun startSession(
        activity: Activity,
        senseCamera: SenseCamera,
        preview: SenseCameraPreview
    ) {
        stopSession()
        if (!enabled) return

        val sessionGeneration = generation.incrementAndGet()
        val imageView = ImageView(activity).apply {
            scaleType = ImageView.ScaleType.FIT_XY
            setBackgroundColor(android.graphics.Color.BLACK)
            contentDescription = null
        }
        preview.addView(
            imageView,
            ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        )
        preview.requestLayout()

        // SenseCamera keeps its own Camera.PreviewCallback indirection. Replacing this callback
        // suppresses real camera bytes without stopping the camera or its SurfaceView.
        senseCamera.setOnPreviewFrameCallback(Camera.PreviewCallback { _, _ -> })

        val retriever = MediaMetadataRetriever()
        val uri = Uri.parse("android.resource://${activity.packageName}/${R.raw.tdbehavior_test_synthetic_liveness_replay}")
        try {
            retriever.setDataSource(activity, uri)
        } catch (error: Exception) {
            Log.e(TAG, "Unable to open replay video", error)
            preview.removeView(imageView)
            senseCamera.setOnPreviewFrameCallback(activity as? Camera.PreviewCallback)
            retriever.release()
            return
        }

        val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
            ?.toLongOrNull()
            ?.coerceAtLeast(1L)
            ?: 1L
        val orientation = (readField(activity, "mFaceOrientation") as? Int ?: 0) and 3
        val previewMethod = try {
            activity.javaClass.getMethod(
                "onPreviewFrame",
                ByteArray::class.java,
                Camera::class.java
            )
        } catch (error: Exception) {
            Log.e(TAG, "Unable to find the SDK preview callback", error)
            preview.removeView(imageView)
            senseCamera.setOnPreviewFrameCallback(activity as? Camera.PreviewCallback)
            retriever.release()
            return
        }
        val executor = Executors.newSingleThreadScheduledExecutor { runnable ->
            Thread(runnable, "td-replay-frame-decoder").apply { isDaemon = true }
        }
        val replaySession = ReplaySession(
            sessionGeneration,
            WeakReference(activity),
            senseCamera,
            preview,
            imageView,
            retriever,
            executor,
            durationMs,
            orientation,
            previewMethod,
            SystemClock.elapsedRealtime()
        )
        session = replaySession

        executor.scheduleWithFixedDelay(
            { decodeAndDeliver(replaySession) },
            0L,
            FRAME_INTERVAL_MS,
            TimeUnit.MILLISECONDS
        )
        Log.d(TAG, "Replay session started: duration=${durationMs}ms, orientation=$orientation")
    }

    private fun decodeAndDeliver(replaySession: ReplaySession) {
        if (!isCurrent(replaySession)) return
        val activity = replaySession.activity.get() ?: return
        val elapsedMs = SystemClock.elapsedRealtime() - replaySession.startedAtMs
        val videoTimeUs = (elapsedMs % replaySession.durationMs) * 1_000L

        val source = try {
            replaySession.retriever.getFrameAtTime(
                videoTimeUs,
                MediaMetadataRetriever.OPTION_CLOSEST
            )
        } catch (error: Exception) {
            Log.e(TAG, "Unable to decode replay frame", error)
            null
        } ?: return

        val portrait = replaySession.orientation % 2 != 0
        val uprightWidth = if (portrait) PREVIEW_HEIGHT else PREVIEW_WIDTH
        val uprightHeight = if (portrait) PREVIEW_WIDTH else PREVIEW_HEIGHT
        val displayBitmap = centerCrop(source, uprightWidth, uprightHeight)
        source.recycle()

        val detectorBitmap = rotateForDetector(displayBitmap, replaySession.orientation)
        val nv21 = bitmapToNv21(detectorBitmap)
        if (detectorBitmap !== displayBitmap) detectorBitmap.recycle()

        if (!isCurrent(replaySession)) {
            displayBitmap.recycle()
            return
        }

        mainHandler.post {
            if (!isCurrent(replaySession)) {
                displayBitmap.recycle()
                return@post
            }
            val previous = replaySession.displayedBitmap
            replaySession.imageView.setImageBitmap(displayBitmap)
            replaySession.displayedBitmap = displayBitmap
            if (previous != null && previous !== displayBitmap) {
                mainHandler.postDelayed({
                    if (!previous.isRecycled) previous.recycle()
                }, 100L)
            }
        }

        // TDLivenessActivity.onPreviewFrame applies its normal isInput gate and forwards the bytes
        // to STLiveness.input using the SDK's original orientation and dimensions.
        try {
            replaySession.previewMethod.invoke(activity, nv21, null)
        } catch (error: Exception) {
            Log.e(TAG, "Unable to deliver replay frame", error)
        }
    }

    private fun stopSession() {
        generation.incrementAndGet()
        val replaySession = session ?: return
        session = null
        // Release the retriever on its decoder thread after any in-flight getFrameAtTime call.
        // Calling release concurrently with native decoding can crash on some Android versions.
        replaySession.executor.execute {
            runCatching { replaySession.retriever.release() }
        }
        replaySession.executor.shutdown()

        val cleanup = {
            val activity = replaySession.activity.get()
            if (activity != null && !activity.isDestroyed) {
                replaySession.senseCamera.setOnPreviewFrameCallback(
                    activity as? Camera.PreviewCallback
                )
            }
            replaySession.imageView.setImageDrawable(null)
            replaySession.preview.removeView(replaySession.imageView)
            replaySession.displayedBitmap?.let {
                if (!it.isRecycled) it.recycle()
            }
            replaySession.displayedBitmap = null
        }
        if (Looper.myLooper() == Looper.getMainLooper()) cleanup() else mainHandler.post(cleanup)
    }

    private fun isCurrent(replaySession: ReplaySession): Boolean =
        enabled && generation.get() == replaySession.generation && session === replaySession

    private fun centerCrop(source: Bitmap, targetWidth: Int, targetHeight: Int): Bitmap {
        val result = Bitmap.createBitmap(targetWidth, targetHeight, Bitmap.Config.ARGB_8888)
        val scale = max(
            targetWidth.toFloat() / source.width.toFloat(),
            targetHeight.toFloat() / source.height.toFloat()
        )
        val dx = (targetWidth - source.width * scale) / 2f
        val dy = (targetHeight - source.height * scale) / 2f
        val matrix = Matrix().apply {
            setScale(scale, scale)
            postTranslate(dx, dy)
        }
        Canvas(result).drawBitmap(source, matrix, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
        return result
    }

    private fun rotateForDetector(displayBitmap: Bitmap, orientation: Int): Bitmap {
        val degrees = -(orientation * 90f)
        if (degrees == 0f) return displayBitmap
        val matrix = Matrix().apply { postRotate(degrees) }
        val rotated = Bitmap.createBitmap(
            displayBitmap,
            0,
            0,
            displayBitmap.width,
            displayBitmap.height,
            matrix,
            true
        )
        if (rotated.width == PREVIEW_WIDTH && rotated.height == PREVIEW_HEIGHT) return rotated
        val normalized = Bitmap.createScaledBitmap(rotated, PREVIEW_WIDTH, PREVIEW_HEIGHT, true)
        rotated.recycle()
        return normalized
    }

    private fun bitmapToNv21(bitmap: Bitmap): ByteArray {
        require(bitmap.width == PREVIEW_WIDTH && bitmap.height == PREVIEW_HEIGHT) {
            "Detector bitmap must be ${PREVIEW_WIDTH}x${PREVIEW_HEIGHT}"
        }
        val pixels = IntArray(PREVIEW_WIDTH * PREVIEW_HEIGHT)
        bitmap.getPixels(pixels, 0, PREVIEW_WIDTH, 0, 0, PREVIEW_WIDTH, PREVIEW_HEIGHT)
        val output = ByteArray(PREVIEW_WIDTH * PREVIEW_HEIGHT * 3 / 2)
        var yIndex = 0
        var uvIndex = PREVIEW_WIDTH * PREVIEW_HEIGHT

        for (row in 0 until PREVIEW_HEIGHT) {
            for (column in 0 until PREVIEW_WIDTH) {
                val color = pixels[row * PREVIEW_WIDTH + column]
                val red = color shr 16 and 0xff
                val green = color shr 8 and 0xff
                val blue = color and 0xff
                val y = ((66 * red + 129 * green + 25 * blue + 128) shr 8) + 16
                val u = ((-38 * red - 74 * green + 112 * blue + 128) shr 8) + 128
                val v = ((112 * red - 94 * green - 18 * blue + 128) shr 8) + 128
                output[yIndex++] = y.coerceIn(0, 255).toByte()
                if (row % 2 == 0 && column % 2 == 0) {
                    output[uvIndex++] = v.coerceIn(0, 255).toByte()
                    output[uvIndex++] = u.coerceIn(0, 255).toByte()
                }
            }
        }
        return output
    }

    private fun readField(instance: Any, name: String): Any? {
        var type: Class<*>? = instance.javaClass
        while (type != null) {
            try {
                return type.getDeclaredField(name).apply { isAccessible = true }.get(instance)
            } catch (_: NoSuchFieldException) {
                type = type.superclass
            } catch (error: Exception) {
                Log.e(TAG, "Unable to read $name", error)
                return null
            }
        }
        return null
    }

    private fun <T : View> findViewOfType(root: View, type: Class<T>): T? {
        if (type.isInstance(root)) return type.cast(root)
        if (root is ViewGroup) {
            for (index in 0 until root.childCount) {
                findViewOfType(root.getChildAt(index), type)?.let { return it }
            }
        }
        return null
    }

    private fun runOnMain(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else mainHandler.post(action)
    }

    private data class ReplaySession(
        val generation: Long,
        val activity: WeakReference<Activity>,
        val senseCamera: SenseCamera,
        val preview: SenseCameraPreview,
        val imageView: ImageView,
        val retriever: MediaMetadataRetriever,
        val executor: ScheduledExecutorService,
        val durationMs: Long,
        val orientation: Int,
        val previewMethod: Method,
        val startedAtMs: Long,
        var displayedBitmap: Bitmap? = null
    )
}
