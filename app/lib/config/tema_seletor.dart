import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'leitura_preferencia.dart';

/// Ícone e chave de tradução de cada tema do app, usados em todas as escolhas de tema.
extension TemaAppOpcao on TemaApp {
  IconData get icone => switch (this) {
    TemaApp.sistema => Icons.brightness_auto_outlined,
    TemaApp.claro => Icons.light_mode_outlined,
    TemaApp.creme => Icons.local_cafe_outlined,
    TemaApp.escuro => Icons.dark_mode_outlined,
  };

  /// Chave de tradução do nome do tema.
  String get chave => name;
}

/// Escolha do tema do app: sistema, claro, creme ou escuro ([TemaApp.values], nessa ordem). Ícone acima do nome,
/// para as quatro opções caberem na largura do celular.
class TemaSeletor extends StatelessWidget {
  const TemaSeletor({super.key, required this.selecionado, required this.onEscolher});

  final TemaApp selecionado;
  final ValueChanged<TemaApp> onEscolher;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SegmentedButton<TemaApp>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
      segments: [
        for (final tema in TemaApp.values)
          ButtonSegment(
            value: tema,
            label: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tema.icone, size: 20),
                const SizedBox(height: 4),
                Text(strings.translate(tema.chave), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
      ],
      selected: {selecionado},
      onSelectionChanged: (selecao) => onEscolher(selecao.first),
    );
  }
}
