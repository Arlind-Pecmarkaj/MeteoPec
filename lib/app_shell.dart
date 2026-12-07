import 'package:flutter/services.dart';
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
import 'widgets/sky/sky_scope.dart';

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

  /// testo della ricerca: se non è vuoto la tendina dei risultati è aperta
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _goHome() => setState(() => _index = 0);

  void _closeSearch() {
    _search.clear();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.of(context).padding;
    final style = AppStyle.of(context);
    final d = style.dims;
    final searching = _search.text.trim().length >= 2;

    // spazio che le pagine lasciano sopra e sotto per le due barre
    final topBar = safe.top + d.searchTop + d.searchHeight;
    final bottomBar = safe.bottom + d.navBottom + d.navHeight;
    final pagePadding = EdgeInsets.fromLTRB(
      d.screenPadding,
      topBar + 24,
      d.screenPadding,
      bottomBar + 28,
    );

    // icone bianche nella barra di stato: il cielo dietro è sempre abbastanza
    // scuro. Va messo qui (AnnotatedRegion) e non solo con SystemChrome in
    // main: Flutter lo riapplica a ogni frame, Android non lo sovrascrive.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        // la scena del cielo serve sia allo sfondo sia alle barre
        body: SkyScope(
          child: Stack(
            children: [
              const Positioned.fill(child: SkyBackground()),
              Positioned.fill(
                child: IndexedStack(
                  index: _index,
                  children: [
                    PageGlass(child: HomePage(padding: pagePadding)),
                    PageGlass(
                      child: CitiesPage(padding: pagePadding, onOpen: _goHome),
                    ),
                    PageGlass(child: SettingsPage(padding: pagePadding)),
                  ],
                ),
              ),
              // con la ricerca aperta la pagina sotto si scurisce: toccandola
              // la ricerca si chiude. Il velo resta sempre nell'albero e cambia
              // solo opacità: se comparisse e sparisse, i figli dello Stack
              // dopo di lui cambierebbero posizione e Flutter ricreerebbe la
              // barra di ricerca, chiudendo la tastiera a metà parola.
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !searching,
                  child: GestureDetector(
                    onTap: _closeSearch,
                    child: AnimatedOpacity(
                      opacity: searching ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const ColoredBox(color: Color(0x40000000)),
                    ),
                  ),
                ),
              ),
              // sfocatura progressiva sotto le due barre. Le due sfocature sono
              // nello stesso BackdropGroup: lo schermo si copia una volta sola
              // per tutte e due. Il Positioned c'è sempre (anche in modalità
              // lenta, vuoto) così i figli dello Stack non cambiano posizione.
              Positioned.fill(
                child: style.simple
                    ? const SizedBox.shrink()
                    : BackdropGroup(
                        child: Stack(
                          children: [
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
                        ),
                      ),
              ),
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
                        child: GlassSearchBar(
                          controller: _search,
                          onSelected: _goHome,
                        ),
                      ),
                      Positioned(
                        bottom: safe.bottom + d.navBottom,
                        left: d.screenPadding,
                        right: d.screenPadding,
                        child: GlassNavBar(
                          items: _items,
                          selected: _index,
                          onSelected: (i) {
                            _closeSearch();
                            setState(() => _index = i);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
