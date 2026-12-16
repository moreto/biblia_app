import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../../data/model/localidade/estado_model.dart';
import '../../../../../data/model/localidade/municipio_model.dart';
import '../../../../../data/model/localidade/pais_model.dart';
import '../../../../admin/configuracao/ui/widgets/configuracao_dialog_layout.dart';
import '../../use_case/comunidade_endereco_usecase.dart' show ComunidadeEnderecoUseCase, EnderecoLimites;
import '../comunidade_endereco_view.dart';

/// Formulário de inclusão/alteração do endereço da comunidade [comuId] ([comunidadeNome] aparece no topo):
/// país, CEP, logradouro, número (só dígitos), complemento, bairro, estado e município, com os tamanhos de [limites].
///
/// Países, estados e municípios vêm de [paises], [estados] e [municipios] (do viewmodel, com cache no use case). O
/// país vem primeiro: o do endereço ou, na inclusão, o primeiro da lista (os preferidos vêm no topo, ex.: Brasil);
/// trocar o país carrega os estados dele e limpa estado e município; os municípios são carregados ao escolher o
/// estado. No Brasil o campo é o CEP (só dígitos, 8); nos demais países, o código postal (letras, dígitos, espaço e
/// hífen, opcional). Ao salvar, [validar] (regra do use case) devolve a chave do problema, mostrada no formulário;
/// sem problema, retorna o [ComunidadeEnderecoModel] preenchido (com o país). `null` quando cancelado.
class ComunidadeEnderecoFormDialog extends StatefulWidget {
  const ComunidadeEnderecoFormDialog({
    super.key,
    required this.comuId,
    required this.comunidadeNome,
    required this.paises,
    required this.estados,
    required this.municipios,
    required this.validar,
    required this.limites,
    this.endereco,
  });

  final int comuId;
  final String comunidadeNome;
  final Future<Result<List<PaisModel>>> Function() paises;
  final Future<Result<List<EstadoModel>>> Function(int paisId) estados;
  final Future<Result<List<MunicipioModel>>> Function(int estaId) municipios;
  final String? Function(ComunidadeEnderecoModel) validar;

  /// Tamanhos máximos dos campos (regra do use case).
  final EnderecoLimites limites;

  /// Endereço em alteração; nulo na inclusão.
  final ComunidadeEnderecoModel? endereco;

  static Future<ComunidadeEnderecoModel?> show(
    BuildContext context, {
    required int comuId,
    required String comunidadeNome,
    required Future<Result<List<PaisModel>>> Function() paises,
    required Future<Result<List<EstadoModel>>> Function(int paisId) estados,
    required Future<Result<List<MunicipioModel>>> Function(int estaId) municipios,
    required String? Function(ComunidadeEnderecoModel) validar,
    required EnderecoLimites limites,
    ComunidadeEnderecoModel? endereco,
  }) => ConfiguracaoDialogLayout.show<ComunidadeEnderecoModel>(
    context,
    titulo: AppLocalizations.of(context).translate(endereco?.cendId == null ? 'novoEndereco' : 'editarEndereco'),
    form: ComunidadeEnderecoFormDialog(
      comuId: comuId,
      comunidadeNome: comunidadeNome,
      paises: paises,
      estados: estados,
      municipios: municipios,
      validar: validar,
      limites: limites,
      endereco: endereco,
    ),
  );

  @override
  State<ComunidadeEnderecoFormDialog> createState() => _ComunidadeEnderecoFormDialogState();
}

class _ComunidadeEnderecoFormDialogState extends State<ComunidadeEnderecoFormDialog> {
  late final _cep = TextEditingController(
    text: ComunidadeEnderecoUseCase.doBrasil(widget.endereco?.paisIso2)
        ? widget.endereco?.cendCep.replaceAll(RegExp(r'\D'), '')
        : widget.endereco?.cendCep,
  );
  late final _logradouro = TextEditingController(text: widget.endereco?.cendLogradouro);
  late final _numero = TextEditingController(text: widget.endereco?.cendNumero);
  late final _complemento = TextEditingController(text: widget.endereco?.cendComplemento);
  late final _bairro = TextEditingController(text: widget.endereco?.cendBairro);

