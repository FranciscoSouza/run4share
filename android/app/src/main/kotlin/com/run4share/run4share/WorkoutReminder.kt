package com.run4share.run4share

import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.content.edit
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import org.json.JSONArray
import org.json.JSONObject
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.util.Locale
import java.util.concurrent.TimeUnit

/**
 * "Your workout is ready": Health Connect can't wake an app, so a job looks
 * for new workouts every now and then (Android decides when; 15 minutes at
 * the soonest) and shows one notification for each. Everything happens on
 * the phone. The Dart side is lib/features/reminders/.
 */
class WorkoutReminder(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "run4share/reminder")
    private val memory = ReminderMemory(activity)
    private var asking: MethodChannel.Result? = null
    private var opened: String? = null

    init {
        channel.setMethodCallHandler(::handle)
        takeFrom(activity.intent)
    }

    fun close() = channel.setMethodCallHandler(null)

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "askPermission" -> ask(result)
            "allowed" -> result.success(allowed())
            "canWake" -> result.success(true)
            "start" -> {
                memory.texts = call.argument<String>("texts")
                memory.turnOn()
                schedule()
                result.success(null)
            }
            "stop" -> {
                memory.on = false
                WorkManager.getInstance(activity).cancelUniqueWork(JOB)
                result.success(null)
            }
            "seen" -> {
                memory.markSeen(call.argument<List<String>>("ids").orEmpty())
                result.success(null)
            }
            "takeOpened" -> {
                result.success(opened)
                opened = null
            }
            "openSettings" -> {
                activity.startActivity(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun allowed() = NotificationManagerCompat.from(activity).areNotificationsEnabled()

    private fun ask(result: MethodChannel.Result) {
        // Android 12 and older allow notifications from the start.
        if (allowed() || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(allowed())
            return
        }
        asking?.success(false)
        asking = result
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            PERMISSION_REQUEST,
        )
    }

    /** The answer to [ask]; false when the request wasn't ours. */
    fun answered(requestCode: Int): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        asking?.success(allowed())
        asking = null
        return true
    }

    private fun schedule() {
        WorkManager.getInstance(activity).enqueueUniquePeriodicWork(
            JOB,
            ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<WorkoutReminderWorker>(15, TimeUnit.MINUTES).build(),
        )
    }

    /** A tapped notification, while the app was open. */
    fun onNewIntent(intent: Intent) {
        if (takeFrom(intent)) channel.invokeMethod("opened", null)
    }

    private fun takeFrom(intent: Intent?): Boolean {
        // Reopening the app from Recents repeats the old intent.
        val again = (intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        val id = intent?.getStringExtra(EXTRA_WORKOUT)
        if (again || id == null) return false
        intent.removeExtra(EXTRA_WORKOUT)
        opened = id
        return true
    }

    companion object {
        const val EXTRA_WORKOUT = "run4share.workout"
        private const val JOB = "workout-reminder"
        private const val PERMISSION_REQUEST = 3604
    }
}

/** What the job needs to know while the app is closed. */
class ReminderMemory(context: Context) {
    private val store = context.getSharedPreferences("reminder", Context.MODE_PRIVATE)

    var on: Boolean
        get() = store.getBoolean("on", false)
        set(value) = store.edit { putBoolean("on", value) }

    /** The sentences in the app's language (ReminderTexts in Dart). */
    var texts: String?
        get() = store.getString("texts", null)
        set(value) = store.edit { putString("texts", value) }

    val since: Instant get() = Instant.ofEpochMilli(store.getLong("since", Long.MAX_VALUE / 2))

    /** Only workouts finished from now on. */
    fun turnOn() {
        if (on) return
        store.edit {
            putLong("since", System.currentTimeMillis())
            putBoolean("on", true)
        }
    }

    val seen: List<String>
        get() = JSONArray(store.getString("seen", "[]")).let { all ->
            List(all.length()) { all.getString(it) }
        }

    fun markSeen(ids: List<String>) = store.edit {
        putString("seen", JSONArray((seen + ids).distinct().takeLast(100)).toString())
    }
}

