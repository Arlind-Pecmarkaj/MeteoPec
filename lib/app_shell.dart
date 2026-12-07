import 'package:flutter/material.dart';

import 'pages/cities_page.dart';
import 'pages/home_page.dart';
import 'pages/settings_page.dart';
import 'theme/app_style.dart';
import 'widgets/edge_blur.dart';
import 'widgets/glass_nav_bar.dart';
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
    final d = AppStyle.of(context).dims;

    // spazio che le pagine lasciano sopra e sotto per le due barre
    final pagePadding = EdgeInsets.fromLTRB(
      d.screenPadding,
      safe.top + d.searchTop + d.searchHeight + 24,
      d.screenPadding,
      safe.bottom + d.navBottom + d.navHeight + 28,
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
                HomePage(padding: pagePadding),
                CitiesPage(padding: pagePadding),
                SettingsPage(padding: pagePadding),
              ],
            ),
          ),
          // sfocatura progressiva sotto le due barre
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: EdgeBlur(
              height: safe.top + d.searchTop + d.searchHeight + 28,
              fromTop: true,
              sigma: d.edgeBlur,
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: EdgeBlur(
              height: safe.bottom + d.navBottom + d.navHeight + 28,
              fromTop: false,
              sigma: d.edgeBlur,
            ),
          ),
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
    );
  }
}
