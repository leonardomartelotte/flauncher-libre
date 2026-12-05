/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flauncher/flauncher_channel.dart';
import 'package:flauncher/gradients.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/unsplash_service.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class WallpaperService extends ChangeNotifier {
  final ImagePicker _imagePicker;
  final FLauncherChannel _fLauncherChannel;
  final BingService _bingService;
  SettingsService? _settingsService;

  final Completer<File> _wallpaperFile = Completer();
  Uint8List? _wallpaper;
  Timer? _dailyTimer;
  bool _refreshing = false;

  Uint8List? get wallpaperBytes => _wallpaper;

  FLauncherGradient get gradient => FLauncherGradients.all.firstWhere(
        (gradient) => gradient.uuid == _settingsService?.gradientUuid,
        orElse: () => FLauncherGradients.greatWhale,
      );

  set settingsService(SettingsService settingsService) {
    final firstTime = _settingsService == null;
    _settingsService = settingsService;
    if (firstTime) {
      refreshDaily();
    }
  }

  WallpaperService(this._imagePicker, this._fLauncherChannel, this._bingService) {
    _init();
    // Check regularly: the TV usually stays on the home screen for days.
    _dailyTimer = Timer.periodic(Duration(minutes: 30), (_) => refreshDaily());
  }

  @override
  void dispose() {
    _dailyTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File("${directory.path}/wallpaper");
    _wallpaperFile.complete(file);
    if (await file.exists()) {
      _wallpaper = await file.readAsBytes();
      notifyListeners();
    }
  }

  Future<void> _setBytes(Uint8List bytes) async {
    await (await _wallpaperFile.future).writeAsBytes(bytes);
    _wallpaper = bytes;
    notifyListeners();
  }

  Future<void> pickWallpaper() async {
    if (!await _fLauncherChannel.checkForGetContentAvailability()) {
      throw NoFileExplorerException();
    }
    final pickedFile = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      await _settingsService!.setBingDailyEnabled(false);
      await _setBytes(await pickedFile.readAsBytes());
      await _settingsService!.setUnsplashAuthor(null);
    }
  }

  /// Daily mode: today's Bing image, replaced automatically every day.
  Future<void> enableDaily() async {
    await _settingsService!.setBingDailyEnabled(true);
    await refreshDaily(force: true);
  }

  Future<void> disableDaily() => _settingsService!.setBingDailyEnabled(false);

  Future<void> refreshDaily({bool force = false}) async {
    final settings = _settingsService;
    if (settings == null || !settings.bingDailyEnabled || _refreshing) {
      return;
    }
    _refreshing = true;
    try {
      final photo = await _bingService.todayPhoto();
      if (!force && photo.id == settings.bingDailyPhotoId && _wallpaper != null) {
        return;
      }
      await _setBytes(await _bingService.downloadPhoto(photo));
      await settings.setBingDailyPhotoId(photo.id);
      await settings.setUnsplashAuthor(jsonEncode({"username": photo.username}));
    } catch (e) {
      // Offline or Bing unavailable: keep the current wallpaper and try again later.
      debugPrint("Could not refresh daily wallpaper: $e");
    } finally {
      _refreshing = false;
    }
  }

  Future<List<Photo>> recentPhotos() => _bingService.recentPhotos();

  Future<void> setPhoto(Photo photo) async {
    final bytes = await _bingService.downloadPhoto(photo);
    await _settingsService!.setBingDailyEnabled(false);
    await _setBytes(bytes);
    await _settingsService!.setUnsplashAuthor(jsonEncode({"username": photo.username}));
  }

  Future<void> setGradient(FLauncherGradient fLauncherGradient) async {
    final file = await _wallpaperFile.future;
    if (await file.exists()) {
      await file.delete();
    }
    _wallpaper = null;
    await _settingsService!.setBingDailyEnabled(false);
    await _settingsService!.setUnsplashAuthor(null);
    await _settingsService!.setGradientUuid(fLauncherGradient.uuid);
    notifyListeners();
  }
}

class NoFileExplorerException implements Exception {}
