import 'dart:async';
import 'dart:convert';

import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:service/service.dart';

import '../../../../config/anotacao_leitura.dart';
import '../../../../config/marca_texto.dart';
import '../../../../data/local/conectividade.dart';
import '../repository/leitura_marcacao_repository.dart';

/// Chave de um capítulo na lista de pendências: `versaId:livrId:capiNumero`.
String chaveCapitulo(CapituloVersao c) => '${c.versaId}:${c.livrId}:${c.capiNumero}';

/// Capítulo de uma chave de [chaveCapitulo]; nulo se fora do formato.
CapituloVersao? capituloDaPendencia(String chave) => capituloDaChave('x:$chave', 'x');

/// Estado da sincronização das marcações guardado no aparelho: capítulos e tags alterados e ainda não enviados, e
/// o usuário dono das marcações do aparelho.
abstract interface class MarcacaoPendencias {
  Future<Set<String>> capitulos();
  Future<void> salvarCapitulos(Set<String> chaves);
  Future<bool> tags();
  Future<void> salvarTags(bool pendente);
  Future<int?> usuario();
  Future<void> salvarUsuario(int usuaId);
}

/// [MarcacaoPendencias] em secure storage ([kReadingSyncPending], [kReadingSyncTagsPending], [kReadingSyncUser]).
class MarcacaoPendenciasLocal implements MarcacaoPendencias {
  MarcacaoPendenciasLocal({BBSecureStorage? storage}) : _storage = storage ?? BBSecureStorage();

  final BBSecureStorage _storage;

  @override
  Future<Set<String>> capitulos() async {
    final json = await _storage.readSecureData(kReadingSyncPending);
    if (json == null || json.isEmpty) return {};
    try {
      final lista = jsonDecode(json);
      return lista is List ? lista.whereType<String>().toSet() : {};
    } on FormatException {
      return {};
    }
  }

  @override
  Future<void> salvarCapitulos(Set<String> chaves) => chaves.isEmpty
      ? _storage.deleteSecureDataByKey(kReadingSyncPending)
      : _storage.writeSecureData(SecureStorageModel(kReadingSyncPending, jsonEncode(chaves.toList())));

  @override
  Future<bool> tags() async => await _storage.readSecureData(kReadingSyncTagsPending) == 'true';

  @override
  Future<void> salvarTags(bool pendente) => pendente
      ? _storage.writeSecureData(SecureStorageModel(kReadingSyncTagsPending, 'true'))
      : _storage.deleteSecureDataByKey(kReadingSyncTagsPending);

  @override
  Future<int?> usuario() async => int.tryParse(await _storage.readSecureData(kReadingSyncUser) ?? '');

  @override
  Future<void> salvarUsuario(int usuaId) => _storage.writeSecureData(SecureStorageModel(kReadingSyncUser, '$usuaId'));
}

/// Sincroniza com a API (`/v1/leitura-marcacao` e `/v1/leitura-tag`) o marca-texto, as anotações e as tags da
/// leitura, que continuam guardados no aparelho e valem sem login.
///
/// - **Local primeiro.** A leitura grava no aparelho e marca o capítulo (ou as tags) como pendente
///   ([capituloAlterado], [tagsAlteradas]); o envio vem depois, sem a tela esperar.
/// - **Envio.** Cada capítulo pendente vai inteiro (marca-texto e anotações) num `PUT`; listas vazias apagam o
///   capítulo na API. Sem conexão, sessão vencida ou header inválido (400 `tokenInvalido`/`headerInvalido`), erro 5xx
///   ou sem consentimento (403), o envio para e as pendências esperam a próxima vez. Dado recusado (400
///   `dadosInvalidos`) não trava os outros capítulos, mas continua pendente: fica no aparelho, não é sobrescrito nem
///   apagado pelo recebimento e é reenviado nas próximas vezes.
/// - **Recebimento.** Depois do envio, as marcações da API substituem as do aparelho nos capítulos sem pendência,
///   e capítulos que sumiram da API (apagados em outro aparelho) são apagados aqui. A cada mudança no aparelho,
///   [versao] cresce e os ouvintes são avisados (para a tela recarregar).
/// - **Dono.** Na primeira sincronização de um usuário, as marcações feitas sem login vão para a conta dele. Se as
///   do aparelho eram de outro usuário, são apagadas antes de receber as do novo (não se misturam contas).
///
/// Quando roda: ao abrir o app e quando a conexão volta ([iniciar]), quando o app volta ao primeiro plano e quando
/// a leitura ou as anotações abrem ([agendar]). Só uma por vez; um pedido no meio dela faz rodar de novo ao final.
class MarcacaoSincronizacao extends ChangeNotifier {
  MarcacaoSincronizacao({
    required this._anotacoes,
    required this._marcas,
    required this._remoto,
    required this._conectividade,
    required this._pendencias,
    int? Function()? usuarioLogado,
  }) : _usuarioLogado = usuarioLogado ?? (() => AuthSession.instance.userId);

