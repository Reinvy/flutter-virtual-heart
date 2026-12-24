# MediaPipe
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**

# LiteRT-LM
-keep class com.google.ai.edge.litertlm.** { *; }
-dontwarn com.google.ai.edge.litertlm.**

# Protocol Buffers
-keep class com.google.protobuf.** { *; }
-dontwarn com.google.protobuf.**

# RAG functionality
-keep class com.google.ai.edge.localagents.** { *; }
-dontwarn com.google.ai.edge.localagents.**

# flutter_local_notifications (GSON & BroadcastReceivers)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# ObjectBox native bindings
-keep class io.objectbox.** { *; }
-dontwarn io.objectbox.**

# flutter_secure_storage / Tink cryptography
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