  List<PaisModel>? _paises;
  List<EstadoModel>? _estados;
  List<MunicipioModel>? _municipios;
  late int? _paisId = widget.endereco?.paisId;
  late int? _estaId = widget.endereco?.estaId;
  late int? _muniId = widget.endereco?.muniId;
  bool _carregandoMunicipios = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarPaises();
  }

  /// País selecionado; nulo enquanto os países carregam.
  PaisModel? get _pais => _paises?.where((p) => p.paisId == _paisId).firstOrNull;

  /// CEP do Brasil (só dígitos) ou código postal de outro país. Sem país conhecido, a regra do Brasil.
  bool get _brasil => ComunidadeEnderecoUseCase.doBrasil(_pais?.paisIso2);

  Future<void> _carregarPaises() async {
    final result = await widget.paises();
    if (!mounted) return;
    switch (result) {
      case Ok(value: final paises):
        setState(() {
          _paises = paises;
          // Endereço sem país (API antiga) ou país fora da lista: o do Brasil, se houver; senão o primeiro.
          if (!paises.any((p) => p.paisId == _paisId)) {
            final padrao = widget.endereco == null ? null : PaisModel.kBrasil;
            _paisId = paises.where((p) => p.paisId == padrao).firstOrNull?.paisId ?? paises.firstOrNull?.paisId;
          }
        });
        final paisId = _paisId;
        if (paisId != null) await _carregarEstados(paisId, manterSelecao: true);
      case Error(error: final error):
        setState(() {
          _paises = const [];
          _estados = const [];
          _erro = error is HandledException ? error.message : 'erroApi';
        });
    }
  }

  /// Troca o país: carrega os estados dele e limpa estado e município.
  void _selecionarPais(int paisId) {
    if (paisId == _paisId) return;
    final eraBrasil = _brasil;
    setState(() => _paisId = paisId);
    // O CEP do Brasil e o código postal têm formatos diferentes: ao trocar entre eles, o campo começa vazio.
    if (eraBrasil != _brasil) _cep.clear();
    _carregarEstados(paisId);
  }

  @override
  void dispose() {
    for (final controller in [_cep, _logradouro, _numero, _complemento, _bairro]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _carregarEstados(int paisId, {bool manterSelecao = false}) async {
    setState(() {
      _estados = null;
      _municipios = null;
      if (!manterSelecao) {
        _estaId = null;
        _muniId = null;
      }
    });
    final result = await widget.estados(paisId);
    if (!mounted || _paisId != paisId) return;
    switch (result) {
      case Ok(value: final estados):
        setState(() {
          _estados = estados;
          // Sem estaId (API antiga), tenta pela sigla do endereço.
          _estaId ??= estados.where((e) => e.estaSigla == widget.endereco?.estaSigla).firstOrNull?.estaId;
          if (!estados.any((e) => e.estaId == _estaId)) _estaId = null;
        });
        final estaId = _estaId;
        if (estaId != null) await _carregarMunicipios(estaId, manterSelecao: manterSelecao);
      case Error(error: final error):
        setState(() {
          _estados = const [];
          _erro = error is HandledException ? error.message : 'erroApi';
        });
    }
  }

  Future<void> _carregarMunicipios(int estaId, {bool manterSelecao = false}) async {
    setState(() {
      _estaId = estaId;
      _municipios = null;
      _carregandoMunicipios = true;
      if (!manterSelecao) _muniId = null;
    });
    final result = await widget.municipios(estaId);
    if (!mounted || _estaId != estaId) return;
    setState(() {
      _carregandoMunicipios = false;
      switch (result) {
        case Ok(value: final municipios):
          _municipios = municipios;
          if (!municipios.any((m) => m.muniId == _muniId)) _muniId = null;
        case Error(error: final error):
          _municipios = const [];
          _erro = error is HandledException ? error.message : 'erroApi';
      }
    });
  }

  void _confirmar() {
    final endereco = ComunidadeEnderecoModel(
      cendId: widget.endereco?.cendId,
      comuId: widget.comuId,
      cendCep: _cep.text,
      cendLogradouro: _logradouro.text,
      cendNumero: _numero.text,
      cendComplemento: _complemento.text,
      cendBairro: _bairro.text,
      muniId: _muniId ?? 0,
      paisId: _pais?.paisId,
      paisIso2: _pais?.paisIso2,
      paisNome: _pais?.paisNome,
    );
    final erro = widget.validar(endereco);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.of(context).pop(endereco);
  }

  TextField _campo(
    TextEditingController controller,
    String rotulo, {
    TextInputType? teclado,
    List<TextInputFormatter>? formatadores,
    int? maxLength,
    bool autofocus = false,
    Widget? prefixo,
  }) => TextField(
    controller: controller,
    autofocus: autofocus,
    keyboardType: teclado,
    inputFormatters: formatadores,
    maxLength: maxLength,
    textInputAction: TextInputAction.next,
    textCapitalization: teclado == null ? TextCapitalization.words : TextCapitalization.none,
    decoration: InputDecoration(labelText: AppLocalizations.of(context).translate(rotulo), prefixIcon: prefixo),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final novo = widget.endereco?.cendId == null;
    final paises = _paises;
    final estados = _estados;
    final municipios = _municipios;
    final erro = _erro;
    final brasil = _brasil;

    return ConfiguracaoDialogLayout(
      onSave: _confirmar,
      fields: [
        Text(widget.comunidadeNome, style: Theme.of(context).textTheme.titleSmall),
        CampoLista<int?>(
          rotulo: strings.translate('pais'),
          valor: _paisId,
          decoration: InputDecoration(
            prefixIcon: ComunidadeEnderecoView.icone(ComunidadeEnderecoView.iconePais, Icons.public),
          ),
          opcoes: [for (final pais in paises ?? const <PaisModel>[]) OpcaoLista(pais.paisId, pais.paisNome)],
          onChanged: paises == null ? null : (paisId) => paisId == null ? null : _selecionarPais(paisId),
        ),
        brasil
            ? _campo(
                _cep,
                'cep',
                teclado: TextInputType.number,
                formatadores: [FilteringTextInputFormatter.digitsOnly],
                maxLength: widget.limites.cep,
                autofocus: novo,
                prefixo: ComunidadeEnderecoView.icone(ComunidadeEnderecoView.iconeEndereco, Icons.place_outlined),
              )
            : _campo(
                _cep,
                'codigoPostal',
                teclado: TextInputType.text,
                formatadores: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 -]'))],
                maxLength: widget.limites.codigoPostal,
                autofocus: novo,
                prefixo: ComunidadeEnderecoView.icone(ComunidadeEnderecoView.iconeEndereco, Icons.place_outlined),
              ),
        _campo(_logradouro, 'logradouro', maxLength: widget.limites.logradouro),
        Row(
          children: [
            SizedBox(
              width: 110,
              child: _campo(
                _numero,
                'numero',
                teclado: TextInputType.number,
                formatadores: [FilteringTextInputFormatter.digitsOnly],
                maxLength: widget.limites.numero,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _campo(_complemento, 'complemento', maxLength: widget.limites.complemento)),
          ],
        ),
        _campo(_bairro, 'bairro', maxLength: widget.limites.bairro),
        CampoLista<int?>(
          rotulo: strings.translate('estado'),
          valor: _estaId,
          opcoes: [
            for (final estado in estados ?? const <EstadoModel>[])
              OpcaoLista(estado.estaId, ComunidadeEnderecoUseCase.rotuloEstado(estado, brasil: brasil)),
          ],
          onChanged: estados == null ? null : (estaId) => estaId == null ? null : _carregarMunicipios(estaId),
        ),
        CampoLista<int?>(
          rotulo: strings.translate('municipio'),
          valor: _muniId,
          decoration: InputDecoration(
            suffixIcon: _carregandoMunicipios
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : null,
          ),
          opcoes: [
            for (final municipio in municipios ?? const <MunicipioModel>[])
              OpcaoLista(municipio.muniId, municipio.muniNome),
          ],
          onChanged: municipios == null || municipios.isEmpty ? null : (muniId) => setState(() => _muniId = muniId),
        ),
        if (erro != null) Text(strings.translate(erro), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    );
  }
}
