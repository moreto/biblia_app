import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import 'app_config.dart';
import 'campo_lista.dart';
import 'leitura_preferencia.dart';
import 'tema_seletor.dart';

/// Botão das AppBars da home e da dashboard (só delas; nas outras telas, o tema se troca em Configurações) que abre a listagem dos temas do app (sistema, claro, creme e escuro)
/// num `DialogBottomSheet` ([escolherOpcao]).
///
/// O ícone mostra o tema atual, que fica marcado na listagem; a escolha é gravada em [AppConfig] e vale na hora.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // Sem o provider acima (telas montadas isoladas, como nos testes), mostra o do sistema.
    final atual = context.watch<AppConfig?>()?.tema ?? TemaApp.sistema;

    return IconButton(
      tooltip: strings.translate('tema'),
      icon: Icon(atual.icone),
      onPressed: () async {
        final escolha = await escolherOpcao<TemaApp>(
          context,
          titulo: strings.translate('tema'),
          opcoes: [
            for (final tema in TemaApp.values) OpcaoLista(tema, strings.translate(tema.chave), icone: Icon(tema.icone)),
          ],
          selecionado: atual,
        );
        if (escolha != null && context.mounted) context.read<AppConfig>().setTema(escolha.valor);
      },
    );
  }
}
