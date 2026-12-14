# Flutter engine & embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }

# SQLCipher / sqlite3 JNI bindings
-keep class net.zetetic.** { *; }
-keep class org.sqlite.** { *; }

# mobile_scanner & ML Kit barcode scanning
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# flutter_secure_storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }
