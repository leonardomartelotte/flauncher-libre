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

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:http/http.dart' as http;

/// Wallpapers from the Bing "image of the day" archive. No account or API key needed.
class BingService {
  static const _host = "https://www.bing.com";

  Future<List<Photo>> _archive(int idx, int n) async {
    final uri = Uri.parse("$_host/HPImageArchive.aspx?format=js&idx=$idx&n=$n&mkt=pt-PT");
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception("Bing returned ${response.statusCode}");
    }
    final images = (jsonDecode(utf8.decode(response.bodyBytes))["images"] as List).cast<Map<String, dynamic>>();
    return images.map(_buildPhoto).toList();
  }

  /// Today's image.
  Future<Photo> todayPhoto() async => (await _archive(0, 1)).first;

  /// The last ~16 days of images (the most Bing keeps in this archive).
  Future<List<Photo>> recentPhotos() async {
    final results = await Future.wait([_archive(0, 8), _archive(8, 8)]);
    final seen = <String>{};
    return results.expand((list) => list).where((photo) => seen.add(photo.id)).toList();
  }

  Future<Uint8List> downloadPhoto(Photo photo) async {
    final width = window.physicalSize.width;
    final uri = width > 1920 ? photo.uhd : photo.raw;
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception("Bing returned ${response.statusCode}");
    }
    return response.bodyBytes;
  }

  Photo _buildPhoto(Map<String, dynamic> image) {
    final urlBase = image["urlbase"] as String;
    final title = (image["title"] as String?) ?? "";
    final copyright = (image["copyright"] as String?) ?? "";
    return Photo(
      urlBase,
      title.isNotEmpty ? "$title · $copyright" : copyright,
      Uri.parse("$_host${urlBase}_640x360.jpg"),
      Uri.parse("$_host${urlBase}_1920x1080.jpg"),
      Uri.parse("$_host${urlBase}_UHD.jpg"),
    );
  }
}

class Photo {
  final String id;
  final String username;
  final Uri small;
  final Uri raw;
  final Uri uhd;

  Photo(this.id, this.username, this.small, this.raw, this.uhd);
}
