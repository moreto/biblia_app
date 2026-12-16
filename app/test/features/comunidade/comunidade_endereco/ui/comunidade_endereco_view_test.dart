import 'package:app/data/model/comunidade/comunidade_denominacao_model.dart';
import 'package:app/data/model/comunidade/comunidade_endereco_model.dart';
import 'package:app/data/model/comunidade/comunidade_model.dart';
import 'package:app/data/model/comunidade/comunidade_tipo_model.dart';
import 'package:app/data/model/localidade/estado_model.dart';
import 'package:app/data/model/localidade/pais_model.dart';
import 'package:app/data/model/localidade/municipio_model.dart';
import 'package:app/features/comunidade/comunidade_endereco/repository/comunidade_endereco_repository.dart';
import 'package:app/features/comunidade/comunidade_endereco/ui/comunidade_endereco_view.dart';
import 'package:app/features/comunidade/comunidade_endereco/ui/comunidade_endereco_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import 'package:app/features/comunidade/comunidade/repository/comunidade_repository.dart';
import 'package:app/features/comunidade/comunidade/use_case/comunidade_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

const _matriz = ComunidadeModel(comuId: 1, comuNome: 'Paróquia Matriz', ctipId: 1, cdenId: 1);
const _capela = ComunidadeModel(comuId: 2, comuNome: 'Capela São José');

const _se = ComunidadeEnderecoModel(
  cendId: 10,
  comuId: 1,
  cendCep: '01001000',
  cendLogradouro: 'Praça da Sé',
  cendNumero: '1',
  cendComplemento: 'Sala 2',
  cendBairro: 'Sé',
  muniId: 3550308,
  muniNome: 'São Paulo',
  estaId: 35,
  estaSigla: 'SP',
);

/// Só a listagem de comunidades é usada por esta aba.
class _FakeComunidadeRepository implements ComunidadeRepository {
  _FakeComunidadeRepository(this.comunidades);

  final List<ComunidadeModel> comunidades;

  @override
  Future<Result<List<ComunidadeModel>>> comunidadesDoUsuario(int usuaId) async => Result.ok(comunidades);

  @override
  Future<Result<int>> pedidosPendentes(int comuId) async => const Result.ok(0);

  @override
  Future<Result<List<ComunidadeTipoModel>>> tipos() async => const Result.ok([]);

