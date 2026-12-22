import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../data/model/plano/plano_model.dart';
import '../l10n/app_localizations.dart';
import '../routing/routes.dart';

/// Um limite do plano que impediu uma inclusão: o [recurso] e o [limite] (nulo se a API não disse).
typedef LimitePlano = ({String recurso, int? limite});

/// Aviso de limite do plano: a API responde 403 `planoLimite` (com `recurso` e `limite` no corpo) quando a gravação
/// passaria do limite; o app também confere alguns limites no aparelho (versões offline, anotações e marca-texto,
/// que ficam primeiro no aparelho). O aviso explica e oferece "Ver planos": o plano do usuário ou, nos recursos da
/// comunidade (membros, liderança, eventos, arquivos por evento e imagens), o plano da comunidade.
abstract final class AvisoPlano {
  /// O limite do plano no erro de [result] (403 `planoLimite` da API, ou [HandledException] com `planoLimite`), ou
  /// nulo se o erro é outro.
  static LimitePlano? doResultado(Result? result) {
    if (result case Error(:final error)) return doErro(error);
    return null;
  }

  /// O limite do plano no [erro], ou nulo se o erro é outro.
  static LimitePlano? doErro(Object? erro) => switch (erro) {
    HttpServiceException(message: kPlanoLimite, :final debugMessage) => (
      recurso: debugMessage?['recurso'] as String? ?? '',
      limite: (debugMessage?['limite'] as num?)?.toInt(),
    ),
    HandledException(message: kPlanoLimite) => (recurso: '', limite: null),
    _ => null,
  };

  /// O recurso é do plano da comunidade (membros, liderança, eventos, arquivos por evento e imagens).
  static bool daComunidade(String recurso) => kPlanoRecursosComunidade.contains(recurso);

  /// Mostra o aviso do [limite]. "Ver planos" abre "Meu plano" ou, nos recursos da comunidade, o plano da comunidade
  /// [comuId] (sem ele, só o aviso).
  static void mostrar(BuildContext context, LimitePlano limite, {int? comuId}) {
    final strings = AppLocalizations.of(context);
    final comunidade = daComunidade(limite.recurso);
    final destino = comunidade ? (comuId == null ? null : '${Routes.planoComunidade}/$comuId') : Routes.planos;
    final detalhe = limite.recurso.isEmpty || limite.limite == null
        ? ''
        : '\n\n${strings.translate('planoRecurso${limite.recurso[0].toUpperCase()}${limite.recurso.substring(1)}')}: '
              '${limite.limite}';
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate(kPlanoLimite),
        description:
            '${strings.translate(comunidade ? 'planoLimiteComunidadeDescricao' : 'planoLimiteDescricao')}$detalhe',
        titleButtonPrimary: strings.translate(destino == null ? 'ok' : 'verPlanos'),
        titleButtonSecondary: destino == null ? null : strings.translate('agoraNao'),
        isDismissible: true,
        statusDialog: DialogBottomSheetStatus.statusDefault,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          if (destino != null) context.push(destino);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }
}
