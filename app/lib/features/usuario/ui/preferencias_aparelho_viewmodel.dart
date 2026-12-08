import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:flutter/material.dart';

import '../../../config/lembrete_leitura.dart';
import '../../../config/leitura_preferencia.dart';
import '../use_case/preferencias_aparelho_usecase.dart';

/// Estado da seção "Neste aparelho" (tema, idioma e lembrete diário de leitura). Tema e idioma valem na hora;
/// [lembreteCommand] liga (com o horário) ou desliga o lembrete. O título e o texto da notificação vêm traduzidos da
/// view.
class PreferenciasAparelhoViewmodel extends ChangeNotifier {
  PreferenciasAparelhoViewmodel({required this.preferenciasAparelhoUseCase}) {
    Log.print(super.runtimeType);
  }

  final PreferenciasAparelhoUseCase preferenciasAparelhoUseCase;

  late final Command1<void, ({bool ligado, HorarioLembrete? horario, String titulo, String texto})> lembreteCommand =
      Command1(_lembrete);

  TemaApp get tema => preferenciasAparelhoUseCase.tema;

  Locale? get idioma => preferenciasAparelhoUseCase.idioma;

  HorarioLembrete? get lembrete => preferenciasAparelhoUseCase.lembrete;

  void setTema(TemaApp tema) {
    preferenciasAparelhoUseCase.setTema(tema);
    notifyListeners();
  }

  void setIdioma(Locale? locale) {
    preferenciasAparelhoUseCase.setIdioma(locale);
    notifyListeners();
  }

  Future<Result<void>> _lembrete(({bool ligado, HorarioLembrete? horario, String titulo, String texto}) pedido) async {
    final result = pedido.ligado
        ? await preferenciasAparelhoUseCase.ativarLembrete(
            horario: pedido.horario,
            titulo: pedido.titulo,
            texto: pedido.texto,
          )
        : await preferenciasAparelhoUseCase.desativarLembrete();
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    lembreteCommand.dispose();
    super.dispose();
  }
}