  @override
  Future<Result<List<ComunidadeDenominacaoModel>>> denominacoes() async => const Result.ok([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Endereços por comunidade em memória; incluir, alterar e excluir mexem neles como a API.
class _FakeComunidadeEnderecoRepository implements ComunidadeEnderecoRepository {
  _FakeComunidadeEnderecoRepository(Map<int, List<ComunidadeEnderecoModel>> porComunidade)
    : porComunidade = {
        for (final e in porComunidade.entries) e.key: [...e.value],
      };

  final Map<int, List<ComunidadeEnderecoModel>> porComunidade;
  final erros = <int, Exception>{};
  final consultas = <int>[];
  final gravados = <(String, ComunidadeEnderecoModel)>[];
  final excluidos = <int>[];
  int chamadasEstados = 0;
  final chamadasMunicipios = <int>[];

  @override
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId) async {
    consultas.add(comuId);
    final erro = erros[comuId];
    return erro != null ? Result.error(erro) : Result.ok(List.of(porComunidade[comuId] ?? const []));
  }

  /// Brasil (preferido, no topo) e Portugal, como a API devolve.
  static const paisesFake = [
    PaisModel(paisId: 76, paisIso2: 'BR', paisNome: 'Brasil', paisSeq: 1),
    PaisModel(paisId: 620, paisIso2: 'PT', paisNome: 'Portugal'),
  ];

  /// Países devolvidos por [paises] (os testes de formato do código postal trocam).
  List<PaisModel> paisesLista = paisesFake;

  /// Países pedidos em [estados], na ordem.
  final estadosDoPais = <int>[];
  int chamadasPaises = 0;

  @override
  Future<Result<List<PaisModel>>> paises() async {
    chamadasPaises++;
    return Result.ok(paisesLista);
  }

  @override
  Future<Result<List<EstadoModel>>> estados(int paisId) async {
    chamadasEstados++;
    estadosDoPais.add(paisId);
    return Result.ok([
      if (paisId == 76) ...const [
        EstadoModel(estaId: 35, estaNome: 'São Paulo', estaSigla: 'SP', paisId: 76),
        EstadoModel(estaId: 33, estaNome: 'Rio de Janeiro', estaSigla: 'RJ', paisId: 76),
      ],
      if (paisId == 620) const EstadoModel(estaId: 1000, estaNome: 'Lisboa', estaSigla: '11', paisId: 620),
    ]);
  }

  @override
  Future<Result<List<MunicipioModel>>> municipios(int estaId) async {
    chamadasMunicipios.add(estaId);
    return Result.ok([
      if (estaId == 35) const MunicipioModel(muniId: 3550308, muniNome: 'São Paulo', estaId: 35),
      if (estaId == 33) const MunicipioModel(muniId: 3304557, muniNome: 'Rio de Janeiro', estaId: 33),
      if (estaId == 1000) const MunicipioModel(muniId: 10000000, muniNome: 'Sintra', estaId: 1000),
    ]);
  }

  @override
  Future<Result<ComunidadeEnderecoModel>> incluir(ComunidadeEnderecoModel endereco) async {
    gravados.add(('incluir', endereco));
    (porComunidade[endereco.comuId] ??= []).add(endereco);
    return Result.ok(endereco);
  }

  @override
  Future<Result<ComunidadeEnderecoModel>> alterar(ComunidadeEnderecoModel endereco) async {
    gravados.add(('alterar', endereco));
    final lista = porComunidade[endereco.comuId]!;
    lista[lista.indexWhere((e) => e.cendId == endereco.cendId)] = endereco;
    return Result.ok(endereco);
  }

  @override
  Future<Result<void>> excluir(int cendId) async {
    excluidos.add(cendId);
    for (final lista in porComunidade.values) {
      lista.removeWhere((e) => e.cendId == cendId);
    }
    return const Result.ok(null);
  }
}

class _TestLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _TestLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale: locale, translations: const []));

  @override
  bool shouldReload(_TestLocalizationsDelegate old) => false;
}

