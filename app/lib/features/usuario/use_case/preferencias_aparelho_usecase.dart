import 'package:commons/commons.dart';
import 'package:flutter/widgets.dart';

import '../../../config/idioma_preferencia.dart';
import '../../../config/lembrete_leitura.dart';
import '../../../config/leitura_preferencia.dart';
import '../../../config/tema_preferencia.dart';

/// Regras da seção "Neste aparelho" da aba Configurações de "Meus dados": tema, idioma e lembrete diário de leitura.
///
/// Diferente das configurações da conta (gravadas na API com "Salvar"), estas ficam no aparelho e valem na hora:
/// - tema ([TemaPreferencia]) e idioma ([IdiomaPreferencia]; nulo segue o do aparelho), os mesmos da home e da
///   apresentação;
/// - lembrete: [ativarLembrete] pede a permissão de notificações e agenda o lembrete todo dia no horário; sem
///   permissão, devolve `permissaoNotificacaoNegada` e o lembrete continua desligado. [desativarLembrete] cancela.
///   O horário fica em [LembretePreferencia]; o padrão ao ligar é [horarioPadrao].
class PreferenciasAparelhoUseCase {
  PreferenciasAparelhoUseCase({
    required this.temaPreferencia,
    required this.idiomaPreferencia,
    required this.lembretePreferencia,
    required this.lembreteLeitura,
  }) {
    Log.print(super.runtimeType);
  }

  static const HorarioLembrete horarioPadrao = (hora: 7, minuto: 0);
  static const kPermissaoNegada = 'permissaoNotificacaoNegada';

  final TemaPreferencia temaPreferencia;
  final IdiomaPreferencia idiomaPreferencia;
  final LembretePreferencia lembretePreferencia;
  final LembreteLeitura lembreteLeitura;

  TemaApp get tema => temaPreferencia.tema;

  void setTema(TemaApp tema) => temaPreferencia.setTema(tema);

  Locale? get idioma => idiomaPreferencia.locale;

  void setIdioma(Locale? locale) => idiomaPreferencia.setLocale(locale);

  HorarioLembrete? get lembrete => lembretePreferencia.lembrete;

  /// Agenda o lembrete no [horario] (o atual ou [horarioPadrao], se nulo) com o [titulo] e o [texto] já traduzidos.
  Future<Result<void>> ativarLembrete({HorarioLembrete? horario, required String titulo, required String texto}) async {
    final escolhido = horario ?? lembrete ?? horarioPadrao;
    try {
      if (!await lembreteLeitura.agendar(escolhido, titulo: titulo, texto: texto)) {
        return Result.error(HandledException(message: kPermissaoNegada));
      }
      lembretePreferencia.setLembrete(escolhido);
      return const Result.ok(null);
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  Future<Result<void>> desativarLembrete() async {
    try {
      await lembreteLeitura.cancelar();
      lembretePreferencia.setLembrete(null);
      return const Result.ok(null);
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
