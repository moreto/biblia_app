import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Depois do login: o que a biometria faz e os botões "Usar biometria" e "Agora não" (completa com `true` ou
/// `false`). Aberto pelo `DialogSheet` na tela de login.
class BiometriaOferta extends StatelessWidget {
  const BiometriaOferta({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(20)),
            child: Icon(Icons.fingerprint_rounded, size: 36, color: colors.onPrimaryContainer),
          ),
        ),
        const SizedBox(height: 16),
        Text(strings.translate('biometriaOfertaTexto'), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          strings.translate('biometriaOfertaDetalhe'),
          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.fingerprint_rounded),
          label: Text(strings.translate('biometriaOfertaUsar')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text(strings.translate('agoraNao')),
        ),
      ],
    );
  }
}
