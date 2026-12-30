package com.optimistcreative.suno_to_youtube

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Lets other apps (YouTube) read our finished videos, straight from where they're saved. */
class VideoFileProvider : FileProvider()

/**
 * Opens Android's share menu for a finished video.
 *
 * Shares the saved file itself instead of a temporary copy. (The share
 * plugin we used before copied each video into a temp folder and wiped
 * that folder on the next share, so sharing the Shorts broke a YouTube
 * upload of the main video that was still "sending".)
 */
object VideoShare {
    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "suno/share").setMethodCallHandler { call, result ->
            if (call.method == "shareText") {
                shareText(activity, call.argument<String>("text") ?: "", result)
                return@setMethodCallHandler
            }
            if (call.method != "shareVideo") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val path = call.argument<String>("path") ?: throw IllegalArgumentException("no path")
                val title = call.argument<String>("title") ?: ""
                val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.videos", File(path))
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "video/mp4"
                    putExtra(Intent.EXTRA_STREAM, uri)
                    putExtra(Intent.EXTRA_TITLE, title)
                    clipData = ClipData.newRawUri(title, uri)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                val chooser = Intent.createChooser(send, null).apply {
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                activity.startActivity(chooser)
                result.success(null)
            } catch (e: Exception) {
                result.error("share_failed", e.message, null)
            }
        }
    }

    /** "Share OptiRender" in About: a line of text with the Play Store link. */
    private fun shareText(activity: Activity, text: String, result: MethodChannel.Result) {
        try {
            val send = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
            }
            activity.startActivity(Intent.createChooser(send, null))
            result.success(null)
        } catch (e: Exception) {
            result.error("share_failed", e.message, null)
        }
    }
}
