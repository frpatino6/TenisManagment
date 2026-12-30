import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';

class ThemeSettingsScreen extends ConsumerWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeProvider);

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Tema de la Aplicación'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const FrostedSurface(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.palette),
                Gap(12),
                Expanded(
                  child: Text(
                    'Personaliza la apariencia de la aplicación según tus preferencias.',
                  ),
                ),
              ],
            ),
          ),
          const Gap(24),
          ...AppThemeMode.values.map(
            (mode) => _buildOption(ref, mode, currentTheme == mode),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(WidgetRef ref, AppThemeMode mode, bool isSelected) {
    return FrostedSurface(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () {
        ref.read(themeProvider.notifier).setTheme(mode);
      },
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          return Container(
            padding: const EdgeInsets.all(16),
            foregroundDecoration: isSelected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colorScheme.primary, width: 2),
                  )
                : null,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    mode.icon,
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.primary,
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurface,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        _getDescription(mode),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (isSelected) ...[
                  const Gap(8),
                  Icon(Icons.check_circle, color: colorScheme.primary),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _getDescription(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return 'Siempre usa tema claro';
      case AppThemeMode.dark:
        return 'Siempre usa tema oscuro';
      case AppThemeMode.system:
        return 'Sigue la configuración del dispositivo';
    }
  }
}
