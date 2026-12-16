import 'dart:async';

import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import '../../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../../data/model/usuario/usuario_resumo_model.dart';
import '../../../../admin/configuracao/ui/widgets/configuracao_dialog_layout.dart';
import '../../../comunidade_lista/use_case/comunidade_lista_usecase.dart';
import '../comunidade_humanograma_view.dart';

/// Formulário de inclusão/alteração de uma pessoa da liderança da comunidade [comuId] ([comunidadeNome] aparece no
/// topo): a pessoa é um usuário do app, o cargo é escolhido entre os [cargos] do catálogo ou "sem cargo" e o superior
/// (estrutura hierárquica) entre os [superiores] (já sem a própria pessoa e quem está abaixo dela) ou "sem superior".
///
/// O usuário é escolhido pela busca ([buscar], a partir de [buscaMinimo] caracteres, [esperaBusca] depois da última
/// tecla) ou por "Eu mesmo" ([eu], nulo quando não se aplica); escolhido, aparece com a ação "Trocar usuário".
///
/// Ao salvar, [validar] (regra do use case) devolve a chave do problema, mostrada no formulário; sem problema,
/// retorna o [ComunidadeHumanogramaModel] preenchido. `null` quando cancelado.
class ComunidadeHumanogramaFormDialog extends StatefulWidget {
  const ComunidadeHumanogramaFormDialog({
    super.key,
    required this.comuId,
    required this.comunidadeNome,
    required this.cargos,
    required this.validar,
    required this.buscar,
    required this.buscaMinimo,
    this.superiores = const [],
    this.eu,
    this.pessoa,
  });

  final int comuId;
  final String comunidadeNome;
  final List<ComunidadeHumanogramaCargoModel> cargos;
  final String? Function(ComunidadeHumanogramaModel) validar;
  final Future<Result<List<UsuarioResumoModel>>> Function(String texto) buscar;
  final int buscaMinimo;

  /// Quem pode ser superior, na ordem da estrutura (o nível vira recuo no rótulo).
  final List<LiderancaNo> superiores;

  /// Usuário logado, oferecido como "Eu mesmo"; nulo quando não se aplica.
  final UsuarioResumoModel? eu;

  /// Pessoa em alteração; nula na inclusão.
  final ComunidadeHumanogramaModel? pessoa;

  static const esperaBusca = Duration(milliseconds: 400);

  /// Erro do superior, mostrado abaixo do campo "Superior".
  static const kSuperiorInvalido = 'superiorInvalido';

  /// Ícones (em `IconsMap.mdiIcons`).
  static const iconeCargo = 'badge-account-horizontal-outline';
  static const iconeBuscar = 'account-search-outline';
  static const iconeSuperior = 'sitemap-outline';

  static Future<ComunidadeHumanogramaModel?> show(
    BuildContext context, {
    required int comuId,
    required String comunidadeNome,
    required List<ComunidadeHumanogramaCargoModel> cargos,
    required String? Function(ComunidadeHumanogramaModel) validar,
    required Future<Result<List<UsuarioResumoModel>>> Function(String texto) buscar,
    required int buscaMinimo,
    List<LiderancaNo> superiores = const [],
    UsuarioResumoModel? eu,
    ComunidadeHumanogramaModel? pessoa,
  }) => ConfiguracaoDialogLayout.show<ComunidadeHumanogramaModel>(
    context,
    titulo: AppLocalizations.of(context).translate(pessoa?.chumId == null ? 'adicionarLideranca' : 'editarLideranca'),
    form: ComunidadeHumanogramaFormDialog(
      comuId: comuId,
      comunidadeNome: comunidadeNome,
      cargos: cargos,
      validar: validar,
      buscar: buscar,
      buscaMinimo: buscaMinimo,
      superiores: superiores,
      eu: eu,
      pessoa: pessoa,
    ),
  );

  @override
  State<ComunidadeHumanogramaFormDialog> createState() => _ComunidadeHumanogramaFormDialogState();
}

class _ComunidadeHumanogramaFormDialogState extends State<ComunidadeHumanogramaFormDialog> {
  final _busca = TextEditingController();
  Timer? _esperaBusca;

