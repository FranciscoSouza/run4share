# WorkManager (reminders) opens its Room database by reflection. Room's own
# rule keeps the class but not its constructor, which R8 in AGP 9 then
# removes: the release app crashed on opening (found on the Galaxy,
# 11 Dec 2026; debug builds don't show it).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
