import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'pages/cities_page.dart';
import 'pages/home_page.dart';
import 'utils/spring.dart';
import 'pages/radar_page.dart';
import 'pages/settings_page.dart';
import 'theme/app_style.dart';
import 'utils/layout.dart';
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
    NavItem(Icons.radar_rounded, 'Radar'),
    NavItem(Icons.location_city_rounded, 'Città'),
    // "Impostazioni" non sta nella pillola: con quattro voci è larga ~79
    // punti e con i bordi a semicerchio all'altezza del testo ne restano ~63.
    // Anche il titolo della pagina è "Opzioni".
    NavItem(Icons.tune_rounded, 'Opzioni'),
  ];

  int _index = 0;

  /// posto del radar nella barra in basso
  static const _radar = 1;

  /// Per ogni pagina: quanto è "pieno" il bordo in alto e in basso, da 0 a 1.
  /// 0 in alto vuol dire pagina ferma in cima: sotto la barra di ricerca non
  /// c'è niente da nascondere e la sfocatura resterebbe solo a coprire il
  /// nome della città e la luna. In basso 0 vuol dire fine della lista.
  final _edges = List.generate(
    _items.length,
    (_) => ValueNotifier<(double, double)>((0, 1)),
  );

  /// px di scorrimento in cui la sfocatura passa da spenta a piena
  static const _edgeRamp = 40.0;

  /// testo della ricerca: se non è vuoto la tendina dei risultati è aperta
  final _search = TextEditingController();

  final _pages = PageController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    // il radar non scorre: senza sfocatura in basso, che coprirebbe i
    // crediti della mappa e il tasto della posizione
    _edges[_radar].value = (0, 0);
  }

  @override
  void dispose() {
    _search.dispose();
    _pages.dispose();
    for (final e in _edges) {
      e.dispose();
    }
    super.dispose();
  }

  /// Avvolge la pagina [i] per seguire il suo scorrimento verticale. Conta
  /// solo la lista della pagina (depth 0), non quelle orizzontali dentro.
  ///
  /// Il listener sta dentro la pagina del PageView: fuori, la lista
  /// orizzontale delle pagine sarebbe lei a depth 0. [_KeepAlive] tiene la
  /// pagina in memoria quando esce dallo schermo, così tornandoci si ritrova
  /// allo stesso punto.
  Widget _tracked(int i, Widget page) => _KeepAlive(
    child: NotificationListener<Notification>(
      onNotification: (n) {
        final ScrollMetrics m;
        if (n is ScrollNotification && n.depth == 0) {
          m = n.metrics;
        } else if (n is ScrollMetricsNotification && n.depth == 0) {
          m = n.metrics;
        } else {
          return false;
        }
        if (m.axis != Axis.vertical) return false;
        final top = (m.pixels / _edgeRamp).clamp(0.0, 1.0);
        final bottom = (m.extentAfter / _edgeRamp).clamp(0.0, 1.0);
        if (_edges[i].value != (top, bottom)) _edges[i].value = (top, bottom);
        return false;
      },
      child: page,
    ),
  );

  static final _pageSpring = SpringCurve(Springs.page);

  void _goTo(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    // tra pagine lontane si salta senza far scorrere quella in mezzo
    if ((i - (_pages.page ?? _index)).abs() > 1.5) {
      _pages.jumpToPage(i);
    } else {
      // a molla, senza rimbalzo: la durata è quella che serve alla molla
      // per fermarsi
      _pages.animateToPage(i, duration: _pageSpring.settle, curve: _pageSpring);
    }
  }

  void _goHome() => _goTo(0);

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

    // in orizzontale la barra in basso è più bassa, con l'icona accanto
    // al nome: l'altezza è quella che manca di più
    final wide = Layout.of(context).wide;
    final navHeight = wide ? d.navHeightWide : d.navHeight;

    // spazio che le pagine lasciano sopra e sotto per le due barre. La barra
    // in basso è alta navHeight più il bordo interno, sopra e sotto
    final topBar = safe.top + d.searchTop + d.searchHeight;
    final bottomBar =
        safe.bottom + d.navBottom + navHeight + 2 * GlassNavBar.inset;
    // in orizzontale la fotocamera può stare a sinistra o a destra
    final left = d.screenPadding + safe.left;
    final right = d.screenPadding + safe.right;
    final pagePadding = EdgeInsets.fromLTRB(
      left,
      topBar + 24,
      right,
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
              // le pagine scorrono anche col dito, a destra e a sinistra.
              // Nella pagina Città scorrere verso sinistra su una città la
              // toglie (vince il gesto più interno): fuori dalle righe si
              // cambia pagina.
              Positioned.fill(
                // Niente effetto "stretch" di Android oltre la prima e
                // l'ultima pagina: allunga le pagine con una trasformazione
                // e sotto quella il vetro si disegnava grigio. Vale solo per
                // lo scorrimento tra le pagine (depth 0): le liste dentro le
                // pagine tengono il loro.
                child: NotificationListener<OverscrollIndicatorNotification>(
                  onNotification: (n) {
                    if (n.depth == 0) n.disallowIndicator();
                    return false;
                  },
                  child: PageView(
                    controller: _pages,
                    // sul radar il dito sposta la mappa, non la pagina: da lì
                    // si esce con la barra in basso
                    physics: _index == _radar
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    onPageChanged: (i) {
                      _closeSearch();
                      setState(() => _index = i);
                    },
                    children: [
                      _tracked(
                        0,
                        PageGlass(child: HomePage(padding: pagePadding)),
                      ),
                      // senza PageGlass: il radar ha il suo strato di vetro
                      // sopra la mappa (vedi RadarPage)
                      _tracked(
                        _radar,
                        RadarPage(
                          padding: pagePadding,
                          active: _index == _radar,
                        ),
                      ),
                      _tracked(
                        2,
                        PageGlass(
                          child: CitiesPage(
                            padding: pagePadding,
                            onOpen: _goHome,
                          ),
                        ),
                      ),
                      _tracked(
                        3,
                        PageGlass(child: SettingsPage(padding: pagePadding)),
                      ),
                    ],
                  ),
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
                    : ValueListenableBuilder(
                        valueListenable: _edges[_index],
                        builder: (context, edges, _) => BackdropGroup(
                          child: Stack(
                            children: [
                              if (edges.$1 > 0)
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: EdgeBlur(
                                    // piena fino al bordo basso della barra
                                    // di ricerca, poi sfuma fino a zero in
                                    // un margine (lo stesso che la barra ha
                                    // dal bordo dello schermo)
                                    size: topBar + d.searchTop,
                                    solid: topBar,
                                    maxSigma: d.edgeBlur * edges.$1,
                                  ),
                                ),
                              if (edges.$2 > 0)
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: EdgeBlur(
                                    // piena fino al bordo alto della barra,
                                    // poi sfuma fino a zero nel margine
                                    size: bottomBar + d.navBottom,
                                    solid: bottomBar,
                                    maxSigma: d.navBlur * edges.$2,
                                    fromTop: false,
                                  ),
                                ),
                            ],
                          ),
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
                        left: left,
                        right: right,
                        child: GlassSearchBar(
                          controller: _search,
                          onSelected: _goHome,
                        ),
                      ),
                      Positioned(
                        bottom: safe.bottom + d.navBottom,
                        left: left,
                        right: right,
                        child: GlassNavBar(
                          height: navHeight,
                          compact: wide,
                          items: _items,
                          selected: _index,
                          onSelected: (i) {
                            _closeSearch();
                            _goTo(i);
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

/// Tiene in memoria una pagina del PageView anche quando non si vede.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