  /// Usuário escolhido; na alteração, começa com a pessoa atual.
  late UsuarioResumoModel? _usuario = widget.pessoa == null
      ? null
      : UsuarioResumoModel(
          usuaId: widget.pessoa!.usuaId,
          udetNome: widget.pessoa!.udetNome,
          udetUsuario: widget.pessoa!.udetUsuario,
        );

  /// Cargo escolhido; um cargo que não está mais no catálogo é mantido (aparece como "sem cargo" na lista).
  late int? _chcaId = widget.pessoa?.chcaId;

  /// Superior escolhido (`chumId` de outra pessoa da liderança); nulo = topo da estrutura.
  late int? _superior = widget.pessoa?.comuParentId;

  List<UsuarioResumoModel> _encontrados = const [];
  bool _buscando = false;
  bool _buscou = false;
  String? _erroBusca;

  /// Busca em andamento; respostas de buscas anteriores são descartadas.
  int _buscaAtual = 0;

  String? _erro;

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _onBuscaAlterada(String texto) {
    _esperaBusca?.cancel();
    _esperaBusca = Timer(ComunidadeHumanogramaFormDialog.esperaBusca, () => _buscar(texto));
  }

  Future<void> _buscar(String texto) async {
    _esperaBusca?.cancel();
    final busca = ++_buscaAtual;
    if (texto.trim().length < widget.buscaMinimo) {
      setState(() {
        _encontrados = const [];
        _buscando = false;
        _buscou = false;
        _erroBusca = null;
      });
      return;
    }
    setState(() => _buscando = true);
    final result = await widget.buscar(texto);
    if (!mounted || busca != _buscaAtual) return;
    setState(() {
      _buscando = false;
      _buscou = true;
      switch (result) {
        case Ok(value: final lista):
          _encontrados = lista;
          _erroBusca = null;
        case Error():
          _encontrados = const [];
          _erroBusca = kDefaultAppError;
      }
    });
  }

  void _escolher(UsuarioResumoModel? usuario) {
    _esperaBusca?.cancel();
    _buscaAtual++;
    setState(() {
      _usuario = usuario;
      _erro = null;
      _busca.clear();
      _encontrados = const [];
      _buscando = false;
      _buscou = false;
      _erroBusca = null;
    });
  }

  void _confirmar() {
    final usuario = _usuario;
    final pessoa = ComunidadeHumanogramaModel(
      chumId: widget.pessoa?.chumId,
      comuId: widget.comuId,
      comuParentId: _superior,
      usuaId: usuario?.usuaId ?? 0,
      udetNome: usuario?.udetNome,
      udetUsuario: usuario?.udetUsuario,
      chcaId: _chcaId,
      chcaCargo: _chcaId == null
          ? null
          : widget.cargos.where((c) => c.chcaId == _chcaId).map((c) => c.chcaCargo).firstOrNull ??
                widget.pessoa?.chcaCargo,
    );
    final erro = widget.validar(pessoa);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.of(context).pop(pessoa);
  }

  /// "Nome · Cargo", recuado pelo nível na estrutura.
  static String _rotuloSuperior(LiderancaNo n) {
    final cargo = n.pessoa.chcaCargo?.trim();
    final nome = cargo == null || cargo.isEmpty ? n.pessoa.nome : '${n.pessoa.nome} · $cargo';
    return '${'   ' * n.nivel}$nome';
  }

  static String _nome(UsuarioResumoModel u) {
    final nome = u.udetNome?.trim() ?? '';
    return nome.isNotEmpty ? nome : (u.udetUsuario ?? '');
  }

  static String _iniciais(UsuarioResumoModel u) {
    final partes = _nome(u).split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final primeira = partes.first.characters.first;
    final ultima = partes.length > 1 ? partes.last.characters.first : '';
    return (primeira + ultima).toUpperCase();
  }

