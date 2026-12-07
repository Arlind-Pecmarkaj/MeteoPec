import 'package:flutter/material.dart';

import 'pages/cities_page.dart';
import 'pages/home_page.dart';
import 'pages/settings_page.dart';
import 'theme/app_style.dart';
import 'widgets/edge_blur.dart';
import 'widgets/glass_nav_bar.dart';
import 'widgets/glass_panel.dart';
import 'widgets/glass_search_bar.dart';
import 'widgets/sky_background.dart';

/// Schermata principale: sfondo, barra di ricerca in alto,
/// pagina corrente e barra di navigazione in basso.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _items = [
    NavItem(Icons.home_rounded, 'Home'),
    NavItem(Icons.location_city_rounded, 'Città'),
    NavItem(Icons.tune_rounded, 'Impostazioni'),
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.of(context).padding;
    final style = AppStyle.of(context);
    final d = style.dims;

    // spazio che le pagine lasciano sopra e sotto per le due barre
    final topBar = safe.top + d.searchTop + d.searchHeight;
    final bottomBar = safe.bottom + d.navBottom + d.navHeight;
    final pagePadding = EdgeInsets.fromLTRB(
      d.screenPadding,
      topBar + 24,
      d.screenPadding,
      bottomBar + 28,
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          const Positioned.fill(child: SkyBackground()),
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: [
                PageGlass(child: HomePage(padding: pagePadding)),
                PageGlass(child: CitiesPage(padding: pagePadding)),
                PageGlass(child: SettingsPage(padding: pagePadding)),
              ],
            ),
          ),
          // sfocatura progressiva sotto le due barre
          if (!style.simple) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: EdgeBlur(
                size: topBar + d.edgeBlurLength,
                maxSigma: d.edgeBlur,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: EdgeBlur(
                size: bottomBar + d.edgeBlurLength,
                maxSigma: d.edgeBlur,
                fromStart: false,
              ),
            ),
          ],
          // le due barre stanno nello stesso strato di vetro, così il
          // package copia lo sfondo una volta sola
          Positioned.fill(
            child: GlassLayer(
              child: Stack(
                children: [
                  Positioned(
                    top: safe.top + d.searchTop,
                    left: d.screenPadding,
                    right: d.screenPadding,
                    child: const GlassSearchBar(),
                  ),
                  Positioned(
                    bottom: safe.bottom + d.navBottom,
                    left: d.screenPadding,
                    right: d.screenPadding,
                    child: GlassNavBar(
                      items: _items,
                      selected: _index,
                      onSelected: (i) => setState(() => _index = i),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
