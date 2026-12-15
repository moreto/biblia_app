import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/local/conectividade.dart';
import '../l10n/app_localizations.dart';

/// Aviso de "sem conexão" em todas as telas: uma faixa no topo, enquanto a [conectividade] estiver offline.
///
/// Fica no `builder` do `MaterialApp`, por cima do roteador. A faixa ocupa a área da barra de status e as telas
/// abaixo dela perdem o recuo do topo (não ficam com espaço duplicado). Tocar na faixa testa a conexão de novo.
class AvisoConexao extends StatefulWidget {
  const AvisoConexao({super.key, required this.conectividade, required this.child});

  final Conectividade conectividade;
  final Widget child;

  @override
  State<AvisoConexao> createState() => _AvisoConexaoState();
}

class _AvisoConexaoState extends State<AvisoConexao> {
  StreamSubscription<bool>? _assinatura;
  late bool _online = widget.conectividade.online;
  bool _verificando = false;

  @override
  void initState() {
    super.initState();
    _assinatura = widget.conectividade.mudancas.listen((online) {
      if (mounted) setState(() => _online = online);
    });
    // O estado pode ter mudado antes de a assinatura existir (verificação do `main`).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _online != widget.conectividade.online) setState(() => _online = widget.conectividade.online);
    });
  }

  @override
  void dispose() {
    _assinatura?.cancel();
    super.dispose();
  }

  Future<void> _verificar() async {
    if (_verificando) return;
    setState(() => _verificando = true);
    final online = await widget.conectividade.verificar();
    if (mounted) {
      setState(() {
        _verificando = false;
        _online = online;
      });
    }
  }

  // A estrutura é a mesma com e sem a faixa: trocar a árvore recriaria o roteador (e perderia a navegação).
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_online) const SizedBox.shrink() else _faixa(context),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: !_online, child: widget.child),
        ),
      ],
    );
  }

  Widget _faixa(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final topo = MediaQuery.paddingOf(context).top;
    return Material(
      key: const ValueKey('avisoSemConexao'),
      color: colors.errorContainer,
      child: InkWell(
        onTap: _verificar,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, topo + 4, 16, 6),
          child: Row(
            children: [
              if (_verificando)
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.onErrorContainer),
                )
              else
                Icon(Icons.cloud_off_outlined, size: 18, color: colors.onErrorContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).translate('semConexaoAviso'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