  /// Armazenamentos do aparelho (os locais, não os sincronizados, para não marcar pendência ao receber).
  final AnotacaoArmazenamento _anotacoes;
  final MarcaTextoArmazenamento _marcas;
  final LeituraMarcacaoRepository _remoto;
  final Conectividade _conectividade;
  final MarcacaoPendencias _pendencias;
  final int? Function() _usuarioLogado;

  StreamSubscription<bool>? _assinatura;
  Future<void>? _emAndamento;
  bool _repetir = false;

  int _versao = 0;

  /// Cresce cada vez que a sincronização muda as marcações do aparelho.
  int get versao => _versao;

  /// Passa a sincronizar quando a conexão volta e já tenta sincronizar.
  void iniciar() {
    _assinatura ??= _conectividade.mudancas.listen((online) {
      if (online) agendar();
    });
    agendar();
  }

  /// Pede uma sincronização sem esperar por ela.
  void agendar() => unawaited(sincronizar());

  /// Sincroniza; se já há uma rodando, devolve a mesma e roda de novo ao final.
  Future<void> sincronizar() {
    final emAndamento = _emAndamento;
    if (emAndamento != null) {
      _repetir = true;
      return emAndamento;
    }
    return _emAndamento = _rodar().whenComplete(() => _emAndamento = null);
  }

  /// Marca o capítulo como alterado no aparelho e agenda o envio.
  Future<void> capituloAlterado(int versaId, int livrId, int capiNumero) async {
    await _protegido(() async {
      final chaves = await _pendencias.capitulos();
      final chave = chaveCapitulo((versaId: versaId, livrId: livrId, capiNumero: capiNumero));
      if (chaves.add(chave)) await _pendencias.salvarCapitulos(chaves);
    });
    agendar();
  }

  /// Marca as tags como alteradas no aparelho e agenda o envio.
  Future<void> tagsAlteradas() async {
    await _protegido(() => _pendencias.salvarTags(true));
    agendar();
  }

  Future<void> _rodar() async {
    do {
      _repetir = false;
      final usuaId = _usuarioLogado();
      if (usuaId == null || !_conectividade.online) return;
      await _protegido(() async {
        final mudou = await _assumirDono(usuaId);
        final continuar = await _enviar();
        final recebeu = continuar && await _receber();
        if (mudou || recebeu) {
          _versao++;
          notifyListeners();
        }
      });
    } while (_repetir);
  }

