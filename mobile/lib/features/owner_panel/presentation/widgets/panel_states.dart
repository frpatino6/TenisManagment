import 'package:flutter/material.dart';
import '../../../../core/widgets/frosted_panel.dart';

class PanelLoading extends StatelessWidget {
  const PanelLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final color = FrostedInk.of(context).well;
    return ListView.separated(
      key: const Key('panel_loading'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class PanelError extends StatelessWidget {
  const PanelError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = FrostedInk.of(context);
    return Center(
      child: FrostedPanel(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: ink.danger),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(color: ink.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Builder(
              builder: (context) => FilledButton(
                style: FrostedPanel.buttonStyle(context, emphasized: true),
                onPressed: onRetry,
                child: const Text('Reintentar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PanelEmpty extends StatelessWidget {
  const PanelEmpty({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = FrostedInk.of(context);
    return Center(
      child: FrostedPanel(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: ink.ink),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(color: ink.ink),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class PanelLoadMore extends StatelessWidget {
  const PanelLoadMore({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FrostedPanel(
      child: Builder(
        builder: (context) => TextButton(
          style: TextButton.styleFrom(
            foregroundColor: FrostedInk.of(context).accent,
            minimumSize: const Size(48, 48),
          ),
          onPressed: onPressed,
          child: const Text('Cargar más'),
        ),
      ),
    );
  }
}

String formatPanelDate(DateTime? date) {
  if (date == null) return '-';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

String formatPanelDateTime(DateTime? date) {
  if (date == null) return '-';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${formatPanelDate(date)} ${two(date.hour)}:${two(date.minute)}';
}

String panelErrorMessage(Object error) =>
    'No pudimos cargar los datos. Intenta de nuevo.';

void showPanelError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(panelErrorMessage(error)),
      backgroundColor: Theme.of(context).colorScheme.error,
    ),
  );
}
