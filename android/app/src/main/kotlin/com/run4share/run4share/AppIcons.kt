package com.run4share.run4share

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager

/**
 * Custom app icons (Pro). Each icon is a launcher activity-alias of
 * MainActivity named `Icon<Id>` (AndroidManifest.xml); the launcher shows
 * the one that is enabled. "standard" is the default icon. Keep the ids in
 * step with AppIconStyle (lib/features/app_icon/app_icon.dart).
 */
object AppIcons {
    val IDS = listOf(
        "standard", "white", "black", "mono", "neon", "brasil",
        "run", "ride", "hike", "workout", "medal", "trophy",
    )

    private fun component(context: Context, id: String) = ComponentName(
        context.packageName,
        "com.run4share.run4share.Icon" + id.replaceFirstChar { it.uppercase() },
    )

    private fun enabled(context: Context, id: String): Boolean =
        when (context.packageManager.getComponentEnabledSetting(component(context, id))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED -> false
            // As the manifest says: only the default starts enabled.
            else -> id == "standard"
        }

    fun current(context: Context): String =
        IDS.firstOrNull { enabled(context, it) } ?: "standard"

    /** The new alias first, so there's always one launcher icon. */
    fun choose(context: Context, id: String): Boolean {
        if (id !in IDS) return false
        val pm = context.packageManager
        pm.setComponentEnabledSetting(
            component(context, id),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        for (other in IDS) {
            if (other == id) continue
            pm.setComponentEnabledSetting(
                component(context, other),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
        return true
    }
}