  /// Na primeira sincronização de [usuaId] no aparelho: marcações sem dono vão para a conta; de outro usuário são
  /// apagadas. Devolve se apagou algo.
  Future<bool> _assumirDono(int usuaId) async {
    final dono = await _pendencias.usuario();
    if (dono == usuaId) return false;

    final capitulos = {...await _anotacoes.capitulos(), ...await _marcas.capitulos()};
    var apagou = false;
    if (dono == null) {
      final chaves = await _pendencias.capitulos()
        ..addAll(capitulos.map(chaveCapitulo));
      await _pendencias.salvarCapitulos(chaves);
      if ((await _anotacoes.tags()).isNotEmpty) await _pendencias.salvarTags(true);
    } else {
      for (final c in capitulos) {
        await _anotacoes.salvarCapitulo(c.versaId, c.livrId, c.capiNumero, const []);
        await _marcas.salvarCapitulo(c.versaId, c.livrId, c.capiNumero, const []);
      }
      await _anotacoes.salvarTags(const []);
      await _pendencias.salvarCapitulos({});
      await _pendencias.salvarTags(false);
      apagou = capitulos.isNotEmpty;
    }
    await _pendencias.salvarUsuario(usuaId);
    return apagou;
  }

  /// Envia os capítulos e as tags pendentes. Devolve falso se a API não aceitou agora (as pendências ficam). Só sai
  /// da fila o que a API gravou; o recusado ([_recusado]) fica pendente e os demais seguem.
  Future<bool> _enviar() async {
    final chaves = await _pendencias.capitulos();
    try {
      for (final chave in chaves.toList()) {
        final c = capituloDaPendencia(chave);
        if (c != null) {
          final result = await _remoto.salvarCapitulo((
            versaId: c.versaId,
            livrId: c.livrId,
            capiNumero: c.capiNumero,
            marcaTexto: _lista(
              MarcaTextoArmazenamentoLocal.codificar(await _marcas.doCapitulo(c.versaId, c.livrId, c.capiNumero)),
            ),
            anotacoes: _lista(
              AnotacaoArmazenamentoLocal.codificar(await _anotacoes.doCapitulo(c.versaId, c.livrId, c.capiNumero)),
            ),
          ));
          if (result case Error(error: final erro)) {
            Log.print('capítulo $chave não enviado: $erro', name: kApp, title: 'Erro sincronização de marcações');
            if (_recusado(erro)) continue;
            return false;
          }
        }
        chaves.remove(chave);
      }
    } finally {
      await _pendencias.salvarCapitulos(chaves);
    }

    if (await _pendencias.tags()) {
      final result = await _remoto.salvarTags(
        _lista(AnotacaoArmazenamentoLocal.codificarTags(await _anotacoes.tags())),
      );
      if (result case Error(error: final erro)) {
        Log.print('tags não enviadas: $erro', name: kApp, title: 'Erro sincronização de marcações');
        if (!_recusado(erro)) return false;
      } else {
        await _pendencias.salvarTags(false);
      }
    }
    return true;
  }

  /// Traz as marcações e as tags da API para os capítulos sem pendência. Devolve se mudou algo no aparelho.
  Future<bool> _receber() async {
    final pendentes = await _pendencias.capitulos();
    var mudou = false;

    if (await _remoto.todas() case Ok(value: final remotas)) {
      final naApi = <String>{};
      for (final r in remotas) {
        final chave = chaveCapitulo((versaId: r.versaId, livrId: r.livrId, capiNumero: r.capiNumero));
        naApi.add(chave);
        if (pendentes.contains(chave)) continue;
        mudou |= await _gravarSeDiferente(
          (versaId: r.versaId, livrId: r.livrId, capiNumero: r.capiNumero),
          MarcaTextoArmazenamentoLocal.decodificar(jsonEncode(r.marcaTexto)),
          AnotacaoArmazenamentoLocal.decodificar(jsonEncode(r.anotacoes)),
        );
      }
      // Capítulos apagados em outro aparelho.
      for (final c in {...await _anotacoes.capitulos(), ...await _marcas.capitulos()}) {
        final chave = chaveCapitulo(c);
        if (naApi.contains(chave) || pendentes.contains(chave)) continue;
        mudou |= await _gravarSeDiferente(c, const [], const []);
      }
    }

    if (!await _pendencias.tags()) {
      if (await _remoto.tags() case Ok(value: final lista)) {
        final remotas = AnotacaoArmazenamentoLocal.decodificarTags(jsonEncode(lista));
        final locais = await _anotacoes.tags();
        if (AnotacaoArmazenamentoLocal.codificarTags(remotas) != AnotacaoArmazenamentoLocal.codificarTags(locais)) {
          await _anotacoes.salvarTags(remotas);
          mudou = true;
        }
      }
    }
    return mudou;
  }

