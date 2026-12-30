import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'theme.dart';

/// Component looks that the colour scheme alone cannot express. Sits right
/// under the app, above the router, so pages and dialogs share it.
///
/// Filled buttons take the deep green and red of [AppColors], neutral ones a
/// surface with a border; the border is drawn inside the button, so a filled
/// and a neutral button next to each other are equally tall.
class AppComponentThemes extends StatelessWidget {
  const AppComponentThemes({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ComponentTheme<PrimaryButtonTheme>(
      data: const PrimaryButtonTheme(
        decoration: _primaryDecoration,
        textStyle: _primaryText,
        iconTheme: _primaryIcon,
      ),
      child: ComponentTheme<DestructiveButtonTheme>(
        data: const DestructiveButtonTheme(
          decoration: _destructiveDecoration,
          textStyle: _destructiveText,
          iconTheme: _destructiveIcon,
        ),
        child: ComponentTheme<SecondaryButtonTheme>(
          data: const SecondaryButtonTheme(decoration: _secondaryDecoration),
          child: ComponentTheme<OutlineButtonTheme>(
            data: const OutlineButtonTheme(decoration: _outlineDecoration),
            child: ComponentTheme<SliderTheme>(
              // The track stays grey: the only green is the thumb.
              data: SliderTheme(
                trackHeight: 4,
                trackColor: scheme.input,
                valueColor: scheme.mutedForeground,
                thumbColor: scheme.primary,
                thumbBorderColor: scheme.primary,
              ),
              child: ComponentTheme<TooltipTheme>(
                // The kit writes tooltips in `primaryForeground`, which
                // reads on the inverted surface in both themes.
                data: TooltipTheme(backgroundColor: scheme.foreground),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Decoration _filled(
  BuildContext context,
  Set<WidgetState> states, {
  required Color color,
  required Color hover,
}) {
  final theme = Theme.of(context);
  if (states.contains(WidgetState.disabled)) return _disabled(theme);
  final fill = states.contains(WidgetState.hovered) ? hover : color;
  return BoxDecoration(
    color: fill,
    border: Border.all(color: fill),
    borderRadius: theme.borderRadiusMd,
  );
}

Decoration _disabled(ThemeData theme) => BoxDecoration(
  color: theme.colorScheme.card,
  border: Border.all(color: theme.colorScheme.border),
  borderRadius: theme.borderRadiusMd,
);

Decoration _primaryDecoration(
  BuildContext context,
  Set<WidgetState> states,
  Decoration value,
) {
  final colors = AppColors.of(context);
  return _filled(
    context,
    states,
    color: colors.primarySolid,
    hover: colors.primarySolidHover,
  );
}

Decoration _destructiveDecoration(
  BuildContext context,
  Set<WidgetState> states,
  Decoration value,
) {
  final colors = AppColors.of(context);
  return _filled(
    context,
    states,
    color: colors.destructiveSolid,
    hover: colors.destructiveSolidHover,
  );
}

Decoration _secondaryDecoration(
  BuildContext context,
  Set<WidgetState> states,
  Decoration value,
) {
  final theme = Theme.of(context);
  if (states.contains(WidgetState.disabled)) return _disabled(theme);
  final active =
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);
  return BoxDecoration(
    color: active ? theme.colorScheme.accent : theme.colorScheme.secondary,
    border: Border.all(color: theme.colorScheme.input),
    borderRadius: theme.borderRadiusMd,
  );
}

Decoration _outlineDecoration(
  BuildContext context,
  Set<WidgetState> states,
  Decoration value,
) {
  final theme = Theme.of(context);
  if (states.contains(WidgetState.disabled)) return _disabled(theme);
  final active =
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);
  return BoxDecoration(
    color: active
        ? theme.colorScheme.accent
        : theme.colorScheme.accent.withValues(alpha: 0),
    border: Border.all(color: theme.colorScheme.input),
    borderRadius: theme.borderRadiusMd,
  );
}

Color _on(BuildContext context, Set<WidgetState> states, Color color) =>
    states.contains(WidgetState.disabled)
    ? Theme.of(context).colorScheme.mutedForeground
    : color;

TextStyle _primaryText(
  BuildContext context,
  Set<WidgetState> states,
  TextStyle value,
) => value.copyWith(
  color: _on(context, states, AppColors.of(context).primarySolidForeground),
);

IconThemeData _primaryIcon(
  BuildContext context,
  Set<WidgetState> states,
  IconThemeData value,
) => value.copyWith(
  color: _on(context, states, AppColors.of(context).primarySolidForeground),
);

TextStyle _destructiveText(
  BuildContext context,
  Set<WidgetState> states,
  TextStyle value,
) => value.copyWith(
  color: _on(context, states, AppColors.of(context).destructiveSolidForeground),
);

IconThemeData _destructiveIcon(
  BuildContext context,
  Set<WidgetState> states,
  IconThemeData value,
) => value.copyWith(
  color: _on(context, states, AppColors.of(context).destructiveSolidForeground),
);
