import 'package:app/config/anotacao_leitura.dart';
import 'package:app/config/marca_texto.dart';
import 'package:app/features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import 'package:app/features/biblia/biblia_leitura/repository/leitura_marcacao_repository.dart';
import 'package:components/components.dart' show HighlightColor;
import 'package:flutter_test/flutter_test.dart';
import 'package:commons/commons.dart' show Result;

import 'offline_fakes.dart';

String _chave(int v, int l, int c) => '$v:$l:$c';

List<CapituloVersao> _capitulosDe(Iterable<String> chaves) => [for (final chave in chaves) ?capituloDaPendencia(chave)];

class _FakeMarcas implements MarcaTextoArmazenamento {
  final salvas = <String, List<MarcaTexto>>{};

  @override
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      salvas[_chave(versaId, livrId, capiNumero)] ?? const [];

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas) async {
    final chave = _chave(versaId, livrId, capiNumero);
    if (marcas.isEmpty) {
      salvas.remove(chave);
    } else {
      salvas[chave] = marcas;
    }
  }

  @override
  Future<List<CapituloVersao>> capitulos() async => _capitulosDe(salvas.keys);
}

class _FakeAnotacoes implements AnotacaoArmazenamento {
  final salvas = <String, List<AnotacaoTrecho>>{};
  List<TagLeitura> tagsSalvas = const [];

  @override
  Future<List<AnotacaoTrecho>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      salvas[_chave(versaId, livrId, capiNumero)] ?? const [];

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<AnotacaoTrecho> anotacoes) async {
    final chave = _chave(versaId, livrId, capiNumero);
    if (anotacoes.isEmpty) {
      salvas.remove(chave);
    } else {
      salvas[chave] = anotacoes;
    }
  }

  @override
  Future<List<CapituloVersao>> capitulos() async => _capitulosDe(salvas.keys);

  @override
  Future<List<TagLeitura>> tags() async => tagsSalvas;

  @override
  Future<void> salvarTags(List<TagLeitura> tags) async => tagsSalvas = tags;
}

class _FakePendencias implements MarcacaoPendencias {
  Set<String> chaves = {};
  bool tagsPendentes = false;
  int? dono;

  @override
  Future<Set<String>> capitulos() async => {...chaves};

  @override
  Future<void> salvarCapitulos(Set<String> chaves) async => this.chaves = {...chaves};

  @override
  Future<bool> tags() async => tagsPendentes;

  @override
  Future<void> salvarTags(bool pendente) async => tagsPendentes = pendente;

  @override
  Future<int?> usuario() async => dono;

  @override
  Future<void> salvarUsuario(int usuaId) async => dono = usuaId;
}

class _FakeApi implements LeituraMarcacaoRepository {
  final enviados = <MarcacaoCapituloRemota>[];
  final tagsEnviadas = <List<dynamic>>[];
  List<MarcacaoCapituloRemota> remotas = [];
  List<dynamic> tagsRemotas = [];
  Exception? erroSalvar;

  @override
  Future<Result<List<MarcacaoCapituloRemota>>> todas() async => Result.ok(remotas);

  @override
  Future<Result<void>> salvarCapitulo(MarcacaoCapituloRemota marcacao) async {
    final erro = erroSalvar;
    if (erro != null) return Result.error(erro);
    enviados.add(marcacao);
    // Como a API: grava o capítulo (ou o apaga, com as duas listas vazias).
    remotas = [
      for (final r in remotas)
        if ((r.versaId, r.livrId, r.capiNumero) != (marcacao.versaId, marcacao.livrId, marcacao.capiNumero)) r,
      if (marcacao.marcaTexto.isNotEmpty || marcacao.anotacoes.isNotEmpty) marcacao,
    ];
    return const Result.ok(null);
  }

  @override
  Future<Result<List<dynamic>>> tags() async => Result.ok(tagsRemotas);

  @override
  Future<Result<void>> salvarTags(List<dynamic> tags) async {
    final erro = erroSalvar;
    if (erro != null) return Result.error(erro);
    tagsEnviadas.add(tags);
    return const Result.ok(null);
  }
}

const MarcaTexto _marca = (versId: 100, inicio: 0, fim: 5, cor: HighlightColor.amarelo);
final AnotacaoTrecho _anotacao = (
  id: 'a1',
  versIdInicio: 100,
  inicio: 0,
  versIdFim: 100,
  fim: 5,
  texto: 'Amém',
  tags: const ['t1'],
  atualizadaEm: DateTime.utc(2026, 12, 8),
);
const TagLeitura _tag = (id: 't1', nome: 'Fé', cor: CorTag.azul);