  Future<bool> _gravarSeDiferente(CapituloVersao c, List<MarcaTexto> marcas, List<AnotacaoTrecho> anotacoes) async {
    var mudou = false;
    final marcasLocais = await _marcas.doCapitulo(c.versaId, c.livrId, c.capiNumero);
    if (MarcaTextoArmazenamentoLocal.codificar(marcasLocais) != MarcaTextoArmazenamentoLocal.codificar(marcas)) {
      await _marcas.salvarCapitulo(c.versaId, c.livrId, c.capiNumero, marcas);
      mudou = true;
    }
    final anotacoesLocais = await _anotacoes.doCapitulo(c.versaId, c.livrId, c.capiNumero);
    if (AnotacaoArmazenamentoLocal.codificar(anotacoesLocais) != AnotacaoArmazenamentoLocal.codificar(anotacoes)) {
      await _anotacoes.salvarCapitulo(c.versaId, c.livrId, c.capiNumero, anotacoes);
      mudou = true;
    }
    return mudou;
  }

  /// Dado recusado pela API (400 `dadosInvalidos`): não trava o envio dos outros. Os demais erros, inclusive os 400
  /// de sessão vencida (`tokenInvalido`) e de header (`headerInvalido`), param o envio até a próxima vez.
  static bool _recusado(Exception erro) =>
      erro is HttpServiceException && erro.code == 400 && erro.message == kDadosInvalidos;

  static const kDadosInvalidos = 'dadosInvalidos';

  static List<dynamic> _lista(String json) => jsonDecode(json) as List<dynamic>;

  /// Erros do aparelho ou da API não interrompem a leitura: vão só para o log.
  static Future<void> _protegido(Future<void> Function() operacao) async {
    try {
      await operacao();
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro sincronização de marcações');
    }
  }

  @override
  void dispose() {
    unawaited(_assinatura?.cancel());
    super.dispose();
  }
}

/// [AnotacaoArmazenamento] que grava no aparelho ([local]) e avisa a [sincronizacao] de cada alteração.
class AnotacaoArmazenamentoSincronizado implements AnotacaoArmazenamento {
  AnotacaoArmazenamentoSincronizado({required this.local, required this.sincronizacao});

  final AnotacaoArmazenamento local;
  final MarcacaoSincronizacao sincronizacao;

  @override
  Future<List<AnotacaoTrecho>> doCapitulo(int versaId, int livrId, int capiNumero) =>
      local.doCapitulo(versaId, livrId, capiNumero);

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<AnotacaoTrecho> anotacoes) async {
    await local.salvarCapitulo(versaId, livrId, capiNumero, anotacoes);
    await sincronizacao.capituloAlterado(versaId, livrId, capiNumero);
  }

  @override
  Future<List<TagLeitura>> tags() => local.tags();

  @override
  Future<void> salvarTags(List<TagLeitura> tags) async {
    await local.salvarTags(tags);
    await sincronizacao.tagsAlteradas();
  }

  @override
  Future<List<CapituloVersao>> capitulos() => local.capitulos();
}

/// [MarcaTextoArmazenamento] que grava no aparelho ([local]) e avisa a [sincronizacao] de cada alteração.
class MarcaTextoArmazenamentoSincronizado implements MarcaTextoArmazenamento {
  MarcaTextoArmazenamentoSincronizado({required this.local, required this.sincronizacao});

  final MarcaTextoArmazenamento local;
  final MarcacaoSincronizacao sincronizacao;

  @override
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) =>
      local.doCapitulo(versaId, livrId, capiNumero);

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas) async {
    await local.salvarCapitulo(versaId, livrId, capiNumero, marcas);
    await sincronizacao.capituloAlterado(versaId, livrId, capiNumero);
  }

  @override
  Future<List<CapituloVersao>> capitulos() => local.capitulos();
}
