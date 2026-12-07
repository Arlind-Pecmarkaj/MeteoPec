import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import 'glass_panel.dart';

class GlassSearchBar extends StatelessWidget {
  const GlassSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      radius: style.dims.searchRadius,
      blur: style.dims.barBlur,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: style.dims.searchHeight,
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: style.palette.text),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                style: text.bodyLarge,
                cursorColor: style.palette.accent,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Cerca una città',
                  hintStyle: text.bodyLarge?.copyWith(
                    color: style.palette.textSoft,
                  ),
                ),
              ),
            ),
            Icon(
              Icons.my_location_rounded,
              color: style.palette.textSoft,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
