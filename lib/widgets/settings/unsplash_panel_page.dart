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

import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flauncher/unsplash_service.dart';
import 'package:flauncher/widgets/ensure_visible.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// "Bing" wallpaper page (route name kept from the former Unsplash page).
class UnsplashPanelPage extends StatefulWidget {
  static const String routeName = "unsplash_panel";

  @override
  State<UnsplashPanelPage> createState() => _UnsplashPanelPageState();
}

class _UnsplashPanelPageState extends State<UnsplashPanelPage> {
  late final Future<List<Photo>> _recent = context.read<WallpaperService>().recentPhotos();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Não foi possível baixar a imagem do Bing.")),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text("Bing", style: Theme.of(context).textTheme.titleLarge),
          Divider(),
          Selector<SettingsService, bool>(
            selector: (_, settings) => settings.bingDailyEnabled,
            builder: (context, dailyEnabled, _) => SwitchListTile(
              autofocus: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8),
              value: dailyEnabled,
              title: Text("Imagem do dia"),
              subtitle: Text("Troca o papel de parede automaticamente todos os dias."),
              dense: true,
              secondary: _busy ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator()) : null,
              onChanged: (value) => _run(() => value
                  ? context.read<WallpaperService>().enableDaily()
                  : context.read<WallpaperService>().disableDaily()),
            ),
          ),
          Divider(),
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text("Ou escolha uma dos últimos dias:", style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: FutureBuilder<List<Photo>>(
              future: _recent,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Sem conexão com o Bing."));
                }
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }
                final photos = snapshot.data!;
                return GridView.count(
                  crossAxisCount: 2,
                  childAspectRatio: 16 / 11,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: photos.map((photo) => EnsureVisible(alignment: 0.5, child: _photoCard(photo))).toList(),
                );
              },
            ),
          ),
        ],
      );

  Widget _photoCard(Photo photo) => Focus(
        canRequestFocus: false,
        child: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  shape: Focus.of(context).hasFocus
                      ? RoundedRectangleBorder(
                          side: BorderSide(color: Colors.white, width: 2), borderRadius: BorderRadius.circular(4))
                      : null,
                  child: InkWell(
                    focusColor: Colors.transparent,
                    onTap: () => _run(() => context.read<WallpaperService>().setPhoto(photo)),
                    child: Ink.image(image: NetworkImage(photo.small.toString()), fit: BoxFit.cover),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(photo.username, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      );
}