void main() {
  late _FakeComunidadeEnderecoRepository repository;

  setUp(
    () => repository = _FakeComunidadeEnderecoRepository({
      1: [_se],
    }),
  );

  late List<Uri> abertos;
  setUp(() => abertos = []);

  ComunidadeEnderecoUseCase criarUseCase([List<ComunidadeModel> comunidades = const [_matriz, _capela]]) =>
      ComunidadeEnderecoUseCase(
        abrirUrl: (url) async {
          abertos.add(url);
          return true;
        },
        comunidadeEnderecoRepository: repository,
        comunidadeUseCase: ComunidadeUseCase(
          comunidadeRepository: _FakeComunidadeRepository(comunidades),
          usuarioLogado: () => 7,
        ),
      );

  ComunidadeEnderecoViewmodel criar([List<ComunidadeModel> comunidades = const [_matriz, _capela]]) =>
      ComunidadeEnderecoViewmodel(comunidadeEnderecoUseCase: criarUseCase(comunidades));

  Future<void> montar(WidgetTester tester, ComunidadeEnderecoViewmodel viewModel) async {
    viewModel.abrir();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: Scaffold(
          body: ComunidadeEnderecoView(viewModel: viewModel, onEditar: (_) {}, onExcluir: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('modelos', () {
    test('ComunidadeEnderecoModel.fromJson aceita camelCase e snake_case com opcionais nulos', () {
      final camel = ComunidadeEnderecoModel.fromJson({
        'cendId': 1,
        'comuId': 2,
        'cendCep': '01001000',
        'cendLogradouro': 'Rua A',
        'muniId': '3',
        'muniNome': 'Cidade',
        'estaId': 35,
        'estaSigla': 'SP',
      });
      expect((camel.cendId, camel.comuId, camel.muniId, camel.estaId, camel.cendNumero), (1, 2, 3, 35, null));

      final snake = ComunidadeEnderecoModel.fromJson({
        'cend_id': 4,
        'comu_id': 5,
        'cend_cep': '1',
        'cend_logradouro': 'Rua B',
        'cend_bairro': 'Centro',
        'muni_id': 6,
      });
      expect((snake.cendId, snake.cendBairro, snake.estaSigla), (4, 'Centro', null));
    });

    test('ComunidadeEnderecoModel.fromJson aceita cendNumero numérico (coluna integer no banco)', () {
      final endereco = ComunidadeEnderecoModel.fromJson({
        'cendId': 1,
        'comuId': 1,
        'cendCep': '73252200',
        'cendLogradouro': 'Rk',
        'cendNumero': 6,
        'cendComplemento': null,
        'muniId': 5300108,
      });
      expect((endereco.cendNumero, endereco.cendComplemento), ('6', null));
      expect(() => ComunidadeEnderecoModel.fromJson({...endereco.toJson(), 'cendNumero': true}), throwsFormatException);
    });

    test('ComunidadeEnderecoModel.fromJson sem logradouro lança FormatException', () {
      expect(() => ComunidadeEnderecoModel.fromJson({'comuId': 1, 'cendCep': '1', 'muniId': 1}), throwsFormatException);
    });

    test('EstadoModel e MunicipioModel', () {
      final estado = EstadoModel.fromJson({'esta_id': 35, 'esta_nome': 'São Paulo', 'esta_sigla': 'SP'});
      final municipio = MunicipioModel.fromJson({'muniId': 1, 'muniNome': 'Santos', 'estaId': '35'});
      expect((estado.estaId, estado.estaSigla), (35, 'SP'));
      expect((municipio.muniId, municipio.estaId), (1, 35));
    });
  });

  group('ComunidadeEnderecoUseCase', () {
    test('formata as linhas do card e o CEP', () {
      expect(ComunidadeEnderecoUseCase.linhaPrincipal(_se), 'Praça da Sé, 1 - Sala 2');
      expect(ComunidadeEnderecoUseCase.linhaLocal(_se), 'Sé · São Paulo - SP');
      expect(ComunidadeEnderecoUseCase.cepFormatado('01001000'), '01001-000');
      expect(ComunidadeEnderecoUseCase.cepFormatado(' 123 '), '123');

      const minimo = ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '1',
        cendLogradouro: 'Rua A',
        cendNumero: ' ',
        muniId: 1,
      );
      expect(ComunidadeEnderecoUseCase.linhaPrincipal(minimo), 'Rua A');
      expect(ComunidadeEnderecoUseCase.linhaLocal(minimo), isNull);
    });

    test('a selecionada é a pedida, se existir; senão a primeira', () async {
      final useCase = criarUseCase();
      final comunidades = (await useCase.comunidades() as Ok<List<ComunidadeResumo>>).value;

      expect(comunidades.map((c) => c.comunidade.comuId), [2, 1], reason: 'por nome');
      expect(useCase.selecionada(comunidades, 1)?.comunidade.comuId, 1);
      expect(useCase.selecionada(comunidades, 99)?.comunidade.comuId, 2);
      expect(useCase.selecionada(const [], 1), isNull);
    });

    test('404 registroNaoEncontrado nos endereços vira lista vazia; outros erros são repassados', () async {
      repository.erros[2] = HttpServiceException(message: 'registroNaoEncontrado', code: 404);
      expect((await criarUseCase().enderecos(2) as Ok).value, isEmpty);

      final erro = HttpServiceException(message: 'erroGeralApi', code: 500);
      repository.erros[2] = erro;
      expect((await criarUseCase().enderecos(2) as Error).error, same(erro));
    });

    test('países, estados (por país) e municípios ficam em cache', () async {
      final useCase = criarUseCase();
      await useCase.paises();
      await useCase.paises();
      await useCase.estados(76);
      await useCase.estados(76);
      await useCase.estados(620);
      await useCase.municipios(35);
      await useCase.municipios(35);
      await useCase.municipios(33);

      expect(repository.chamadasPaises, 1);
      expect(repository.estadosDoPais, [76, 620]);
      expect(repository.chamadasMunicipios, [35, 33]);
    });

    test('validar exige comunidade, CEP com 8 dígitos, logradouro e município', () {
      final useCase = criarUseCase();
      ComunidadeEnderecoModel endereco({
        int comuId = 1,
        String cep = '01001-000',
        String logradouro = 'Rua',
        int muniId = 1,
      }) => ComunidadeEnderecoModel(comuId: comuId, cendCep: cep, cendLogradouro: logradouro, muniId: muniId);

      expect(useCase.validar(endereco()), isNull);
      expect(useCase.validar(endereco(comuId: 0)), 'comunidadeObrigatoria');
      expect(useCase.validar(endereco(cep: '0100100')), 'cepInvalido');
      expect(useCase.validar(endereco(logradouro: '  ')), 'logradouroObrigatorio');
      expect(useCase.validar(endereco(muniId: 0)), 'municipioObrigatorio');
    });

    test(
      'validar e salvar: fora do Brasil, código postal opcional (letras, dígitos, espaço e hífen, até 12)',
      () async {
        final useCase = criarUseCase();
        ComunidadeEnderecoModel endereco(String cep, {String? pais = 'PT'}) => ComunidadeEnderecoModel(
          comuId: 1,
          cendCep: cep,
          cendLogradouro: 'Rua',
          muniId: 10000000,
          paisId: 620,
          paisIso2: pais,
        );

        expect(useCase.validar(endereco('')), isNull, reason: 'opcional');
        expect(useCase.validar(endereco('1100-148')), isNull);
        expect(useCase.validar(endereco('sw1a 1aa', pais: 'GB')), isNull);
        expect(useCase.validar(endereco('1100#148')), 'codigoPostalInvalido');
        expect(useCase.validar(endereco('1' * 13)), 'codigoPostalInvalido');
        expect(useCase.validar(endereco('', pais: 'BR')), 'cepInvalido', reason: 'no Brasil o CEP é obrigatório');
        expect(useCase.validar(endereco('', pais: null)), 'cepInvalido', reason: 'sem país, a regra do Brasil');

        await useCase.salvar(endereco(' sw1a 1aa ', pais: 'GB'));
        final gravado = repository.gravados.single.$2;
        expect((gravado.cendCep, gravado.paisIso2), ('SW1A 1AA', 'GB'), reason: 'maiúsculas, sem só dígitos');
      },
    );

    test('fora do Brasil: país na linha do local, código postal sem formatar e o país no mapa', () {
      const lisboa = ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '1100-148',
        cendLogradouro: 'Rua Augusta',
        cendNumero: '10',
        muniId: 10000000,
        muniNome: 'Sintra',
        estaSigla: '11',
        estaNome: 'Lisboa',
        paisIso2: 'PT',
        paisNome: 'Portugal',
      );
      expect(ComunidadeEnderecoUseCase.linhaLocal(lisboa), 'Sintra - Lisboa · Portugal', reason: 'estado pelo nome');
      expect(ComunidadeEnderecoUseCase.cepExibicao(lisboa), '1100-148');
      expect(ComunidadeEnderecoUseCase.rotuloCep('PT'), 'codigoPostal');
      expect(ComunidadeEnderecoUseCase.rotuloCep('BR'), 'cep');
      const estado = EstadoModel(estaId: 1000, estaNome: 'Lisboa', estaSigla: '11', paisId: 620);
      expect(ComunidadeEnderecoUseCase.rotuloEstado(estado, brasil: false), 'Lisboa');
      const estadoSp = EstadoModel(estaId: 35, estaNome: 'São Paulo', estaSigla: 'SP', paisId: 76);
      expect(ComunidadeEnderecoUseCase.rotuloEstado(estadoSp, brasil: true), 'SP · São Paulo');
      expect(
        ComunidadeEnderecoUseCase.uriMapa(lisboa)!.queryParameters['query'],
        'Rua Augusta, 10, Sintra - Lisboa, Portugal, 1100-148',
      );
      const semCodigo = ComunidadeEnderecoModel(comuId: 1, cendCep: '', cendLogradouro: 'R', muniId: 1, paisIso2: 'PT');
      expect(ComunidadeEnderecoUseCase.cepExibicao(semCodigo), isNull);
      // no Brasil, o nome do país no idioma do app vai para o mapa
      const sp = ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '',
        cendLogradouro: 'R',
        muniId: 1,
        paisIso2: 'BR',
        paisNome: 'Brazil',
      );
      expect(ComunidadeEnderecoUseCase.uriMapa(sp)!.queryParameters['query'], 'R, Brazil');
    });

    test('validar: número em texto (até 20) e tamanhos das colunas', () {
      final useCase = criarUseCase();
      ComunidadeEnderecoModel endereco({
        String? numero,
        String logradouro = 'Rua',
        String? bairro,
        String? cidade,
        String? estado,
      }) => ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '01001000',
        cendLogradouro: logradouro,
        cendNumero: numero,
        cendBairro: bairro,
        muniId: cidade == null ? 1 : null,
        cendCidade: cidade,
        cendEstado: estado,
      );

      for (final numero in [' 10 ', '  ', 'S/N', '123-A', 'Km 12', '3-2-1', '1' * 20]) {
        expect(useCase.validar(endereco(numero: numero)), isNull, reason: numero);
      }
      expect(useCase.validar(endereco(numero: '1' * 21)), 'numeroInvalido');
      expect(useCase.validar(endereco(logradouro: 'a' * 257)), 'dadosInvalidos');
      expect(useCase.validar(endereco(bairro: 'b' * 101)), 'dadosInvalidos');
      expect(useCase.validar(endereco(bairro: 'b' * 100)), isNull);
      expect(useCase.validar(endereco(cidade: 'c' * 151)), 'dadosInvalidos');
      expect(useCase.validar(endereco(cidade: 'c', estado: 'e' * 101)), 'dadosInvalidos');
    });

    test('validar: cidade da lista ou digitada', () {
      final useCase = criarUseCase();
      ComunidadeEnderecoModel endereco({int? muniId, String? cidade}) => ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '01001000',
        cendLogradouro: 'Rua',
        muniId: muniId,
        cendCidade: cidade,
      );

      expect(useCase.validar(endereco(muniId: 1)), isNull);
      expect(useCase.validar(endereco(cidade: 'Vila Nova')), isNull, reason: 'cidade fora da lista');
      expect(useCase.validar(endereco()), 'municipioObrigatorio');
      expect(useCase.validar(endereco(cidade: '  ')), 'municipioObrigatorio');
    });

    test('validar: código postal no formato e na obrigatoriedade do país (lista de países)', () async {
      repository.paisesLista = const [
        PaisModel(paisId: 76, paisIso2: 'BR', paisNome: 'Brasil', cepRegex: r'\d{5}-?\d{3}', cepObrigatorio: true),
        PaisModel(
          paisId: 840,
          paisIso2: 'US',
          paisNome: 'EUA',
          cepRegex: r'(\d{5})(?:[ \-](\d{4}))?',
          cepObrigatorio: true,
        ),
        PaisModel(paisId: 826, paisIso2: 'GB', paisNome: 'Reino Unido', cepRegex: r'[A-Z]{1,2}\d[A-Z\d]? ?\d[A-Z]{2}'),
        PaisModel(paisId: 784, paisIso2: 'AE', paisNome: 'Emirados'),
      ];
      final useCase = criarUseCase();
      await useCase.paises();
      ComunidadeEnderecoModel endereco(int paisId, String iso2, String cep) => ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: cep,
        cendLogradouro: 'Rua',
        cendCidade: 'Cidade',
        paisId: paisId,
        paisIso2: iso2,
      );

      expect(useCase.validar(endereco(840, 'US', '')), 'codigoPostalObrigatorio');
      expect(useCase.validar(endereco(840, 'US', '45501-1234')), isNull);
      expect(useCase.validar(endereco(840, 'US', '4550')), 'codigoPostalInvalido');
      expect(useCase.validar(endereco(826, 'GB', '')), isNull, reason: 'opcional no Reino Unido');
      expect(useCase.validar(endereco(826, 'GB', 'sw1a 1aa')), isNull, reason: 'sem diferenciar maiúsculas');
      expect(useCase.validar(endereco(826, 'GB', '12345')), 'codigoPostalInvalido');
      expect(useCase.validar(endereco(784, 'AE', 'AB-12')), isNull, reason: 'sem formato: regra geral');
      expect(useCase.validar(endereco(784, 'AE', '12/34')), 'codigoPostalInvalido');
      expect(useCase.validar(endereco(76, 'BR', '0100100')), 'cepInvalido');
    });

    test('codigoPostalValido: formato inválido no Dart usa a regra geral', () {
      expect(ComunidadeEnderecoUseCase.codigoPostalValido('AB 12', '(['), isTrue);
      expect(ComunidadeEnderecoUseCase.codigoPostalValido('AB/12', '(['), isFalse);
    });

    test('salvar: cidade da lista descarta cidade e estado digitados; digitada vai com o país e o estado', () async {
      final useCase = criarUseCase();
      await useCase.salvar(
        const ComunidadeEnderecoModel(
          comuId: 1,
          cendCep: '01001000',
          cendLogradouro: 'Rua',
          muniId: 3550308,
          estaId: 35,
          cendCidade: 'X',
          cendEstado: 'Y',
          paisId: 76,
        ),
      );
      await useCase.salvar(
        const ComunidadeEnderecoModel(
          comuId: 1,
          cendCep: 'ab-1',
          cendLogradouro: 'Main St',
          cendNumero: ' 742-B ',
          cendCidade: ' Springfield ',
          cendEstado: ' Ohio ',
          paisId: 840,
          paisIso2: 'US',
          cendLatitude: 39.9,
          cendLongitude: -83.8,
        ),
      );

      final daLista = repository.gravados[0].$2;
      expect((daLista.muniId, daLista.estaId, daLista.cendCidade, daLista.cendEstado), (3550308, 35, null, null));
      final digitada = repository.gravados[1].$2;
      expect(
        (digitada.muniId, digitada.cendCidade, digitada.cendEstado, digitada.cendNumero, digitada.cendCep),
        (null, 'Springfield', 'Ohio', '742-B', 'AB-1'),
      );
      expect(digitada.toJson(), containsPair('paisId', 840));
      expect((digitada.cendLatitude, digitada.cendLongitude), (39.9, -83.8));
      expect(digitada.toJson().containsKey('muniId'), isTrue);
    });

    test('cidade e estado digitados aparecem na linha do local; coordenadas abrem o mapa no ponto', () {
      const endereco = ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '',
        cendLogradouro: 'Main St',
        cendCidade: 'Springfield',
        cendEstado: 'Ohio',
        paisIso2: 'US',
        paisNome: 'EUA',
        cendLatitude: 39.92,
        cendLongitude: -83.81,
      );
      expect(ComunidadeEnderecoUseCase.linhaLocal(endereco), 'Springfield - Ohio · EUA');
      expect(ComunidadeEnderecoUseCase.uriMapa(endereco)!.queryParameters['query'], '39.92,-83.81');
      const estadoDigitadoNoBrasil = ComunidadeEnderecoModel(
        comuId: 1,
        cendCep: '',
        cendLogradouro: 'R',
        cendCidade: 'Vila',
        cendEstado: 'Bahia',
        paisIso2: 'BR',
      );
      expect(ComunidadeEnderecoUseCase.linhaLocal(estadoDigitadoNoBrasil), 'Vila - Bahia');
    });

    test('fromJson: muniId nulo, cidade em texto e coordenadas (numeric chega como texto)', () {
      final endereco = ComunidadeEnderecoModel.fromJson({
        'cendId': 1,
        'comuId': 2,
        'cendLogradouro': 'Main St',
        'cendNumero': 'S/N',
        'muniId': null,
        'cendCidade': 'Springfield',
        'cendLatitude': '39.920000',
        'cendLongitude': -83.81,
      });
      expect(
        (endereco.muniId, endereco.cendCidade, endereco.cendNumero, endereco.cendLatitude, endereco.cendLongitude),
        (null, 'Springfield', 'S/N', 39.92, -83.81),
      );
      final pais = PaisModel.fromJson({
        'paisId': '840',
        'paisIso2': 'US',
        'paisNome': 'EUA',
        'paisCepRegex': r'\d{5}',
        'paisCepObrigatorio': true,
      });
      expect((pais.cepRegex, pais.cepObrigatorio), (r'\d{5}', true));
      expect(PaisModel.fromJson({'paisId': 76, 'paisIso2': 'BR', 'paisNome': 'Brasil'}).cepObrigatorio, isFalse);
    });

    test(
      'salvar normaliza (CEP só com dígitos, textos sem espaços, opcionais em branco nulos) e escolhe POST/PUT',
      () async {
        final useCase = criarUseCase();
        await useCase.salvar(
          const ComunidadeEnderecoModel(
            comuId: 2,
            cendCep: '01001-000',
            cendLogradouro: '  Rua Nova ',
            cendNumero: ' 10 ',
            cendComplemento: '  ',
            muniId: 3550308,
          ),
        );
        await useCase.salvar(_se);

        final (acao, incluido) = repository.gravados.first;
        expect(acao, 'incluir');
        expect(
          (incluido.cendCep, incluido.cendLogradouro, incluido.cendNumero, incluido.cendComplemento),
          ('01001000', 'Rua Nova', '10', null),
        );
        expect(repository.gravados.last.$1, 'alterar');
      },
    );

    test('salvar inválido não chama a API', () async {
      final result = await criarUseCase().salvar(
        const ComunidadeEnderecoModel(comuId: 1, cendCep: '1', cendLogradouro: 'Rua', muniId: 1),
      );
      expect(((result as Error).error as HandledException).message, 'cepInvalido');
      expect(repository.gravados, isEmpty);
    });
  });

  group('ComunidadeEnderecoViewmodel', () {
    test('só carrega ao abrir: comunidades e endereços da primeira; de novo depois de invalidar', () async {
      final viewModel = criar();
      await pumpEventQueue();
      expect(repository.consultas, isEmpty);

      viewModel.abrir();
      await pumpEventQueue();
      expect(viewModel.selecionada?.comunidade.comuId, 2);
      expect(viewModel.enderecos, isEmpty);
      expect(repository.consultas, [2], reason: 'só a selecionada');

      viewModel.abrir();
      await pumpEventQueue();
      expect(repository.consultas, [2]);

      viewModel.invalidar();
      viewModel.abrir();
      await pumpEventQueue();
      expect(repository.consultas, [2, 2]);
    });

    test('selecionar antes de carregar vale no carregamento; depois troca na hora', () async {
      final viewModel = criar();
      viewModel.selecionar(1);
      viewModel.abrir();
      await pumpEventQueue();
      expect(viewModel.selecionada?.comunidade.comuId, 1);
      expect(viewModel.enderecos.single.cendId, 10);

      viewModel.selecionar(2);
      await pumpEventQueue();
      expect(viewModel.selecionada?.comunidade.comuId, 2);
      expect(viewModel.enderecos, isEmpty);
    });

    test('salvar e excluir recarregam os endereços da selecionada', () async {
      final viewModel = criar();
      viewModel.selecionar(1);
      viewModel.abrir();
      await pumpEventQueue();

      await viewModel.salvarCommand.execute(
        const ComunidadeEnderecoModel(comuId: 1, cendCep: '20000000', cendLogradouro: 'Rua B', muniId: 1),
      );
      expect(viewModel.enderecos, hasLength(2));

      await viewModel.excluirCommand.execute(_se);
      expect(viewModel.enderecos.single.cendLogradouro, 'Rua B');
    });

    test('erro na troca de comunidade mantém a seleção e a lista anteriores', () async {
      final viewModel = criar();
      viewModel.selecionar(1);
      viewModel.abrir();
      await pumpEventQueue();
      repository.erros[2] = HttpServiceException(message: 'erroGeralApi', code: 500);
      await viewModel.selecionarCommand.execute(2);

      expect(viewModel.selecionarCommand.error, isTrue);
      expect(viewModel.selecionada?.comunidade.comuId, 1);
      expect(viewModel.enderecos, hasLength(1));
    });
  });

  group('mapa', () {
    test('uriMapa busca endereço, bairro, município, CEP e país', () {
      final uri = ComunidadeEnderecoUseCase.uriMapa(_se)!;
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/search/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], 'Praça da Sé, 1 - Sala 2, Sé, São Paulo - SP, 01001-000, Brasil');
    });

    test('uriMapa: sem logradouro não abre; sem CEP fica sem ele', () {
      const vazio = ComunidadeEnderecoModel(comuId: 1, cendCep: '', cendLogradouro: '  ', muniId: 1);
      expect(ComunidadeEnderecoUseCase.uriMapa(vazio), isNull);
      const semCep = ComunidadeEnderecoModel(comuId: 1, cendCep: '', cendLogradouro: 'Rua A', muniId: 1);
      expect(ComunidadeEnderecoUseCase.uriMapa(semCep)!.queryParameters['query'], 'Rua A, Brasil');
    });

    test('abrirMapa: erro naoFoiPossivelAbrirLink quando não abre', () async {
      final useCase = ComunidadeEnderecoUseCase(
        comunidadeEnderecoRepository: repository,
        comunidadeUseCase: ComunidadeUseCase(
          comunidadeRepository: _FakeComunidadeRepository(const [_matriz]),
          usuarioLogado: () => 7,
        ),
        abrirUrl: (_) async => false,
      );
      final result = await useCase.abrirMapa(_se);
      expect(result, isA<Error<void>>());
      expect(((result as Error<void>).error as HandledException).message, 'naoFoiPossivelAbrirLink');
    });
  });

  group('ComunidadeEnderecoView', () {
    testWidgets('o botão de mapa do card abre o endereço no mapa', (tester) async {
      await montar(tester, criar()..selecionar(1));

      await tester.tap(find.byKey(const ValueKey('enderecoMapa10')));
      await tester.pumpAndSettle();
      expect(abertos.single.queryParameters['query'], startsWith('Praça da Sé, 1 - Sala 2'));
    });

    testWidgets('mostra a comunidade selecionada e os endereços dela', (tester) async {
      final viewModel = criar()..selecionar(1);
      await montar(tester, viewModel);

      expect(find.text('Paróquia Matriz'), findsOneWidget);
      expect(find.text('Praça da Sé, 1 - Sala 2'), findsOneWidget);
      expect(find.text('Sé · São Paulo - SP'), findsOneWidget);
      expect(find.text('cep 01001-000'), findsOneWidget);
    });

    testWidgets('trocar a comunidade no topo mostra os endereços dela', (tester) async {
      await montar(tester, criar()..selecionar(1));

      await tester.tap(find.text('Paróquia Matriz'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Capela São José').last);
      await tester.pumpAndSettle();

      expect(find.text('nenhumEnderecoCadastrado'), findsOneWidget);
      expect(find.text('Praça da Sé, 1 - Sala 2'), findsNothing);
    });

    testWidgets('sem comunidades mostra nenhumaComunidadeCadastrada', (tester) async {
      await montar(tester, criar(const []));
      expect(find.text('nenhumaComunidadeCadastrada'), findsOneWidget);
    });

    testWidgets('falha no primeiro carregamento mostra a mensagem e tenta novamente', (tester) async {
      repository.erros[1] = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar()..selecionar(1));
      expect(find.text('erroGeralApi'), findsOneWidget);

      repository.erros.clear();
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('Praça da Sé, 1 - Sala 2'), findsOneWidget);
    });
  });
}
