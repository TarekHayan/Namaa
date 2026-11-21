import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';

/// One choice of an [AppSwatchPicker]: its [color] and the translated [label]
/// a screen reader says (a color has no text of its own). [key] goes on the
/// tap area so tests can find it.
class AppSwatch {
  const AppSwatch({required this.color, required this.label, this.key});

  final Color color;
  final String label;
  final Key? key;
}

/// A wrapping row of round color choices, one selected: the chosen disc gets a
/// ring in the primary text color with a gap in the surface color. Each disc
/// has a [AppSizes.touchTarget] tap area. A null [selectedIndex] marks none
/// (a color the palette does not hold).
class AppSwatchPicker extends StatelessWidget {
  const AppSwatchPicker({
    super.key,
    required this.swatches,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<AppSwatch> swatches;
  final int? selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: AppSpacing.s1 + 2,
      runSpacing: AppSpacing.s1 + 2,
      children: [
        for (var i = 0; i < swatches.length; i++)
          Semantics(
            button: true,
            selected: i == selectedIndex,
            label: swatches[i].label,
            excludeSemantics: true,
            onTap: () => onChanged(i),
            child: GestureDetector(
              key: swatches[i].key,
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: SizedBox.square(
                dimension: AppSizes.touchTarget,
                child: Center(
                  child: Container(
                    width: AppSizes.swatchDisc,
                    height: AppSizes.swatchDisc,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: swatches[i].color,
                      boxShadow: i == selectedIndex
                          ? [
                              BoxShadow(
                                color: colors.surface,
                                spreadRadius: AppSizes.swatchRing + 1,
                              ),
                              BoxShadow(
                                color: colors.textPrimary,
                                spreadRadius: AppSizes.swatchRing * 2 + 1,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
