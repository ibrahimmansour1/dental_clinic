# Home-screen widget (Android): today's appointments

Shows "today's appointments (N)" + up to 4 lines (time · patient · procedure) and opens the app on tap.
Data comes from `lib/services/home_widget_service.dart` (already wired in `main.dart`, refreshes on every data/language change).

After `flutter create .` copy:
1. `kotlin/TodayWidgetProvider.kt` -> `android/app/src/main/kotlin/<your/package/path>/` (fix the `package` line)
2. `res/layout/today_widget.xml` -> `android/app/src/main/res/layout/`
3. `res/xml/today_widget_info.xml` -> `android/app/src/main/res/xml/`
4. `res/drawable/widget_bg.xml` -> `android/app/src/main/res/drawable/`
5. In `AndroidManifest.xml`, inside `<application>`:
```xml
<receiver android:name=".TodayWidgetProvider" android:exported="true">
  <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>
  <meta-data android:name="android.appwidget.provider" android:resource="@xml/today_widget_info"/>
</receiver>
```
Then `flutter pub get`, build, long-press the home screen -> Widgets -> the app.
Limits: the widget refreshes when the app runs (and every 30 min by the system); it is not updated while the app is closed.
iOS widget would need a separate WidgetKit target (not included).
