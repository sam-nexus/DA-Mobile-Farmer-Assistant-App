# Ignore missing ML Kit language-specific classes (optional)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Ignore deprecated FirebaseInstanceId (used by older ML Kit versions)
-dontwarn com.google.firebase.iid.**

# Optional: keep all ML Kit classes (if still having issues)
-keep class com.google.mlkit.** { *; }