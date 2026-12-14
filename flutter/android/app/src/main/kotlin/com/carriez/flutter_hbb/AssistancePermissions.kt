package com.carriez.flutter_hbb

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionConfig
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

const val CHANNEL_DESCRIPTION = "Demandes et sessions d’assistance"
const val EXTRA_CONTROL = "fleetdesk.control"
const val ASSISTANCE_CHANNEL = "RustDesk" // Keep the installed channel's notification preferences on upgrade.

class AssistancePermissions(private val activity: Activity) {
    // A grant belongs to this activity and can be consumed only once.
    private var grant: Intent? = null
    private var pending: MethodChannel.Result? = null

    // Rename the channel before the first visit to settings, even if it is blocked.
    private fun renameLegacyChannel() {
        if (Build.VERSION.SDK_INT < 26) return
        val manager = activity.getSystemService(NotificationManager::class.java)
        val channel = manager.getNotificationChannel(ASSISTANCE_CHANNEL) ?: return
        if (channel.name != DEFAULT_NOTIFY_TITLE) {
            channel.name = DEFAULT_NOTIFY_TITLE
            channel.description = CHANNEL_DESCRIPTION
            manager.createNotificationChannel(channel)
        }
    }

    private fun channelBlocked(): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val manager = activity.getSystemService(NotificationManager::class.java)
        return manager.getNotificationChannel(ASSISTANCE_CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE
    }

    private fun notificationsEnabled() =
        NotificationManagerCompat.from(activity).areNotificationsEnabled() && !channelBlocked()

    private fun openNotifications() {
        renameLegacyChannel()
        val intent = if (Build.VERSION.SDK_INT >= 26) {
            if (channelBlocked() && NotificationManagerCompat.from(activity).areNotificationsEnabled()) {
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, ASSISTANCE_CHANNEL)
            } else {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            }.putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:" + activity.packageName))
        }
        activity.startActivity(intent)
    }

    fun handle(call: MethodCall, result: MethodChannel.Result): Boolean {
        try {
            when (call.method) {
                "assistance_status" -> result.success(mapOf(
                    "notifications" to notificationsEnabled(),
                    "capture" to (grant != null),
                    "input" to InputService.isOpen,
                    "running" to MainService.isReady,
                    "control" to MainService.controlRequested,
                ))
                "notification_settings" -> {
                    openNotifications()
                    result.success(true)
                }
                "clear_capture" -> {
                    grant = null
                    result.success(true)
                }
                "prepare_capture" -> {
                    if (pending != null || MainService.isReady) {
                        result.success(false)
                        return true
                    }
                    val manager = activity.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                    val intent = if (Build.VERSION.SDK_INT >= 34) {
                        manager.createScreenCaptureIntent(MediaProjectionConfig.createConfigForDefaultDisplay())
                    } else {
                        manager.createScreenCaptureIntent()
                    }
                    grant = null
                    activity.startActivityForResult(intent, REQ_REQUEST_MEDIA_PROJECTION)
                    pending = result
                }
                else -> return false
            }
        } catch (error: RuntimeException) {
            Log.w("Assistance", "Cannot open settings", error)
            result.success(false)
        }
        return true
    }

    fun onResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQ_REQUEST_MEDIA_PROJECTION) return
        val callback = pending ?: return
        pending = null
        grant = data.takeIf { resultCode == Activity.RESULT_OK }
        callback.success(grant != null)
    }

    fun start(control: Boolean): Boolean {
        val data = grant ?: return false
        if (MainService.isReady || !notificationsEnabled() || (control && !InputService.isOpen)) return false
        grant = null
        val intent = Intent(activity, MainService::class.java).apply {
            action = ACT_INIT_MEDIA_PROJECTION_AND_SERVICE
            putExtra(EXT_MEDIA_PROJECTION_RES_INTENT, data)
            putExtra(EXTRA_CONTROL, control)
        }
        return try {
            if (Build.VERSION.SDK_INT >= 26) activity.startForegroundService(intent) != null
            else activity.startService(intent) != null
        } catch (error: RuntimeException) {
            Log.w("Assistance", "Cannot start screen sharing", error)
            false
        }
    }
}
