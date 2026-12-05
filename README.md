# FLauncher Libre

A clean, privacy-focused launcher for Android TV and Google TV, built with [Flutter](https://flutter.dev).

No ads, no recommendations, no telemetry: just your apps on top of a wallpaper that changes every day.

## Features

- **No telemetry.** The app makes no network requests except to download wallpapers. No analytics, no crash reporting, no remote config.
- **Daily wallpaper from Bing.** Bing's image of the day, with no account or API key. Turn on *Settings → Wallpaper → Bing → Imagem do dia* and the wallpaper changes automatically every day. You can also pick one of the last ~16 daily images, use a gradient, or use your own image.
- **Minimal home screen.** No category titles, 9 apps per row by default, and the apps sit at the bottom of the screen with the wallpaper above.
- Customizable categories, shown as a grid (5 to 10 columns) or a row
- Reorder apps within categories
- Hide apps you don't use
- Support for non-TV (sideloaded) apps
- Open Android settings, app info, uninstall apps
- Clock and navigation sound feedback

## Install

1. Download the latest APK from [Releases](../../releases).
2. If the Play Store version of FLauncher (`me.efesser.flauncher`) is installed, uninstall it first: the signing key is different, so the APK can't be installed over it.
3. Install with [adb](https://developer.android.com/tools/adb):

```bash
adb connect <TV_IP>:5555
adb install flauncher-libre-<version>.apk
```

Updates from this repository install over the previous version and keep your settings:

```bash
adb install -r flauncher-libre-<version>.apk
```

## Set as the default launcher (Google TV)

Google TV ignores the default launcher setting and always opens its own home screen. To replace it, disable the Google TV launcher **and** its setup app: otherwise the setup app catches the Home button and tries to re-enable the original launcher, and the Home button stops working.

> **Warning:** do this at your own risk. Tested on a Sony BRAVIA (Google TV, Android 12) and on Chromecast with Google TV.

```bash
adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx
adb shell pm disable-user --user 0 com.google.android.tungsten.setupwraith
adb shell cmd package set-home-activity me.efesser.flauncher/.MainActivity
```

To restore the original Google TV home screen:

```bash
adb shell pm enable com.google.android.tungsten.setupwraith
adb shell pm enable com.google.android.apps.tv.launcherx
```

A system update may re-enable the Google TV launcher. If its home screen comes back, run the commands above again.

**Known issues**
- With the Google TV launcher disabled, switch HDMI inputs with the remote's **Input** button: the shortcut that was on the Google TV home screen is gone.
- On some devices, extra remote buttons (such as the YouTube button) may stop working. An app like Button Mapper can remap them.

## Wallpaper

- **Bing (image of the day):** *Settings → Wallpaper → Bing*. With *Imagem do dia* on, the launcher checks every 30 minutes for a new image. Picking a gradient or a custom image turns the daily refresh off.
- **Custom image:** needs a file manager on the TV to pick the file, for example [Material Files](https://github.com/zhanghai/MaterialFiles). Copy images to the TV with `adb push image.jpg /sdcard/Pictures/`.

Android's `WallpaperManager` isn't available on some Android TV devices, so the launcher draws its own wallpaper.

## Build

Requires Flutter 3.7.5, JDK 17 and the Android SDK (platform 33).

```bash
flutter pub get
export SIGNING_KEYSTORE_FILE=/path/to/your.jks
export SIGNING_KEYSTORE_PASSWORD=...
export SIGNING_KEY_PASSWORD=...
export SIGNING_KEY_ALIAS=...
flutter build apk --release --target-platform android-arm,android-arm64
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## License

GPL-3.0. See [LICENSE](LICENSE).

Based on the original FLauncher project. As the GPL requires, the copyright notices in the source files are kept, and this README describes the changes made in this fork.
