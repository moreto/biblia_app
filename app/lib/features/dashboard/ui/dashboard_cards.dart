import 'package:app/config/icons_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../anotacoes/ui/minhas_anotacoes_view.dart';
import '../../historico_leitura/ui/historico_leitura_view.dart';
import '../widgets/eventos/ui/proximos_eventos_view.dart';
import '../widgets/marcacoes/ui/marcacoes_resumo_view.dart';
import '../widgets/musica/ui/musica_view.dart';
import '../widgets/versiculo/ui/versiculo_view.dart';

/// Ícone (chave de [IconsMap.mdiIcons], ou nula para usar só o [InfoCardDashboard.reserva]) e título (chave de
/// tradução) de um card da Dashboard: os mesmos do cabeçalho do card.
typedef InfoCardDashboard = ({String? icone, IconData reserva, String titulo});

/// Os cards da Dashboard pelo código (`public.dashboard_card.dcar_codigo`): o mesmo ícone e título no card e na
/// escolha dos cards (Personalizar a Dashboard).
abstract final class DashboardCards {
  static const oracao = 'oracao';
  static const historicoLeitura = 'historicoLeitura';
  static const versiculo = 'versiculo';
  static const musica = 'musica';
  static const anotacoes = 'anotacoes';
  static const marcacoes = 'marcacoes';
  static const eventos = 'eventos';

  /// Todos os cards que o app sabe mostrar, na ordem padrão (a de quem nunca personalizou e a usada sem conexão).
  static const codigos = [oracao, historicoLeitura, versiculo, musica, anotacoes, marcacoes, eventos];

  static const Map<String, InfoCardDashboard> info = {
    oracao: (icone: null, reserva: Icons.volunteer_activism_outlined, titulo: 'oracao'),
    historicoLeitura: (icone: HistoricoLeituraView.iconeHistorico, reserva: Icons.history, titulo: 'historicoLeitura'),
    versiculo: (icone: VersiculoView.iconeCard, reserva: Icons.menu_book_outlined, titulo: 'versiculo'),
    musica: (icone: MusicaView.iconeCard, reserva: Icons.music_note_outlined, titulo: 'musica'),
    anotacoes: (
      icone: MinhasAnotacoesView.iconeAnotacoes,
      reserva: Icons.sticky_note_2_outlined,
      titulo: 'minhasAnotacoes',
    ),
    marcacoes: (icone: MarcacoesResumoView.iconeCard, reserva: Icons.border_color_outlined, titulo: 'marcacoesTexto'),
    eventos: (icone: ProximosEventosView.iconeCard, reserva: Icons.event_outlined, titulo: 'proximosEventos'),
  };

  /// Ícone do card pelo código.
  static Widget icone(String codigo, {Color? color, double? size}) {
    final card = info[codigo];
    final chave = card?.icone;
    final dados = card == null ? Icons.dashboard_outlined : (chave == null ? null : IconsMap.mdiIcons[chave]);
    return Icon(dados ?? card!.reserva, color: color, size: size);
  }
}
