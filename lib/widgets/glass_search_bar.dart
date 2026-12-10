import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/city.dart';
import '../services/weather_api.dart';
import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import 'glass_panel.dart';

/// Barra di ricerca in vetro con la tendina dei risultati sotto.
/// Va messa sotto un [LiquidGlassLayer].
///
/// Mentre si scrive aspetta 350 ms di pausa prima di chiamare il geocoding,
/// per non fare una richiesta a ogni lettera. Toccando un risultato la città
/// entra nei preferiti, diventa quella selezionata e si chiama [onSelected].
///
/// Il testo sta in [controller], che è dello shell: così lo shell sa quando
/// la ricerca è aperta e può scurire la pagina sotto.
class GlassSearchBar extends StatefulWidget {
  const GlassSearchBar({
    super.key,
    required this.controller,
    required this.onSelected,
  });

  final TextEditingController controller;
  final VoidCallback onSelected;

  @override
  State<GlassSearchBar> createState() => _GlassSearchBarState();
}

class _GlassSearchBarState extends State<GlassSearchBar> {
  static const _debounce = Duration(milliseconds: 350);

  final _focus = FocusNode();
  Timer? _timer;

  /// numero dell'ultima ricerca partita: le risposte di quelle precedenti,
  /// se arrivano dopo, si buttano
  int _searchId = 0;

  String _query = '';
  List<City> _results = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final q = widget.controller.text.trim();
    if (q == _query) return;
    _timer?.cancel();
    setState(() {
      _query = q;
      _error = null;
      if (q.length < 2) {
        // con una lettera sola il geocoding non restituisce niente di utile
        _results = const [];
        _loading = false;
        _searchId++;
      } else {
        _loading = true;
      }
    });
    if (q.length >= 2) _timer = Timer(_debounce, () => _search(q));
  }

  Future<void> _search(String q) async {
    final id = ++_searchId;
    final api = context.read<WeatherController>().api;
    try {
      final results = await api.searchCities(q);
      if (!mounted || id != _searchId) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } on WeatherApiException catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _pick(City city) {
    context.read<WeatherController>().add(city);
    widget.controller.clear();
    _focus.unfocus();
    widget.onSelected();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final text = Theme.of(context).textTheme;
    final mq = MediaQuery.of(context);
    // la tendina arriva al massimo fino alla tastiera (o alla barra in basso)
    final maxHeight =
        (mq.size.height -
                mq.viewInsets.bottom -
                mq.padding.top -
                style.dims.searchTop -
                style.dims.searchHeight -
                (mq.viewInsets.bottom > 0
                    ? 24
                    : mq.padding.bottom +
                          style.dims.navBottom +
                          style.dims.navHeight +
                          40))
            .clamp(120.0, 520.0);

    // la tendina conta come "dentro" il campo di testo: toccarla non chiude
    // la tastiera prima che il tocco arrivi al risultato
    return TextFieldTapRegion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassSurface(
            radius: style.dims.searchRadius,
            bar: true,
            child: SizedBox(
              height: style.dims.searchHeight,
              child: Padding(
                padding: const EdgeInsets.only(left: 18, right: 6),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: style.palette.text),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        style: text.bodyLarge,
                        cursorColor: style.palette.accent,
                        textInputAction: TextInputAction.search,
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        // invio: si apre il primo risultato, se c'è
                        onSubmitted: (_) {
                          if (_results.isNotEmpty && !_loading) {
                            _pick(_results.first);
                          }
                        },
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Cerca una città',
                          hintStyle: text.bodyLarge?.copyWith(
                            color: style.palette.textSoft,
                          ),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      IconButton(
                        onPressed: () {
                          widget.controller.clear();
                          _focus.unfocus();
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          color: style.palette.textSoft,
                          size: 22,
                        ),
                        tooltip: 'Chiudi ricerca',
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_query.length >= 2) ...[
            const SizedBox(height: 10),
            GlassSurface(
              radius: style.dims.panelRadius,
              bar: true,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: _buildResults(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    final style = AppStyle.of(context);
    final text = Theme.of(context).textTheme;

    Widget note(String msg, {IconData? icon}) => Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: style.palette.textSoft),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(msg, style: text.bodyMedium)),
        ],
      ),
    );

    if (_loading) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: style.palette.accent,
            ),
          ),
        ),
      );
    }
    if (_error != null) return note(_error!, icon: Icons.cloud_off_rounded);
    if (_results.isEmpty) {
      return note(
        'Nessuna città trovata per "$_query"',
        icon: Icons.search_off_rounded,
      );
    }

    final controller = context.watch<WeatherController>();
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: _results.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: 18,
        endIndent: 18,
        color: style.palette.text.withValues(alpha: 0.2),
      ),
      itemBuilder: (_, i) {
        final city = _results[i];
        final saved = controller.contains(city);
        return InkWell(
          onTap: () => _pick(city),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(city.name, style: text.titleMedium),
                      if (city.subtitle.isNotEmpty)
                        Text(city.subtitle, style: text.bodyMedium),
                    ],
                  ),
                ),
                Icon(
                  saved
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  color: saved ? style.palette.accent : style.palette.text,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
