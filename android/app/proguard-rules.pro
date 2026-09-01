# Agora RTC Engine - keep all classes (required, R8 was stripping needed
# classes used only via reflection/native calls)
-keep class io.agora.** { *; }
-dontwarn io.agora.**