void main() {
  late _FakeMarcas marcas;
  late _FakeAnotacoes anotacoes;
  late _FakePendencias pendencias;
  late _FakeApi api;
  late FakeConectividade conectividade;
  int? usuario;
  late MarcacaoSincronizacao sincronizacao;

  setUp(() {
    marcas = _FakeMarcas();
    anotacoes = _FakeAnotacoes();
    pendencias = _FakePendencias()..dono = usuaId;
    api = _FakeApi();
    conectividade = FakeConectividade();
    usuario = usuaId;
    sincronizacao = MarcacaoSincronizacao(
      anotacoes: anotacoes,
      marcas: marcas,
      remoto: api,
      conectividade: conectividade,
      pendencias: pendencias,
      usuarioLogado: () => usuario,
    );
  });

  tearDown(() => sincronizacao.dispose());

  group('chaveCapitulo', () {
    test('ida e volta', () {
      expect(chaveCapitulo(joao3Coord), '1:43:3');
      expect(capituloDaPendencia('1:43:3'), joao3Coord);
      expect(capituloDaPendencia('1:43'), isNull);
      expect(capituloDaPendencia('a:b:c'), isNull);
    });
  });

  group('envio', () {
    test('o adapter grava no aparelho e o capítulo vai inteiro para a API', () async {
      final adapter = MarcaTextoArmazenamentoSincronizado(local: marcas, sincronizacao: sincronizacao);
      anotacoes.salvas['1:43:3'] = [_anotacao];

      await adapter.salvarCapitulo(1, 43, 3, const [_marca]);
      await sincronizacao.sincronizar();

      expect(marcas.salvas['1:43:3'], const [_marca]);
      expect(api.enviados, hasLength(1));
      final enviado = api.enviados.single;
      expect((enviado.versaId, enviado.livrId, enviado.capiNumero), (1, 43, 3));
      expect(enviado.marcaTexto, [
        {'v': 100, 'i': 0, 'f': 5, 'c': 'amarelo'},
      ]);
      expect((enviado.anotacoes.single as Map)['t'], 'Amém');
      expect(pendencias.chaves, isEmpty);
    });

    test('capítulo esvaziado vai com as duas listas vazias', () async {
      pendencias.chaves = {'1:43:3'};
      await sincronizacao.sincronizar();
      expect(api.enviados.single.marcaTexto, isEmpty);
      expect(api.enviados.single.anotacoes, isEmpty);
    });

    test('tags alteradas pelo adapter vão para a API', () async {
      final adapter = AnotacaoArmazenamentoSincronizado(local: anotacoes, sincronizacao: sincronizacao);
      await adapter.salvarTags(const [_tag]);
      await sincronizacao.sincronizar();
      expect(api.tagsEnviadas.single, [
        {'id': 't1', 'n': 'Fé', 'c': 'azul'},
      ]);
      expect(pendencias.tagsPendentes, isFalse);
    });

    test('erro de rede mantém a pendência e não recebe', () async {
      pendencias.chaves = {'1:43:3'};
      api.erroSalvar = erroRede();
      api.remotas = [(versaId: 1, livrId: 1, capiNumero: 1, marcaTexto: [], anotacoes: [])];
      await sincronizacao.sincronizar();
      expect(pendencias.chaves, {'1:43:3'});
      expect(sincronizacao.versao, 0);
    });

    test('dado recusado (400 dadosInvalidos) continua pendente e no aparelho, sem ser apagado ao receber', () async {
      anotacoes.salvas['1:43:3'] = [_anotacao];
      pendencias.chaves = {'1:43:3'};
      api.erroSalvar = erroHttp(400);
      await sincronizacao.sincronizar();
      expect(pendencias.chaves, {'1:43:3'});
      expect(anotacoes.salvas['1:43:3'], [_anotacao]);
    });

    test('sessão vencida (400 tokenInvalido) para o envio e mantém a pendência e a anotação', () async {
      anotacoes.salvas['1:43:3'] = [_anotacao];
      pendencias.chaves = {'1:43:3'};
      api.erroSalvar = erroHttp(400, 'tokenInvalido');
      await sincronizacao.sincronizar();
      expect(pendencias.chaves, {'1:43:3'});
      expect(anotacoes.salvas['1:43:3'], [_anotacao]);

      // Com a sessão de volta, a anotação chega à API.
      api.erroSalvar = null;
      await sincronizacao.sincronizar();
      expect(pendencias.chaves, isEmpty);
      expect(api.enviados.single.anotacoes, hasLength(1));
      expect(anotacoes.salvas['1:43:3'], [_anotacao]);
    });

    test('header inválido (400 headerInvalido) também mantém a pendência', () async {
      pendencias.chaves = {'1:43:3'};
      api.erroSalvar = erroHttp(400, 'headerInvalido');
      await sincronizacao.sincronizar();
      expect(pendencias.chaves, {'1:43:3'});
    });

    test('tags recusadas continuam pendentes e não são sobrescritas pela API', () async {
      anotacoes.tagsSalvas = const [_tag];
      pendencias.tagsPendentes = true;
      api.erroSalvar = erroHttp(400);
      api.tagsRemotas = [];
      await sincronizacao.sincronizar();
      expect(pendencias.tagsPendentes, isTrue);
      expect(anotacoes.tagsSalvas, const [_tag]);
    });

    test('sem login ou sem conexão não faz nada', () async {
      pendencias.chaves = {'1:43:3'};
      usuario = null;
      await sincronizacao.sincronizar();
      usuario = usuaId;
      conectividade.online = false;
      await sincronizacao.sincronizar();
      expect(api.enviados, isEmpty);
      expect(pendencias.chaves, {'1:43:3'});
    });
  });

  group('recebimento', () {
    test('marcações da API substituem as do aparelho e avisam os ouvintes', () async {
      var avisos = 0;
      sincronizacao.addListener(() => avisos++);
      api.remotas = [
        (
          versaId: 1,
          livrId: 43,
          capiNumero: 3,
          marcaTexto: [
            {'v': 100, 'i': 0, 'f': 5, 'c': 'amarelo'},
          ],
          anotacoes: [],
        ),
      ];
      api.tagsRemotas = [
        {'id': 't1', 'n': 'Fé', 'c': 'azul'},
      ];

      await sincronizacao.sincronizar();

      expect(marcas.salvas['1:43:3'], const [_marca]);
      expect(anotacoes.tagsSalvas, const [_tag]);
      expect(sincronizacao.versao, 1);
      expect(avisos, 1);

      // Sem mudança na API, nada muda no aparelho.
      await sincronizacao.sincronizar();
      expect(sincronizacao.versao, 1);
    });

    test('capítulo apagado em outro aparelho é apagado aqui', () async {
      marcas.salvas['1:43:3'] = const [_marca];
      await sincronizacao.sincronizar();
      expect(marcas.salvas, isEmpty);
    });

    test('capítulo pendente não é sobrescrito pela API', () async {
      marcas.salvas['1:43:3'] = const [_marca];
      pendencias.chaves = {'1:43:3'};
      api.erroSalvar = erroHttp(500, 'erroGeralApi');
      await sincronizacao.sincronizar();
      expect(marcas.salvas['1:43:3'], const [_marca]);
    });
  });

  group('dono', () {
    test('marcações feitas sem login vão para a conta', () async {
      pendencias.dono = null;
      marcas.salvas['1:43:3'] = const [_marca];
      anotacoes.tagsSalvas = const [_tag];
      await sincronizacao.sincronizar();
      expect(api.enviados.single.capiNumero, 3);
      expect(api.tagsEnviadas, hasLength(1));
      expect(pendencias.dono, usuaId);
    });

    test('marcações de outro usuário são apagadas antes de receber', () async {
      pendencias.dono = 99;
      pendencias.chaves = {'1:43:3'};
      marcas.salvas['1:43:3'] = const [_marca];
      anotacoes.tagsSalvas = const [_tag];
      await sincronizacao.sincronizar();
      expect(api.enviados, isEmpty);
      expect(marcas.salvas, isEmpty);
      expect(anotacoes.tagsSalvas, isEmpty);
      expect(pendencias.dono, usuaId);
      expect(sincronizacao.versao, 1);
    });
  });

  test('iniciar sincroniza quando a conexão volta', () async {
    conectividade.online = false;
    pendencias.chaves = {'1:43:3'};
    sincronizacao.iniciar();
    await sincronizacao.sincronizar();
    expect(api.enviados, isEmpty);

    conectividade.mudar(true);
    await Future<void>.delayed(Duration.zero);
    await sincronizacao.sincronizar();
    expect(api.enviados, hasLength(1));
  });
}