class WorkoutReminderWorker(context: Context, params: WorkerParameters) :
    CoroutineWorker(context, params) {
    private val memory = ReminderMemory(context)

    override suspend fun doWork(): Result {
        try {
            check()
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            // The next round tries again.
            Log.w("run4share", "Reminder: $e")
        }
        return Result.success()
    }

    private suspend fun check() {
        if (!memory.on) return
        val context = applicationContext
        if (HealthConnectClient.getSdkStatus(context) != HealthConnectClient.SDK_AVAILABLE) return
        val client = HealthConnectClient.getOrCreate(context)
        val granted = client.permissionController.getGrantedPermissions()
        val read = HealthPermission.getReadPermission(ExerciseSessionRecord::class)
        if (read !in granted || HealthPermission.PERMISSION_READ_HEALTH_DATA_IN_BACKGROUND !in granted) return

        // A workout that reaches the phone more than a day late isn't news.
        val since = maxOf(memory.since, Instant.now().minus(Duration.ofDays(1)))
        val seen = memory.seen.toSet()
        val new = client.readRecords(
            ReadRecordsRequest(
                ExerciseSessionRecord::class,
                // By start time, so from earlier: long workouts count too.
                TimeRangeFilter.after(since.minus(Duration.ofDays(1))),
            ),
        ).records.filter { it.endTime.isAfter(since) && it.metadata.id !in seen }
        // With the app on screen the workout simply appears on Home.
        if (!onScreen()) {
            val withDistance =
                HealthPermission.getReadPermission(DistanceRecord::class) in granted
            for (workout in new) notify(workout, if (withDistance) metres(client, workout) else 0.0)
        }
        memory.markSeen(new.map { it.metadata.id })
    }

    /** Added up as the health plugin does, so the app shows the same figure. */
    private suspend fun metres(client: HealthConnectClient, workout: ExerciseSessionRecord) =
        client.readRecords(
            ReadRecordsRequest(
                DistanceRecord::class,
                TimeRangeFilter.between(workout.startTime, workout.endTime),
            ),
        ).records.sumOf { it.distance.inMeters }

    private fun onScreen(): Boolean {
        val state = ActivityManager.RunningAppProcessInfo()
        ActivityManager.getMyMemoryState(state)
        return state.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
    }

    private fun notify(workout: ExerciseSessionRecord, metres: Double) {
        val context = applicationContext
        val manager = NotificationManagerCompat.from(context)
        if (!manager.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val texts = JSONObject(memory.texts ?: return)
        val text = sentence(texts, workout, metres) ?: return
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL,
                texts.getString("channel"),
                NotificationManager.IMPORTANCE_DEFAULT,
            ),
        )
        val id = workout.metadata.id
        val open = PendingIntent.getActivity(
            context,
            id.hashCode(),
            Intent(context, MainActivity::class.java)
                .setAction(Intent.ACTION_MAIN)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(WorkoutReminder.EXTRA_WORKOUT, id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.notify(
            id.hashCode(),
            NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_reminder)
                .setColor(0xFF0077BD.toInt())
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    /** "Your 10.02 km morning run is ready to share." */
    private fun sentence(texts: JSONObject, workout: ExerciseSessionRecord, metres: Double): String? {
        val zone = workout.startZoneOffset ?: ZoneId.systemDefault()
        val key = "${sport(workout.exerciseType)}.${part(workout.startTime.atZone(zone).hour)}"
        val sentences = texts.getJSONObject("sentences")
        val distance = metres / texts.getDouble("metresPerUnit")
        // Too short to read as a distance: 0.00.
        if (distance < 0.01) return sentences.optString("$key.plain").ifEmpty { null }
        val number = String.format(Locale.ROOT, "%.2f", distance)
            .replace(".", texts.getString("decimal"))
        return sentences.optString("$key.distance").ifEmpty { null }
            ?.replace("{distance}", "$number ${texts.getString("unit")}")
    }

    private fun sport(type: Int) = when (type) {
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING,
        ExerciseSessionRecord.EXERCISE_TYPE_RUNNING_TREADMILL,
        -> "run"
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING,
        ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY,
        -> "ride"
        ExerciseSessionRecord.EXERCISE_TYPE_HIKING -> "hike"
        ExerciseSessionRecord.EXERCISE_TYPE_WALKING -> "walk"
        else -> "workout"
    }

    /** As run4share names workouts (_hubName in activity_repository.dart). */
    private fun part(hour: Int) = when (hour) {
        in 5..11 -> "morning"
        in 12..13 -> "lunch"
        in 14..17 -> "afternoon"
        in 18..21 -> "evening"
        else -> "night"
    }

    companion object {
        private const val CHANNEL = "workouts"
    }
}