  Widget _usuarioTile(UsuarioResumoModel u, {Key? key, Widget? trailing, VoidCallback? onTap}) => ListTile(
    key: key,
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(child: Text(_iniciais(u))),
    title: Text(_nome(u)),
    subtitle: u.udetUsuario == null ? null : Text('@${u.udetUsuario}'),
    trailing: trailing,
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final erro = _erro;
    final usuario = _usuario;
    final eu = widget.eu;

    return ConfiguracaoDialogLayout(
      onSave: _confirmar,
      fields: [
        Text(widget.comunidadeNome, style: theme.textTheme.titleSmall),
        if (usuario != null)
          _usuarioTile(
            usuario,
            key: const ValueKey('usuarioLideranca'),
            trailing: TextButton(
              key: const ValueKey('trocarUsuario'),
              onPressed: () => _escolher(null),
              child: Text(strings.translate('trocarUsuario')),
            ),
          )
        else ...[
          TextField(
            key: const ValueKey('buscaLideranca'),
            controller: _busca,
            autofocus: true,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            onChanged: _onBuscaAlterada,
            onSubmitted: _buscar,
            decoration: InputDecoration(
              labelText: strings.translate('buscarUsuario'),
              hintText: strings.translate('buscarUsuarioDica'),
              prefixIcon: ComunidadeHumanogramaView.icone(
                ComunidadeHumanogramaFormDialog.iconeBuscar,
                Icons.person_search_outlined,
              ),
              errorText: erro == null || erro == ComunidadeHumanogramaFormDialog.kSuperiorInvalido
                  ? null
                  : strings.translate(erro),
            ),
          ),
          if (_buscando) const LinearProgressIndicator(),
          if (_erroBusca != null)
            Text(
              strings.translate(_erroBusca!),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          if (_buscou && !_buscando && _encontrados.isEmpty && _erroBusca == null)
            Text(strings.translate('nenhumUsuarioEncontrado'), style: theme.textTheme.bodySmall),
          if (eu != null && _encontrados.isEmpty)
            ListTile(
              key: const ValueKey('euMesmo'),
              contentPadding: EdgeInsets.zero,
              leading: ComunidadeHumanogramaView.icone(ComunidadeHumanogramaView.iconePessoa, Icons.person_outline),
              title: Text(strings.translate('euMesmo')),
              subtitle: Text(_nome(eu)),
              onTap: () => _escolher(eu),
            ),
          for (final encontrado in _encontrados)
            _usuarioTile(
              encontrado,
              key: ValueKey('usuarioEncontrado${encontrado.usuaId}'),
              onTap: () => _escolher(encontrado),
            ),
        ],
        if (usuario != null && erro != null && erro != ComunidadeHumanogramaFormDialog.kSuperiorInvalido)
          Text(strings.translate(erro), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        CampoLista<int?>(
          rotulo: strings.translate('cargo'),
          valor: _chcaId,
          decoration: InputDecoration(
            prefixIcon: ComunidadeHumanogramaView.icone(
              ComunidadeHumanogramaFormDialog.iconeCargo,
              Icons.badge_outlined,
            ),
          ),
          opcoes: [
            OpcaoLista<int?>(null, strings.translate('semCargo')),
            for (final cargo in widget.cargos) OpcaoLista<int?>(cargo.chcaId, cargo.chcaCargo),
          ],
          onChanged: (chcaId) => setState(() => _chcaId = chcaId),
        ),
        CampoLista<int?>(
          rotulo: strings.translate('superior'),
          valor: _superior,
          decoration: InputDecoration(
            prefixIcon: ComunidadeHumanogramaView.icone(
              ComunidadeHumanogramaFormDialog.iconeSuperior,
              Icons.account_tree_outlined,
            ),
          ),
          opcoes: [
            OpcaoLista<int?>(null, strings.translate('semSuperior')),
            for (final n in widget.superiores) OpcaoLista<int?>(n.pessoa.chumId, _rotuloSuperior(n)),
          ],
          onChanged: (chumId) => setState(() {
            _superior = chumId;
            _erro = null;
          }),
        ),
        if (erro == ComunidadeHumanogramaFormDialog.kSuperiorInvalido)
          Text(strings.translate(erro!), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
      ],
    );
  }
}
