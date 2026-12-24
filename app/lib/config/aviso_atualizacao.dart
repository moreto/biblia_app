import 'dart:async';

import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Situação da atualização do app na loja.
enum EstadoAtualizacao { nenhuma, disponivel, baixando, baixada }

/// A loja de onde o app foi instalado: diz se há versão nova, baixa e instala.
abstract interface class AtualizacaoLoja {
  /// Há versão nova? Sem loja (iOS, debug, instalado fora da loja) ou com erro: [EstadoAtualizacao.nenhuma].
  Future<EstadoAtualizacao> verificar();

  /// Baixa a versão nova em segundo plano (a loja pede a confirmação antes). Completa com true quando terminar de
  /// baixar; false se a pessoa recusou ou o download falhou.
  Future<bool> baixar();

  /// Instala a versão baixada e reinicia o app.
  Future<void> instalar();
}

/// Atualização pelo Google Play (In-App Updates, fluxo flexível): funciona também nos testes interno e fechado, desde
/// que o app tenha sido instalado pela Play Store com a conta do testador. Só no Android e em builds de release.
class AtualizacaoPlayStore implements AtualizacaoLoja {
  bool get _suportado => !kIsWeb && kReleaseMode && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<EstadoAtualizacao> verificar() async {
    if (!_suportado) return EstadoAtualizacao.nenhuma;
    try {
      final info = await InAppUpdate.checkForUpdate();
      // Baixada numa abertura anterior e ainda não instalada: só falta reiniciar.
      if (info.installStatus == InstallStatus.downloaded) return EstadoAtualizacao.baixada;
      if (info.installStatus == InstallStatus.downloading || info.installStatus == InstallStatus.pending) {
        return EstadoAtualizacao.baixando;
      }
      final disponivel = info.updateAvailability == UpdateAvailability.updateAvailable && info.flexibleUpdateAllowed;
      return disponivel ? EstadoAtualizacao.disponivel : EstadoAtualizacao.nenhuma;
    } catch (erro) {
      // Ex.: instalado fora da Play Store (APK, flutter run) ou sem a Play Store no aparelho.
      Log.print('$erro', name: kApp, title: 'Atualização do app');
      return EstadoAtualizacao.nenhuma;
    }
  }

  @override
  Future<bool> baixar() async {
    try {
      return await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success;
    } catch (erro) {
      Log.print('$erro', name: kApp, title: 'Atualização do app');
      return false;
    }
  }

  @override
  Future<void> instalar() => InAppUpdate.completeFlexibleUpdate();
}

/// Aviso de versão nova na loja, em todas as telas: uma faixa no topo, como a de "sem conexão" ([AvisoConexao]).
///
/// Verifica ao abrir o app e ao voltar a ele. "Atualizar" baixa em segundo plano (a pessoa continua usando o app);
/// baixada, a faixa oferece "Reiniciar", que instala. O X esconde a faixa até o app ser aberto de novo (uma versão já
/// baixada continua sendo oferecida).
class AvisoAtualizacao extends StatefulWidget {
  const AvisoAtualizacao({super.key, required this.loja, required this.child});

  final AtualizacaoLoja loja;
  final Widget child;

  @override
  State<AvisoAtualizacao> createState() => _AvisoAtualizacaoState();
}

class _AvisoAtualizacaoState extends State<AvisoAtualizacao> {
  EstadoAtualizacao _estado = EstadoAtualizacao.nenhuma;
  bool _dispensado = false;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: () => unawaited(_verificar()));
    unawaited(_verificar());
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _verificar() async {
    if (_estado == EstadoAtualizacao.baixando) return;
    final estado = await widget.loja.verificar();
    if (mounted && estado != _estado) setState(() => _estado = estado);
  }

  Future<void> _baixar() async {
    setState(() => _estado = EstadoAtualizacao.baixando);
    final baixou = await widget.loja.baixar();
    if (!mounted) return;
    setState(() => _estado = baixou ? EstadoAtualizacao.baixada : EstadoAtualizacao.disponivel);
  }

  bool get _visivel => _estado == EstadoAtualizacao.baixada || (_estado != EstadoAtualizacao.nenhuma && !_dispensado);

  // A estrutura é a mesma com e sem a faixa: trocar a árvore recriaria o roteador (e perderia a navegação).
  @override
  Widget build(BuildContext context) {
    final visivel = _visivel;
    return Column(
      children: [
        if (visivel) _faixa(context) else const SizedBox.shrink(),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: visivel, child: widget.child),
        ),
      ],
    );
  }

  Widget _faixa(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onPrimaryContainer);
    final topo = MediaQuery.paddingOf(context).top;
    final botao = TextButton.styleFrom(
      foregroundColor: colors.onPrimaryContainer,
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Material(
      key: const ValueKey('avisoAtualizacao'),
      color: colors.primaryContainer,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topo + 2, 4, 2),
        child: Row(
          children: [
            if (_estado == EstadoAtualizacao.baixando)
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: colors.onPrimaryContainer),
              )
            else
              Icon(Icons.system_update_outlined, size: 18, color: colors.onPrimaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                strings.translate(switch (_estado) {
                  EstadoAtualizacao.baixando => 'atualizacaoBaixando',
                  EstadoAtualizacao.baixada => 'atualizacaoBaixada',
                  _ => 'atualizacaoDisponivel',
                }),
                style: texto,
              ),
            ),
            if (_estado == EstadoAtualizacao.disponivel)
              TextButton(style: botao, onPressed: _baixar, child: Text(strings.translate('atualizar'))),
            if (_estado == EstadoAtualizacao.baixada)
              TextButton(
                style: botao,
                onPressed: () => unawaited(widget.loja.instalar()),
                child: Text(strings.translate('reiniciar')),
              ),
            if (_estado != EstadoAtualizacao.baixada)
              // Sem tooltip: a faixa fica acima do Navigator, sem o Overlay que o tooltip usa.
              Semantics(
                button: true,
                label: strings.translate('fechar'),
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close, size: 18, color: colors.onPrimaryContainer),
                  onPressed: () => setState(() => _dispensado = true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
