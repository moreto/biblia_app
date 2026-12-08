import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import 'app_config.dart';
import 'leitura_preferencia.dart';
import 'tema_seletor.dart';

/// Botão para as `actions` das AppBars que abre um menu com os temas do app (sistema, claro, creme e escuro).
///
/// O ícone mostra o tema atual, que fica marcado no menu; a escolha é gravada em [AppConfig] e vale na hora.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // Sem o provider acima (telas montadas isoladas, como nos testes), mostra o do sistema.
    final atual = context.watch<AppConfig?>()?.tema ?? TemaApp.sistema;

    return PopupMenuButton<TemaApp>(
      tooltip: strings.translate('tema'),
      icon: Icon(atual.icone),
      initialValue: atual,
      onSelected: (tema) => context.read<AppConfig>().setTema(tema),
      itemBuilder: (context) => [
        for (final tema in TemaApp.values)
          CheckedPopupMenuItem(
            value: tema,
            checked: tema == atual,
            child: Row(
              children: [Icon(tema.icone, size: 20), const SizedBox(width: 12), Text(strings.translate(tema.chave))],
            ),
          ),
      ],
    );
  }
}
