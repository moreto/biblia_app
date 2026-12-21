import 'package:app/config/campo_lista.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/data/model/comunidade/comunidade_contato_model.dart';
import 'package:app/data/model/comunidade/comunidade_denominacao_model.dart';
import 'package:app/data/model/comunidade/comunidade_model.dart';
import 'package:app/data/model/comunidade/comunidade_tipo_model.dart';
import 'package:app/data/model/comunidade/comunidade_solicitacao_model.dart';
import 'package:app/data/model/comunidade/comunidade_usuario_model.dart';
import 'package:app/data/model/usuario/usuario_resumo_model.dart';
import 'package:app/data/model/localidade/estado_model.dart';
import 'package:app/data/model/localidade/pais_model.dart';
import 'package:app/data/model/localidade/municipio_model.dart';
import 'package:app/data/model/comunidade/comunidade_endereco_model.dart';
import 'package:app/features/comunidade/comunidade_contato/repository/comunidade_contato_repository.dart';
import 'package:app/features/comunidade/comunidade_contato/ui/comunidade_contato_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_contato/use_case/comunidade_contato_usecase.dart';
import 'package:app/data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import 'package:app/data/model/comunidade/comunidade_humanograma_model.dart';
import 'package:app/features/comunidade/comunidade_endereco/repository/comunidade_endereco_repository.dart';
import 'package:app/features/comunidade/comunidade_humanograma/repository/comunidade_humanograma_repository.dart';
import 'package:app/features/comunidade/comunidade_humanograma/ui/comunidade_humanograma_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_humanograma/ui/widgets/comunidade_humanograma_form_dialog.dart';
import 'package:app/features/comunidade/comunidade_humanograma/use_case/comunidade_humanograma_usecase.dart';
import 'package:app/features/comunidade/comunidade_endereco/ui/comunidade_endereco_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import 'package:app/features/comunidade/comunidade_usuario/repository/comunidade_usuario_repository.dart';
import 'package:app/features/comunidade/comunidade_usuario/ui/comunidade_usuario_view.dart';
import 'package:app/features/comunidade/comunidade_usuario/ui/comunidade_usuario_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_usuario/use_case/comunidade_usuario_usecase.dart';
import 'package:app/features/comunidade/comunidade/repository/comunidade_repository.dart';
import 'package:app/features/comunidade/comunidade/ui/comunidade_selecao.dart';
import 'package:app/features/comunidade/comunidade/ui/comunidade_view.dart';
import 'package:app/features/comunidade/comunidade/ui/comunidade_viewmodel.dart';
import 'package:app/features/comunidade/comunidade/use_case/comunidade_usecase.dart';
import 'package:app/config/agenda_dispositivo.dart';
import 'package:app/config/compartilhamento.dart';
import 'package:app/data/model/comunidade/comunidade_evento_model.dart';
import 'package:app/features/comunidade/comunidade_evento/repository/comunidade_evento_repository.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/comunidade_evento_aba_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/comunidade_evento_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_evento/use_case/comunidade_evento_usecase.dart';
import 'package:app/data/model/comunidade/comunidade_imagem_model.dart';
import 'package:app/features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository.dart';
import 'package:app/features/comunidade/comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_imagem/use_case/comunidade_imagem_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show DialogBottomSheetMainBody;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

const _usuario = 7;

/// Usuário logado oferecido como "Eu mesmo" no formulário da liderança.
const _eu = UsuarioResumoModel(usuaId: 99, udetNome: 'Eu Teste', udetUsuario: 'eu');

const _matriz = ComunidadeModel(comuId: 1, comuNome: 'Paróquia Matriz', ctipId: 1, cdenId: 2, usuaId: _usuario);
const _capela = ComunidadeModel(comuId: 2, comuNome: 'capela São José', ctipId: 9, usuaId: _usuario);
const _grupo = ComunidadeModel(comuId: 3, comuNome: 'Grupo de Oração', usuaId: _usuario);

/// Agenda em memória: um evento por comunidade, com o nome dela no título; guarda as comunidades listadas.
class _FakeEventoRepository implements ComunidadeEventoRepository {
  final listadas = <int>[];

  @override
  Future<Result<EventosComunidadeModel>> listar(int comuId, {DateTime? de, DateTime? ate}) async {
    listadas.add(comuId);
    final inicio = DateTime.now().add(const Duration(days: 3)).toUtc().toIso8601String();
    return Result.ok(
      EventosComunidadeModel(
        gerencia: true,
        participa: true,
        eventos: [
          EventoOcorrenciaModel.fromJson({
            'ceveId': comuId,
            'comuId': comuId,
            'ceveTitulo': 'Evento da $comuId',
            'ceveInicio': inicio,
            'ocorrencia': inicio,
            'inicio': inicio,
          }),
        ],
      ),
    );
  }

  @override
  Future<Result<EventoResumoModel>> resumo(int comuId) async => const Result.ok(EventoResumoModel());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Comunidades sem imagens, que o usuário pode alterar.
class _FakeImagemRepository implements ComunidadeImagemRepository {
  @override
  Future<Result<ComunidadeImagensModel>> listar(int comuId) async =>
      const Result.ok(ComunidadeImagensModel(gerencia: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAgenda implements AgendaDispositivo {
  @override
  Future<Set<int>> lembretes() async => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCompartilhamento implements Compartilhamento {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Banco em memória: a lista começa com [comunidades]; incluir, alterar e excluir mexem nela como a API.
/// [respostasLista], se preenchida, substitui em ordem as respostas da listagem.
class _FakeComunidadeRepository implements ComunidadeRepository {
  _FakeComunidadeRepository([List<ComunidadeModel> comunidades = const []]) : comunidades = [...comunidades];

  final List<ComunidadeModel> comunidades;
  final respostasLista = <Result<List<ComunidadeModel>>>[];
  final usuarios = <int>[];
  final gravados = <(String, ComunidadeModel)>[];

  /// Pedidos para entrar por comunidade.
  final pedidos = <int, int>{};

  @override
  Future<Result<int>> pedidosPendentes(int comuId) async => Result.ok(pedidos[comuId] ?? 0);
  final excluidos = <int>[];
  Exception? erroTipos;
  Exception? erroDenominacoes;
  Exception? erroGravar;
  int _proximoId = 100;

  @override
  Future<Result<List<ComunidadeModel>>> comunidadesDoUsuario(int usuaId) async {
    usuarios.add(usuaId);
    if (respostasLista.isNotEmpty) return respostasLista.removeAt(0);
    return Result.ok(List.of(comunidades));
  }

  @override
  Future<Result<List<ComunidadeTipoModel>>> tipos() async => erroTipos != null
      ? Result.error(erroTipos!)
      : const Result.ok([
          ComunidadeTipoModel(ctipId: 1, ctipNome: 'Paróquia', ctipIcone: 'home-group'),
          ComunidadeTipoModel(ctipId: 2, ctipNome: 'Capela', ctipIcone: 'cathedral'),
        ]);

  @override
  Future<Result<List<ComunidadeDenominacaoModel>>> denominacoes() async => erroDenominacoes != null
      ? Result.error(erroDenominacoes!)
      : const Result.ok([ComunidadeDenominacaoModel(cdenId: 2, cdenNome: 'Católica')]);

  @override
  Future<Result<ComunidadeModel>> incluir(ComunidadeModel comunidade) async {
    gravados.add(('incluir', comunidade));
    if (erroGravar != null) return Result.error(erroGravar!);
    final gravada = ComunidadeModel(
      comuId: _proximoId++,
      comuNome: comunidade.comuNome,
      ctipId: comunidade.ctipId,
      cdenId: comunidade.cdenId,
      usuaId: _usuario,
    );
    comunidades.add(gravada);
    return Result.ok(gravada);
  }

  @override
  Future<Result<ComunidadeModel>> alterar(ComunidadeModel comunidade) async {
    gravados.add(('alterar', comunidade));
    if (erroGravar != null) return Result.error(erroGravar!);
    final indice = comunidades.indexWhere((c) => c.comuId == comunidade.comuId);
    comunidades[indice] = comunidade;
    return Result.ok(comunidade);
  }

  @override
  Future<Result<void>> excluir(int comuId) async {
    excluidos.add(comuId);
    comunidades.removeWhere((c) => c.comuId == comuId);
    return const Result.ok(null);
  }
}

/// Endereços em memória: só "Paróquia Matriz" (comuId 1) começa com um; incluir e excluir mexem na lista.
class _FakeComunidadeEnderecoRepository implements ComunidadeEnderecoRepository {
  final consultas = <int>[];
  final gravados = <ComunidadeEnderecoModel>[];
  final excluidos = <int>[];
  final porComunidade = <int, List<ComunidadeEnderecoModel>>{
    1: [
      const ComunidadeEnderecoModel(
        cendId: 1,
        comuId: 1,
        cendCep: '01001000',
        cendLogradouro: 'Praça da Sé',
        cendNumero: '1',
        muniId: 3550308,
        muniNome: 'São Paulo',
        estaId: 35,
        estaSigla: 'SP',
      ),
    ],
  };

  @override
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId) async {
    consultas.add(comuId);
    return Result.ok(List.of(porComunidade[comuId] ?? const []));
  }

  /// Países pedidos em [estados], na ordem.
  final estadosDoPais = <int>[];

  @override
  Future<Result<List<PaisModel>>> paises() async => const Result.ok([
    PaisModel(paisId: 76, paisIso2: 'BR', paisNome: 'Brasil', paisSeq: 1),
    PaisModel(paisId: 620, paisIso2: 'PT', paisNome: 'Portugal'),
  ]);

  @override
  Future<Result<List<EstadoModel>>> estados(int paisId) async {
    estadosDoPais.add(paisId);
    return Result.ok([
      if (paisId == 76) const EstadoModel(estaId: 35, estaNome: 'São Paulo', estaSigla: 'SP', paisId: 76),
      if (paisId == 620) const EstadoModel(estaId: 1000, estaNome: 'Lisboa', estaSigla: '11', paisId: 620),
    ]);
  }

  @override
  Future<Result<List<MunicipioModel>>> municipios(int estaId) async => Result.ok([
    if (estaId == 35) const MunicipioModel(muniId: 3550308, muniNome: 'São Paulo', estaId: 35),
    if (estaId == 1000) const MunicipioModel(muniId: 10000000, muniNome: 'Sintra', estaId: 1000),
  ]);

  @override
  Future<Result<ComunidadeEnderecoModel>> incluir(ComunidadeEnderecoModel endereco) async {
    gravados.add(endereco);
    final gravado = ComunidadeEnderecoModel(
      cendId: 50,
      comuId: endereco.comuId,
      cendCep: endereco.cendCep,
      cendLogradouro: endereco.cendLogradouro,
      muniId: endereco.muniId,
    );
    (porComunidade[endereco.comuId] ??= []).add(gravado);
    return Result.ok(gravado);
  }

  @override
  Future<Result<ComunidadeEnderecoModel>> alterar(ComunidadeEnderecoModel endereco) async {
    gravados.add(endereco);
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

/// Contatos por comunidade em memória (comunidade 1 já tem um).
class _FakeComunidadeContatoRepository implements ComunidadeContatoRepository {
  final consultas = <int>[];
  final gravados = <ComunidadeContatoModel>[];
  final excluidos = <int>[];
  final porComunidade = <int, List<ComunidadeContatoModel>>{
    1: [const ComunidadeContatoModel(cconId: 1, comuId: 1, cconEmail: 'secretaria@matriz.org')],
  };

  @override
  Future<Result<List<ComunidadeContatoModel>>> contatos(int comuId) async {
    consultas.add(comuId);
    return Result.ok(List.of(porComunidade[comuId] ?? const []));
  }

  @override
  Future<Result<ComunidadeContatoModel>> incluir(ComunidadeContatoModel contato) async {
    gravados.add(contato);
    final gravado = ComunidadeContatoModel.comCampos(
      cconId: 60,
      comuId: contato.comuId,
      campos: {for (final chave in ComunidadeContatoModel.chaves) chave: contato.campo(chave)},
    );
    (porComunidade[contato.comuId] ??= []).add(gravado);
    return Result.ok(gravado);
  }

  @override
  Future<Result<ComunidadeContatoModel>> alterar(ComunidadeContatoModel contato) async {
    gravados.add(contato);
    return Result.ok(contato);
  }

  @override
  Future<Result<void>> excluir(int cconId) async {
    excluidos.add(cconId);
    for (final lista in porComunidade.values) {
      lista.removeWhere((c) => c.cconId == cconId);
    }
    return const Result.ok(null);
  }
}

/// Liderança por comunidade em memória (comunidade 1 já tem o Padre João); a consulta devolve o nome do usuário e o
/// do cargo, como o DTO da API, e a gravação não (como o POST/PUT). A busca de usuários procura em [usuariosApp].
class _FakeComunidadeHumanogramaRepository implements ComunidadeHumanogramaRepository {
  static const usuariosApp = [
    UsuarioResumoModel(usuaId: 10, udetNome: 'Padre João', udetUsuario: 'pjoao'),
    UsuarioResumoModel(usuaId: 11, udetNome: 'Maria Clara', udetUsuario: 'mclara'),
    UsuarioResumoModel(usuaId: 12, udetNome: 'Mário', udetUsuario: 'mario'),
  ];

  static const cargosPadrao = [
    ComunidadeHumanogramaCargoModel(chcaId: 2, chcaCargo: 'Pároco'),
    ComunidadeHumanogramaCargoModel(chcaId: 1, chcaCargo: 'diácono'),
  ];

  /// Catálogo devolvido por [cargos] (troque no teste).
  List<ComunidadeHumanogramaCargoModel> cargosCatalogo = cargosPadrao;

  final consultas = <int>[];
  final gravados = <(String, ComunidadeHumanogramaModel)>[];
  final excluidos = <int>[];
  final buscas = <String>[];
  int consultasCargos = 0;
  Exception? erroCargos;
  int _proximo = 70;
  final porComunidade = <int, List<ComunidadeHumanogramaModel>>{
    1: [const ComunidadeHumanogramaModel(chumId: 5, comuId: 1, usuaId: 10, chcaId: 2)],
  };

  UsuarioResumoModel? _usuario(int usuaId) => usuariosApp.where((u) => u.usuaId == usuaId).firstOrNull;

  String? _cargo(int? chcaId) => cargosCatalogo.where((c) => c.chcaId == chcaId).firstOrNull?.chcaCargo;

  @override
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) async {
    consultas.add(comuId);
    return Result.ok([
      for (final p in porComunidade[comuId] ?? const <ComunidadeHumanogramaModel>[])
        ComunidadeHumanogramaModel(
          chumId: p.chumId,
          comuId: p.comuId,
          comuParentId: p.comuParentId,
          usuaId: p.usuaId,
          udetNome: _usuario(p.usuaId)?.udetNome,
          udetUsuario: _usuario(p.usuaId)?.udetUsuario,
          chcaId: p.chcaId,
          chcaCargo: _cargo(p.chcaId),
        ),
    ]);
  }

  @override
  Future<Result<List<ComunidadeHumanogramaCargoModel>>> cargos() async {
    consultasCargos++;
    final erro = erroCargos;
    return erro != null ? Result.error(erro) : Result.ok(cargosCatalogo);
  }

  @override
  Future<Result<ComunidadeHumanogramaModel>> incluir(ComunidadeHumanogramaModel pessoa) async {
    gravados.add(('incluir', pessoa));
    final gravada = ComunidadeHumanogramaModel(
      chumId: _proximo++,
      comuId: pessoa.comuId,
      comuParentId: pessoa.comuParentId,
      usuaId: pessoa.usuaId,
      chcaId: pessoa.chcaId,
    );
    (porComunidade[pessoa.comuId] ??= []).add(gravada);
    return Result.ok(gravada);
  }

  @override
  Future<Result<ComunidadeHumanogramaModel>> alterar(ComunidadeHumanogramaModel pessoa) async {
    gravados.add(('alterar', pessoa));
    final lista = porComunidade[pessoa.comuId] ?? [];
    final i = lista.indexWhere((p) => p.chumId == pessoa.chumId);
    if (i >= 0) lista[i] = pessoa;
    return Result.ok(pessoa);
  }

  @override
  Future<Result<List<UsuarioResumoModel>>> buscarUsuarios(String texto) async {
    buscas.add(texto);
    final termo = texto.toLowerCase();
    return Result.ok([
      for (final u in usuariosApp)
        if ('${u.udetNome} ${u.udetUsuario}'.toLowerCase().contains(termo)) u,
    ]);
  }

  @override
  Future<Result<void>> excluir(int chumId) async {
    excluidos.add(chumId);
    for (final lista in porComunidade.values) {
      lista.removeWhere((p) => p.chumId == chumId);
    }
    return const Result.ok(null);
  }
}

/// Usuários por comunidade em memória (comunidade 1 já tem a Ana).
class _FakeComunidadeUsuarioRepository implements ComunidadeUsuarioRepository {
  final consultas = <int>[];
  final excluidos = <int>[];
  final porComunidade = <int, List<ComunidadeUsuarioModel>>{
    1: [const ComunidadeUsuarioModel(cusuId: 10, comuId: 1, usuaId: 3, udetNome: 'Ana Souza', udetUsuario: 'ana')],
  };

  @override
  Future<Result<List<ComunidadeUsuarioModel>>> usuarios(int comuId) async {
    consultas.add(comuId);
    return Result.ok(List.of(porComunidade[comuId] ?? const []));
  }

  @override
  Future<Result<List<UsuarioResumoModel>>> buscarUsuarios(String texto) async => const Result.ok([]);

  @override
  Future<Result<ComunidadeUsuarioModel>> incluir(ComunidadeUsuarioModel vinculo) async => Result.ok(vinculo);

  @override
  Future<Result<ComunidadeUsuarioModel>> alterar(ComunidadeUsuarioModel vinculo) async => Result.ok(vinculo);

  @override
  Future<Result<void>> excluir(int cusuId) async {
    excluidos.add(cusuId);
    for (final lista in porComunidade.values) {
      lista.removeWhere((u) => u.cusuId == cusuId);
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<List<ComunidadeSolicitacaoModel>>> pendentes(int comuId) async => const Result.ok([]);

  @override
  Future<Result<void>> responder(int csolId, {required bool aprovar}) async => const Result.ok(null);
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
  ComunidadeUseCase criarUseCase(_FakeComunidadeRepository repository, {int? usuario = _usuario}) =>
      ComunidadeUseCase(comunidadeRepository: repository, usuarioLogado: () => usuario);

  ComunidadeViewmodel criar(_FakeComunidadeRepository repository) =>
      ComunidadeViewmodel(comunidadeUseCase: criarUseCase(repository));

  Future<void> montar(
    WidgetTester tester,
    ComunidadeViewmodel viewModel, {
    _FakeComunidadeEnderecoRepository? enderecos,
    _FakeComunidadeContatoRepository? contatos,
    _FakeComunidadeUsuarioRepository? usuarios,
    _FakeComunidadeHumanogramaRepository? lideranca,
    _FakeEventoRepository? eventos,
    CriarComunidadeImagens? criarImagens,
  }) async {
    // Como na rota: as abas compartilham a comunidade escolhida.
    final selecao = ComunidadeSelecao();
    final eventoAbaViewModel = eventos == null
        ? null
        : ComunidadeEventoAbaViewmodel(
            selecao: selecao,
            abrirLink: (_) async {},
            criar: (comuId, nome) => ComunidadeEventoViewmodel(
              comunidadeEventoUseCase: ComunidadeEventoUseCase(
                comunidadeEventoRepository: eventos,
                agendaDispositivo: _FakeAgenda(),
                compartilhamento: _FakeCompartilhamento(),
              ),
              comuId: comuId,
              comuNome: nome,
            ),
          );
    final usuarioViewModel = ComunidadeUsuarioViewmodel(
      comunidadeUsuarioUseCase: ComunidadeUsuarioUseCase(
        comunidadeUsuarioRepository: usuarios ?? _FakeComunidadeUsuarioRepository(),
        comunidadeUseCase: viewModel.comunidadeUseCase,
      ),
      selecao: selecao,
    );
    final contatoViewModel = ComunidadeContatoViewmodel(
      comunidadeContatoUseCase: ComunidadeContatoUseCase(
        comunidadeContatoRepository: contatos ?? _FakeComunidadeContatoRepository(),
        comunidadeUseCase: viewModel.comunidadeUseCase,
        abrirUrl: (_) async => true,
      ),
      selecao: selecao,
    );
    final humanogramaViewModel = ComunidadeHumanogramaViewmodel(
      comunidadeHumanogramaUseCase: ComunidadeHumanogramaUseCase(
        comunidadeHumanogramaRepository: lideranca ?? _FakeComunidadeHumanogramaRepository(),
        comunidadeUseCase: viewModel.comunidadeUseCase,
        usuarioLogado: () => _eu,
      ),
      selecao: selecao,
    );
    final enderecoViewModel = ComunidadeEnderecoViewmodel(
      comunidadeEnderecoUseCase: ComunidadeEnderecoUseCase(
        comunidadeEnderecoRepository: enderecos ?? _FakeComunidadeEnderecoRepository(),
        comunidadeUseCase: viewModel.comunidadeUseCase,
      ),
      selecao: selecao,
    );
    // tela de celular: o aviso de erro/confirmação (DialogBottomSheetWarning) tem largura de botões de celular
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: ComunidadeView(
          viewModel: viewModel,
          enderecoViewModel: enderecoViewModel,
          contatoViewModel: contatoViewModel,
          humanogramaViewModel: humanogramaViewModel,
          usuarioViewModel: usuarioViewModel,
          eventoAbaViewModel: eventoAbaViewModel,
          criarImagens: criarImagens,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Abre a aba [rotulo]; a TabBar rola, então a aba pode estar fora da tela (celular).
  Future<void> abrirAba(WidgetTester tester, String rotulo) async {
    final aba = find.widgetWithText(Tab, rotulo);
    await tester.ensureVisible(aba);
    await tester.pumpAndSettle();
    await tester.tap(aba);
    await tester.pumpAndSettle();
  }

  Future<void> escolher(WidgetTester tester, String rotulo, String opcao) async {
    await tester.tap(find.widgetWithText(CampoLista<int?>, rotulo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcao).last);
    await tester.pumpAndSettle();
  }

  testWidgets('"Imagens" no menu da comunidade abre as imagens dela; sem o criador, o item some', (tester) async {
    final repository = _FakeComunidadeRepository([_matriz]);
    final abertas = <int>[];
    await montar(
      tester,
      criar(repository),
      criarImagens: (comuId) {
        abertas.add(comuId);
        return ComunidadeImagemViewmodel(
          comunidadeImagemUseCase: ComunidadeImagemUseCase(comunidadeImagemRepository: _FakeImagemRepository()),
          comuId: comuId,
        );
      },
    );
    await tester.tap(find.byTooltip('acoes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('comunidadeImagens'));
    await tester.tap(find.text('comunidadeImagens'));
    await tester.pumpAndSettle();
    expect(abertas, [1]);
    expect(find.text('comunidadeImagensNenhuma'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await montar(tester, criar(repository));
    await tester.tap(find.byTooltip('acoes'));
    await tester.pumpAndSettle();
    expect(find.text('comunidadeImagens'), findsNothing);
  });

  group('ComunidadeModel', () {
    test('fromJson aceita camelCase e snake_case com opcionais nulos', () {
      final camel = ComunidadeModel.fromJson({'comuId': 1, 'comuNome': 'A', 'ctipId': 2, 'cdenId': '3', 'usuaId': 4});
      expect((camel.comuId, camel.comuNome, camel.ctipId, camel.cdenId, camel.usuaId), (1, 'A', 2, 3, 4));

      final snake = ComunidadeModel.fromJson({'comu_id': 5, 'comu_nome': 'B', 'ctip_id': null});
      expect((snake.comuId, snake.comuNome, snake.ctipId, snake.cdenId), (5, 'B', null, null));
    });

    test('fromJson sem nome lança FormatException', () {
      expect(() => ComunidadeModel.fromJson({'comuId': 1}), throwsFormatException);
    });
  });

  group('ComunidadeUseCase', () {
    test('a primeira aba é "Minhas comunidades"', () {
      expect(criarUseCase(_FakeComunidadeRepository()).abas.first, ComunidadeAba.minhas);
    });

    test('lista as comunidades do usuário logado por nome, com tipo, denominação e opções', () async {
      final repository = _FakeComunidadeRepository([_matriz, _grupo, _capela]);
      final minhas = (await criarUseCase(repository).minhasComunidades() as Ok<MinhasComunidades>).value;
      final lista = minhas.comunidades;

      expect(repository.usuarios, [_usuario]);
      expect(lista.map((c) => c.comunidade.comuId), [2, 3, 1], reason: 'sem diferenciar maiúsculas');
      expect(ComunidadeUseCase.descricao(lista[2]), 'Paróquia · Católica');
      expect(ComunidadeUseCase.descricao(lista[0]), isNull, reason: 'tipo 9 não existe');
      expect(minhas.tipos, hasLength(2));
      expect(minhas.denominacoes, hasLength(1));
      expect(lista[2].icone, 'home-group', reason: 'ícone do tipo (ctip_icone)');
      expect(lista[0].icone, isNull, reason: 'sem tipo, sem ícone');
    });

    test('ComunidadeTipoModel lê o ícone (camelCase ou snake_case; opcional)', () {
      expect(
        ComunidadeTipoModel.fromJson({'ctipId': 4, 'ctipNome': 'Igreja', 'ctipIcone': 'church'}).ctipIcone,
        'church',
      );
      expect(
        ComunidadeTipoModel.fromJson({'ctip_id': 4, 'ctip_nome': 'Igreja', 'ctip_icone': 'cross'}).ctipIcone,
        'cross',
      );
      expect(ComunidadeTipoModel.fromJson({'ctipId': 1, 'ctipNome': 'X', 'ctipIcone': null}).ctipIcone, isNull);
    });

    test('falha em tipos ou denominações não impede a lista', () async {
      final repository = _FakeComunidadeRepository([_matriz])
        ..erroTipos = HttpServiceException(message: 'erroGeralApi', code: 500);
      final minhas = (await criarUseCase(repository).minhasComunidades() as Ok<MinhasComunidades>).value;

      expect(ComunidadeUseCase.descricao(minhas.comunidades.single), 'Católica');
      expect(minhas.tipos, isEmpty);
    });

    test('404 registroNaoEncontrado vira lista vazia e outros erros são repassados', () async {
      final erro = HttpServiceException(message: 'erroGeralApi', code: 500);
      final repository = _FakeComunidadeRepository()
        ..respostasLista.addAll([
          Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404)),
          Result.error(erro),
        ]);
      final useCase = criarUseCase(repository);

      final vazia = (await useCase.minhasComunidades() as Ok<MinhasComunidades>).value;
      expect(vazia.comunidades, isEmpty);
      expect(vazia.tipos, isNotEmpty, reason: 'o formulário continua com opções');
      expect((await useCase.minhasComunidades() as Error).error, same(erro));
    });

    test('sem usuário logado devolve headerInvalido sem chamar a API', () async {
      final repository = _FakeComunidadeRepository();
      final useCase = criarUseCase(repository, usuario: null);

      expect(((await useCase.minhasComunidades() as Error).error as HandledException).message, 'headerInvalido');
      expect(((await useCase.salvar(_matriz) as Error).error as HandledException).message, 'headerInvalido');
      expect(repository.usuarios, isEmpty);
      expect(repository.gravados, isEmpty);
    });

    test('validar exige nome (até o máximo), tipo e denominação', () {
      final useCase = criarUseCase(_FakeComunidadeRepository());
      const valida = ComunidadeModel(comuNome: 'Nova', ctipId: 1, cdenId: 2);

      expect(useCase.validar(valida), isNull);
      expect(useCase.validar(const ComunidadeModel(comuNome: '   ', ctipId: 1, cdenId: 2)), 'nomeObrigatorio');
      expect(
        useCase.validar(ComunidadeModel(comuNome: 'x' * (ComunidadeUseCase.kNomeMax + 1), ctipId: 1, cdenId: 2)),
        'nomeComunidadeMuitoLongo',
      );
      expect(useCase.validar(const ComunidadeModel(comuNome: 'Nova', cdenId: 2)), 'tipoObrigatorio');
      expect(useCase.validar(const ComunidadeModel(comuNome: 'Nova', ctipId: 1)), 'denominacaoObrigatoria');
    });

    test('salvar inclui sem comuId e altera com comuId, com o nome sem espaços nas pontas', () async {
      final repository = _FakeComunidadeRepository([_matriz]);
      final useCase = criarUseCase(repository);

      await useCase.salvar(const ComunidadeModel(comuNome: '  Nova  ', ctipId: 1, cdenId: 2));
      await useCase.salvar(const ComunidadeModel(comuId: 1, comuNome: 'Matriz', ctipId: 2, cdenId: 2));

      expect(repository.gravados.map((g) => (g.$1, g.$2.comuId, g.$2.comuNome)), [
        ('incluir', null, 'Nova'),
        ('alterar', 1, 'Matriz'),
      ]);
    });

    test('salvar inválido não chama a API', () async {
      final repository = _FakeComunidadeRepository();
      final result = await criarUseCase(repository).salvar(const ComunidadeModel(comuNome: 'Nova', ctipId: 1));

      expect(((result as Error).error as HandledException).message, 'denominacaoObrigatoria');
      expect(repository.gravados, isEmpty);
    });

    test('excluir pelo comuId', () async {
      final repository = _FakeComunidadeRepository([_matriz]);
      await criarUseCase(repository).excluir(_matriz);
      expect(repository.excluidos, [1]);
    });
  });

  group('ComunidadeViewmodel', () {
    test('carrega a lista e as opções ao ser criado', () async {
      final viewModel = criar(_FakeComunidadeRepository([_matriz]));
      await pumpEventQueue();

      expect(viewModel.minhasCommand.completed, isTrue);
      expect(viewModel.minhas?.single.comunidade.comuNome, 'Paróquia Matriz');
      expect(viewModel.tipos, hasLength(2));
    });

    test('erro na atualização mantém a última lista', () async {
      final repository = _FakeComunidadeRepository([_matriz]);
      final viewModel = criar(repository);
      await pumpEventQueue();
      repository.respostasLista.add(Result.error(HttpServiceException(message: 'erroGeralApi', code: 500)));
      await viewModel.minhasCommand.execute();

      expect(viewModel.minhasCommand.error, isTrue);
      expect(viewModel.minhas, hasLength(1));
    });

    test('salvar e excluir recarregam a lista', () async {
      final repository = _FakeComunidadeRepository([_matriz]);
      final viewModel = criar(repository);
      await pumpEventQueue();

      await viewModel.salvarCommand.execute(const ComunidadeModel(comuNome: 'Nova', ctipId: 2, cdenId: 2));
      expect(viewModel.minhas?.map((c) => c.comunidade.comuNome), ['Nova', 'Paróquia Matriz']);

      await viewModel.excluirCommand.execute(_matriz);
      expect(viewModel.minhas?.map((c) => c.comunidade.comuNome), ['Nova']);
    });
  });

  group('ComunidadeView', () {
    testWidgets('o card usa o ícone do tipo da API; sem ícone ou ícone não mapeado, o padrão', (tester) async {
      final capela = ComunidadeModel(comuId: 4, comuNome: 'Capela Velha', ctipId: 2, usuaId: _usuario);
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo, capela])));

      Icon iconeDoCard(String nome) => tester.widget<Icon>(
        find.descendant(
          of: find.ancestor(of: find.text(nome), matching: find.byType(Card)),
          matching: find.descendant(of: find.byType(CircleAvatar), matching: find.byType(Icon)),
        ),
      );
      expect(iconeDoCard('Paróquia Matriz').icon, IconsMap.mdiIcons['home-group']);
      expect(iconeDoCard('Grupo de Oração').icon, IconsMap.mdiIcons['church'], reason: 'sem tipo');
      expect(iconeDoCard('Capela Velha').icon, IconsMap.mdiIcons['church'], reason: "'cathedral' não está no mapa");
    });

    testWidgets('mostra a aba "Minhas comunidades" com as comunidades e o botão de adicionar', (tester) async {
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _capela])));

      expect(find.text('comunidades'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'minhasComunidades'), findsOneWidget);
      expect(find.text('Paróquia Matriz'), findsOneWidget);
      expect(find.text('Paróquia · Católica'), findsOneWidget);
      expect(find.byTooltip('novaComunidade'), findsOneWidget);
    });

    testWidgets('pedidos para entrar: aviso no card e número na aba "Usuários"; tocar abre a aba', (tester) async {
      final repository = _FakeComunidadeRepository([_matriz, _capela])..pedidos[1] = 2;
      await montar(tester, criar(repository));

      expect(find.byKey(const ValueKey('pedidosComunidade1')), findsOneWidget);
      expect(find.text('pedidosParaEntrar: 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('pedidosComunidade2')), findsNothing, reason: 'a capela não tem pedidos');
      expect(find.descendant(of: find.byType(Tab), matching: find.text('2')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('pedidosComunidade1')));
      await tester.pumpAndSettle();
      expect(find.byType(ComunidadeUsuarioView), findsOneWidget);
    });

    testWidgets('a aba "Endereços" carrega só ao ser aberta, na primeira comunidade, com "Novo endereço"', (
      tester,
    ) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), enderecos: enderecos);
      expect(enderecos.consultas, isEmpty);

      await abrirAba(tester, 'enderecos');

      expect(enderecos.consultas, [_grupo.comuId], reason: '"Grupo de Oração" vem primeiro, por nome');
      expect(find.text('nenhumEnderecoCadastrado'), findsOneWidget);
      expect(find.byTooltip('novoEndereco'), findsOneWidget);
      expect(find.byTooltip('novaComunidade'), findsNothing);
    });

    testWidgets('"Endereços" no menu da comunidade abre a aba com ela selecionada', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), enderecos: enderecos);

      await tester.tap(find.byTooltip('acoes').last); // "Paróquia Matriz" é o segundo card
      await tester.pumpAndSettle();
      await tester.tap(find.text('enderecos').last);
      await tester.pumpAndSettle();

      expect(enderecos.consultas, [_matriz.comuId]);
      expect(find.text('Praça da Sé, 1'), findsOneWidget);
      expect(find.text('São Paulo - SP'), findsOneWidget);
    });

    testWidgets('"Novo endereço" inclui na comunidade selecionada', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), enderecos: enderecos);
      await abrirAba(tester, 'enderecos');

      await tester.tap(find.byTooltip('novoEndereco'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'cep'), '01310100');
      await tester.enterText(find.widgetWithText(TextField, 'logradouro'), 'Avenida Paulista');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(find.text('municipioObrigatorio'), findsOneWidget, reason: 'falta o município');

      await tester.tap(find.widgetWithText(CampoLista<int?>, 'estado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SP · São Paulo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'municipio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('São Paulo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(enderecos.gravados.single.comuId, _matriz.comuId);
      expect(enderecos.gravados.single.muniId, 3550308);
      expect(find.text('Avenida Paulista'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroSalvo'), findsOneWidget);
    });

    testWidgets('"Novo endereço": o país vem antes do estado; fora do Brasil, código postal opcional', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), enderecos: enderecos);
      await abrirAba(tester, 'enderecos');

      await tester.tap(find.byTooltip('novoEndereco'));
      await tester.pumpAndSettle();
      // começa no primeiro país da lista (o preferido: Brasil), com o CEP
      expect(find.widgetWithText(CampoLista<int?>, 'Brasil'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'cep'), findsOneWidget);
      expect(
        tester.getTopLeft(find.widgetWithText(CampoLista<int?>, 'pais')).dy,
        lessThan(tester.getTopLeft(find.widgetWithText(CampoLista<int?>, 'estado')).dy),
      );

      await tester.enterText(find.widgetWithText(TextField, 'cep'), '01310100');
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'pais'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Portugal').last);
      await tester.pumpAndSettle();
      expect(enderecos.estadosDoPais.last, 620, reason: 'os estados do país escolhido');
      expect(find.widgetWithText(TextField, 'cep'), findsNothing);
      final codigo = find.widgetWithText(TextField, 'codigoPostal');
      expect(tester.widget<TextField>(codigo).controller!.text, isEmpty, reason: 'o CEP do Brasil não vale');

      await tester.enterText(find.widgetWithText(TextField, 'logradouro'), 'Rua Augusta');
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'estado'));
      await tester.pumpAndSettle();
      expect(
        find.text('11 · Lisboa'),
        findsNothing,
        reason: 'fora do Brasil, o estado pelo nome (a sigla é do GeoNames)',
      );
      await tester.tap(find.text('Lisboa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'municipio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sintra').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      final gravado = enderecos.gravados.single;
      expect((gravado.muniId, gravado.cendCep, gravado.paisIso2), (10000000, '', 'PT'), reason: 'sem código postal');
    });

    testWidgets('"Novo endereço": "Outra cidade" grava a cidade digitada, com o estado e o país', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), enderecos: enderecos);
      await abrirAba(tester, 'enderecos');

      await tester.tap(find.byTooltip('novoEndereco'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'cep'), '01310100');
      await tester.enterText(find.widgetWithText(TextField, 'logradouro'), 'Rua Nova');
      await tester.enterText(find.widgetWithText(TextField, 'numero'), 'S/N');
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'estado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SP · São Paulo').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'cidade'), findsNothing, reason: 'a cidade vem da lista');

      await tester.tap(find.widgetWithText(CampoLista<int?>, 'municipio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('outraCidade').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'cidade'), 'Vila Nova');
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      final gravado = enderecos.gravados.single;
      expect(
        (gravado.muniId, gravado.cendCidade, gravado.estaId, gravado.paisId, gravado.cendNumero),
        (null, 'Vila Nova', 35, 76, 'S/N'),
      );
    });

    testWidgets('excluir endereço pelo menu do card pede confirmação e remove', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), enderecos: enderecos);
      await abrirAba(tester, 'enderecos');

      await tester.tap(find.byTooltip('acoes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();

      expect(enderecos.excluidos, [1]);
      expect(find.text('nenhumEnderecoCadastrado'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroExcluido'), findsOneWidget);
    });

    testWidgets('incluir uma comunidade faz a aba "Endereços" recarregar na próxima abertura', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      final viewModel = criar(_FakeComunidadeRepository([_matriz]));
      await montar(tester, viewModel, enderecos: enderecos);

      await abrirAba(tester, 'enderecos');
      await abrirAba(tester, 'minhasComunidades');
      expect(enderecos.consultas, hasLength(1));

      await viewModel.salvarCommand.execute(const ComunidadeModel(comuNome: 'Nova', ctipId: 1, cdenId: 2));
      await tester.pumpAndSettle();
      await abrirAba(tester, 'enderecos');

      expect(enderecos.consultas, hasLength(2));
      await tester.tap(find.text('Paróquia Matriz'));
      await tester.pumpAndSettle();
      expect(find.text('Nova'), findsWidgets, reason: 'a nova comunidade aparece na seleção');
    });

    testWidgets('a comunidade escolhida numa aba fica selecionada nas outras', (tester) async {
      final enderecos = _FakeComunidadeEnderecoRepository();
      final contatos = _FakeComunidadeContatoRepository();
      await montar(
        tester,
        criar(_FakeComunidadeRepository([_matriz, _grupo])),
        enderecos: enderecos,
        contatos: contatos,
      );

      await abrirAba(tester, 'enderecos');
      await escolher(tester, 'comunidade', 'Paróquia Matriz');
      expect(enderecos.consultas, [_grupo.comuId, _matriz.comuId]);

      await abrirAba(tester, 'contatos');
      expect(contatos.consultas, [_matriz.comuId], reason: 'abre já na escolhida em "Endereços"');

      await escolher(tester, 'comunidade', 'Grupo de Oração');
      await abrirAba(tester, 'enderecos');
      expect(enderecos.consultas.last, _grupo.comuId, reason: '"Endereços" já carregada acompanha a troca');
      expect(find.text('nenhumEnderecoCadastrado'), findsOneWidget);
    });

    testWidgets('a aba "Contatos" carrega só ao ser aberta, com "Novo contato"', (tester) async {
      final contatos = _FakeComunidadeContatoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), contatos: contatos);
      expect(contatos.consultas, isEmpty);

      await abrirAba(tester, 'contatos');

      expect(contatos.consultas, [_grupo.comuId], reason: '"Grupo de Oração" vem primeiro, por nome');
      expect(find.text('nenhumContatoCadastrado'), findsOneWidget);
      expect(find.byTooltip('novoContato'), findsOneWidget);
    });

    testWidgets('"Contatos" no menu da comunidade abre a aba com ela selecionada', (tester) async {
      final contatos = _FakeComunidadeContatoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), contatos: contatos);

      await tester.tap(find.byTooltip('acoes').last); // "Paróquia Matriz" é o segundo card
      await tester.pumpAndSettle();
      await tester.tap(find.text('contatos').last);
      await tester.pumpAndSettle();

      expect(contatos.consultas, [_matriz.comuId]);
      expect(find.text('secretaria@matriz.org'), findsOneWidget);
    });

    testWidgets('"Novo contato" valida os campos e inclui na comunidade selecionada', (tester) async {
      final contatos = _FakeComunidadeContatoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), contatos: contatos);
      await abrirAba(tester, 'contatos');

      await tester.tap(find.byTooltip('novoContato'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('salvar')); // o formulário rola no sheet
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(find.text('contatoObrigatorio'), findsOneWidget, reason: 'nenhum campo preenchido');

      await tester.ensureVisible(find.widgetWithText(TextField, 'whatsapp'));
      await tester.enterText(find.widgetWithText(TextField, 'whatsapp'), '61 9999');
      await tester.ensureVisible(find.text('salvar')); // o formulário rola no sheet
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(find.text('telefoneInvalido'), findsOneWidget, reason: 'erro no próprio campo');
      expect(contatos.gravados, isEmpty);

      await tester.ensureVisible(find.widgetWithText(TextField, 'whatsapp'));
      await tester.enterText(find.widgetWithText(TextField, 'whatsapp'), '(61) 99999-4444');
      await tester.ensureVisible(find.text('salvar')); // o formulário rola no sheet
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(contatos.gravados.single.comuId, _matriz.comuId);
      expect(contatos.gravados.single.cconWhatsapp, '61999994444');
      expect(find.text('(61) 99999-4444'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroSalvo'), findsOneWidget);
    });

    testWidgets('excluir contato pelo menu do card pede confirmação e remove', (tester) async {
      final contatos = _FakeComunidadeContatoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), contatos: contatos);
      await abrirAba(tester, 'contatos');

      await tester.tap(find.byTooltip('acoes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();

      expect(contatos.excluidos, [1]);
      expect(find.text('nenhumContatoCadastrado'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroExcluido'), findsOneWidget);
    });

    testWidgets('a aba "Liderança" carrega só ao ser aberta, com cargos e "Adicionar à liderança"', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      expect(lideranca.consultas, isEmpty);

      await abrirAba(tester, 'lideranca');

      expect(lideranca.consultas, [_matriz.comuId]);
      expect(find.text('Padre João'), findsOneWidget);
      expect(find.text('Pároco'), findsOneWidget);
      expect(find.byTooltip('adicionarLideranca'), findsOneWidget);
    });

    testWidgets('"Liderança" no menu da comunidade abre a aba com ela selecionada', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), lideranca: lideranca);

      await tester.tap(find.byTooltip('acoes').last); // "Paróquia Matriz" é o segundo card
      await tester.pumpAndSettle();
      await tester.tap(find.text('lideranca').last);
      await tester.pumpAndSettle();

      expect(lideranca.consultas, [_matriz.comuId]);
      expect(find.text('Padre João'), findsOneWidget);
    });

    testWidgets('"Adicionar à liderança" exige usuário do app, busca, inclui com cargo e edita', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_grupo])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');
      expect(find.text('nenhumaLiderancaCadastrada'), findsOneWidget);

      await tester.tap(find.byTooltip('adicionarLideranca'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(find.text('selecioneUsuario'), findsOneWidget);
      expect(lideranca.gravados, isEmpty);

      // menos de 2 caracteres não busca; "Eu mesmo" está disponível
      await tester.enterText(find.byKey(const ValueKey('buscaLideranca')), 'm');
      await tester.pump(ComunidadeHumanogramaFormDialog.esperaBusca);
      await tester.pumpAndSettle();
      expect(lideranca.buscas, isEmpty);
      expect(find.byKey(const ValueKey('euMesmo')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('buscaLideranca')), 'mar');
      await tester.pump(ComunidadeHumanogramaFormDialog.esperaBusca);
      await tester.pumpAndSettle();
      expect(lideranca.buscas, ['mar']);
      expect(find.text('@mclara'), findsOneWidget);
      expect(find.text('@mario'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('usuarioEncontrado11')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('usuarioLideranca')), findsOneWidget);
      expect(find.byKey(const ValueKey('buscaLideranca')), findsNothing);

      await escolher(tester, 'cargo', 'diácono');
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      final (operacao, gravada) = lideranca.gravados.single;
      expect((operacao, gravada.comuId, gravada.usuaId, gravada.chcaId), ('incluir', _grupo.comuId, 11, 1));
      expect(find.text('Maria Clara'), findsOneWidget);
      expect(find.text('@mclara'), findsOneWidget);
      expect(find.text('diácono'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroSalvo'), findsOneWidget);

      // editar: trocar o usuário por "Eu mesmo" e tirar o cargo
      await tester.tap(find.text('Maria Clara'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('usuarioLideranca')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('trocarUsuario')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('euMesmo')));
      await tester.pumpAndSettle();
      await escolher(tester, 'cargo', 'semCargo');
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      final (operacao2, alterada) = lideranca.gravados.last;
      expect((operacao2, alterada.chumId, alterada.usuaId, alterada.chcaId), ('alterar', 70, _eu.usuaId, null));
      expect(find.text('semCargo'), findsOneWidget);
    });

    testWidgets('estrutura hierárquica: escolher o superior recua a pessoa e não oferece a si nem subordinados', (
      tester,
    ) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      lideranca.porComunidade[1]!.add(const ComunidadeHumanogramaModel(chumId: 6, comuId: 1, usuaId: 11));
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');

      double esquerda(String nome) => tester.getTopLeft(find.text(nome)).dx;
      expect(esquerda('Maria Clara'), esquerda('Padre João'), reason: 'os dois no topo');

      // Maria Clara passa a responder ao Padre João
      await tester.tap(find.text('Maria Clara'));
      await tester.pumpAndSettle();
      await escolher(tester, 'superior', 'Padre João · Pároco');
      await tester.ensureVisible(find.text('salvar'));
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(lideranca.gravados.last.$2.comuParentId, 5);
      expect(esquerda('Maria Clara'), greaterThan(esquerda('Padre João')), reason: 'abaixo do superior, recuada');
      expect(
        tester.getTopLeft(find.text('Maria Clara')).dy,
        greaterThan(tester.getTopLeft(find.text('Padre João')).dy),
      );

      // o Padre João não pode ter como superior a própria subordinada nem ele mesmo
      await tester.tap(find.text('Padre João'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'superior'));
      await tester.pumpAndSettle();
      expect(find.text('semSuperior'), findsWidgets);
      expect(find.textContaining('Maria Clara'), findsOneWidget, reason: 'só o card da lista, não como opção');
      expect(find.text('Padre João · Pároco'), findsNothing);
    });

    testWidgets('estrutura hierárquica: recolher esconde os subordinados e mostra a quantidade', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      lideranca.porComunidade[1]!.add(
        const ComunidadeHumanogramaModel(chumId: 6, comuId: 1, comuParentId: 5, usuaId: 11, udetNome: 'Maria Clara'),
      );
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');

      expect(find.text('Maria Clara'), findsOneWidget);
      expect(find.byKey(const ValueKey('recolherLideranca6')), findsNothing, reason: 'sem subordinados');
      final botao = find.byKey(const ValueKey('recolherLideranca5'));
      expect(find.descendant(of: botao, matching: find.text('1')), findsOneWidget);

      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(find.text('Maria Clara'), findsNothing);
      expect(find.byTooltip('expandir'), findsOneWidget);

      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(find.text('Maria Clara'), findsOneWidget);
      expect(find.byTooltip('recolher'), findsOneWidget);
    });

    test('use case: cargos pela sequência e depois pelo nome', () async {
      final lideranca = _FakeComunidadeHumanogramaRepository()
        ..cargosCatalogo = const [
          ComunidadeHumanogramaCargoModel(chcaId: 1, chcaCargo: 'Auxiliar'),
          ComunidadeHumanogramaCargoModel(chcaId: 2, chcaCargo: 'Vigário', chcaSeq: 2),
          ComunidadeHumanogramaCargoModel(chcaId: 3, chcaCargo: 'Pároco', chcaSeq: 1),
          ComunidadeHumanogramaCargoModel(chcaId: 4, chcaCargo: 'Coordenador', chcaSeq: 2),
        ];
      final useCase = ComunidadeHumanogramaUseCase(
        comunidadeHumanogramaRepository: lideranca,
        comunidadeUseCase: criarUseCase(_FakeComunidadeRepository([])),
      );
      final cargos = (await useCase.cargos() as Ok<List<ComunidadeHumanogramaCargoModel>>).value;
      expect(cargos.map((c) => c.chcaCargo), ['Pároco', 'Coordenador', 'Vigário', 'Auxiliar']);
    });

    test('use case: superior válido só na mesma liderança, sem a própria pessoa e sem ciclo', () {
      const joao = ComunidadeHumanogramaModel(chumId: 5, comuId: 1, usuaId: 10);
      const maria = ComunidadeHumanogramaModel(chumId: 6, comuId: 1, comuParentId: 5, usuaId: 11);
      const mario = ComunidadeHumanogramaModel(chumId: 7, comuId: 1, comuParentId: 6, usuaId: 12);
      final atual = [joao, maria, mario];

      expect(
        ComunidadeHumanogramaUseCase.superioresPara(joao, atual).map((n) => n.pessoa.chumId),
        isEmpty,
        reason: 'Maria e Mário estão abaixo dele',
      );
      expect(ComunidadeHumanogramaUseCase.superioresPara(maria, atual).map((n) => n.pessoa.chumId), [5]);
      expect(ComunidadeHumanogramaUseCase.superioresPara(null, atual).map((n) => n.pessoa.chumId), [5, 6, 7]);

      ComunidadeHumanogramaModel com(ComunidadeHumanogramaModel p, int? superior) =>
          ComunidadeHumanogramaModel(chumId: p.chumId, comuId: p.comuId, comuParentId: superior, usuaId: p.usuaId);
      expect(ComunidadeHumanogramaUseCase.validar(com(mario, 5), atual), isNull);
      expect(ComunidadeHumanogramaUseCase.validar(com(joao, 7), atual), 'superiorInvalido', reason: 'ciclo');
      expect(ComunidadeHumanogramaUseCase.validar(com(joao, 5), atual), 'superiorInvalido', reason: 'ele mesmo');
      expect(ComunidadeHumanogramaUseCase.validar(com(joao, 99), atual), 'superiorInvalido', reason: 'não existe');
    });

    testWidgets('a busca não traz quem já está na liderança', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');

      await tester.tap(find.byTooltip('adicionarLideranca'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('buscaLideranca')), 'pjoao');
      await tester.pump(ComunidadeHumanogramaFormDialog.esperaBusca);
      await tester.pumpAndSettle();

      expect(lideranca.buscas, ['pjoao']);
      expect(find.byKey(const ValueKey('usuarioEncontrado10')), findsNothing);
      expect(find.text('nenhumUsuarioEncontrado'), findsOneWidget);
    });

    testWidgets('excluir da liderança pede confirmação e remove', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');

      await tester.tap(find.byTooltip('acoes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();

      expect(lideranca.excluidos, [5]);
      expect(find.text('nenhumaLiderancaCadastrada'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroExcluido'), findsOneWidget);
    });

    testWidgets('falha nos cargos não impede a lista; o formulário fica só com "sem cargo"', (tester) async {
      final lideranca = _FakeComunidadeHumanogramaRepository()
        ..erroCargos = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), lideranca: lideranca);
      await abrirAba(tester, 'lideranca');
      expect(find.text('Padre João'), findsOneWidget);

      await tester.tap(find.byTooltip('adicionarLideranca'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CampoLista<int?>, 'cargo'));
      await tester.pumpAndSettle();
      expect(find.text('semCargo'), findsWidgets);
      expect(find.text('diácono'), findsNothing);
    });

    test('use case: cargos por nome e em cache; validação do usuário e duplicidade', () async {
      final lideranca = _FakeComunidadeHumanogramaRepository();
      final useCase = ComunidadeHumanogramaUseCase(
        comunidadeHumanogramaRepository: lideranca,
        comunidadeUseCase: criarUseCase(_FakeComunidadeRepository([])),
      );
      final cargos = (await useCase.cargos() as Ok<List<ComunidadeHumanogramaCargoModel>>).value;
      expect(cargos.map((c) => c.chcaCargo), ['diácono', 'Pároco']);
      await useCase.cargos();
      expect(lideranca.consultasCargos, 1);

      ComunidadeHumanogramaModel pessoa(int usuaId, {int comuId = 1, int? chumId}) =>
          ComunidadeHumanogramaModel(chumId: chumId, comuId: comuId, usuaId: usuaId);
      final atual = [pessoa(10, chumId: 5)];
      expect(ComunidadeHumanogramaUseCase.validar(pessoa(11), atual), isNull);
      expect(ComunidadeHumanogramaUseCase.validar(pessoa(0), atual), 'selecioneUsuario');
      expect(ComunidadeHumanogramaUseCase.validar(pessoa(11, comuId: 0), atual), 'comunidadeObrigatoria');
      expect(ComunidadeHumanogramaUseCase.validar(pessoa(10), atual), 'liderancaDuplicada');
      expect(ComunidadeHumanogramaUseCase.validar(pessoa(10, chumId: 5), atual), isNull, reason: 'a própria pessoa');

      final gravar = await useCase.salvar(pessoa(10), atual);
      expect((gravar as Error).error, isA<HandledException>());
      expect(lideranca.gravados, isEmpty);

      expect((await useCase.buscar('p', atual) as Ok<List<UsuarioResumoModel>>).value, isEmpty);
      expect(lideranca.buscas, isEmpty, reason: 'menos de buscaMinimo caracteres não chama a API');
      final achados = (await useCase.buscar(' a ', atual) as Ok<List<UsuarioResumoModel>>).value;
      expect(lideranca.buscas, isEmpty, reason: 'o texto é aparado antes do mínimo');
      expect(achados, isEmpty);
      final semJoao = (await useCase.buscar('ar', atual) as Ok<List<UsuarioResumoModel>>).value;
      expect(semJoao.map((u) => u.usuaId), [11, 12]);
      final comJoao =
          (await useCase.buscar('pjoao', atual, editando: atual.first) as Ok<List<UsuarioResumoModel>>).value;
      expect(comJoao.map((u) => u.usuaId), [10], reason: 'quem está em alteração continua disponível');
    });

    testWidgets('"Usuários" no menu da comunidade abre a aba com ela selecionada', (tester) async {
      final usuarios = _FakeComunidadeUsuarioRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_capela, _matriz])), usuarios: usuarios);
      expect(usuarios.consultas, isEmpty, reason: 'só carrega ao abrir a aba');

      await tester.tap(find.byTooltip('acoes').last); // Paróquia Matriz (depois de capela por nome)
      await tester.pumpAndSettle();
      await tester.tap(find.text('participantes').last);
      await tester.pumpAndSettle();

      expect(usuarios.consultas, [1]);
      expect(find.text('Ana Souza'), findsOneWidget);
      expect(find.byTooltip('adicionarUsuario'), findsOneWidget, reason: 'botão inferior da aba');
    });

    testWidgets('remover usuário pede confirmação, remove e mostra SnackBar', (tester) async {
      final usuarios = _FakeComunidadeUsuarioRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])), usuarios: usuarios);
      await abrirAba(tester, 'participantes');

      await tester.tap(find.byTooltip('acoes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('remover'));
      await tester.pumpAndSettle();
      expect(usuarios.excluidos, isEmpty, reason: 'pede confirmação');
      await tester.tap(find.text('REMOVER'));
      await tester.pumpAndSettle();

      expect(usuarios.excluidos, [10]);
      expect(find.text('nenhumUsuarioNaComunidade'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroExcluido'), findsOneWidget);
    });

    testWidgets('lista vazia mostra nenhumaComunidadeCadastrada', (tester) async {
      await montar(tester, criar(_FakeComunidadeRepository()));
      expect(find.text('nenhumaComunidadeCadastrada'), findsOneWidget);
    });

    testWidgets('falha no primeiro carregamento mostra a mensagem e tenta novamente', (tester) async {
      final repository = _FakeComunidadeRepository([_grupo])
        ..respostasLista.add(Result.error(HttpServiceException(message: 'erroGeralApi', code: 500)));
      await montar(tester, criar(repository));

      expect(find.text('erroGeralApi'), findsOneWidget);
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('Grupo de Oração'), findsOneWidget);
    });

    testWidgets('falha na atualização mantém a lista e mostra SnackBar', (tester) async {
      final repository = _FakeComunidadeRepository([_grupo]);
      await montar(tester, criar(repository));
      repository.respostasLista.add(Result.error(HandledException(message: 'formatoComunidadeInvalido')));

      await tester.tap(find.byTooltip('atualizar'));
      await tester.pumpAndSettle();

      expect(find.text('Grupo de Oração'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'formatoComunidadeInvalido'), findsOneWidget);
    });

    testWidgets('o botão inferior inclui uma comunidade pelo formulário', (tester) async {
      final repository = _FakeComunidadeRepository([_matriz]);
      await montar(tester, criar(repository));

      await tester.tap(find.byTooltip('novaComunidade'));
      await tester.pumpAndSettle();
      expect(find.byType(DialogBottomSheetMainBody), findsOneWidget);

      // sem tipo e denominação o formulário mostra o problema e não fecha
      await tester.enterText(find.widgetWithText(TextField, 'nome'), 'Comunidade Nova');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(find.text('tipoObrigatorio'), findsOneWidget);

      await escolher(tester, 'tipo', 'Capela');
      await escolher(tester, 'denominacao', 'Católica');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(DialogBottomSheetMainBody), findsNothing);
      expect(repository.gravados.single.$1, 'incluir');
      expect(find.text('Comunidade Nova'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'registroSalvo'), findsOneWidget);
    });

    testWidgets('tocar no card abre o formulário preenchido e altera', (tester) async {
      final repository = _FakeComunidadeRepository([_matriz]);
      await montar(tester, criar(repository));

      await tester.tap(find.text('Paróquia Matriz'));
      await tester.pumpAndSettle();
      expect(find.text('editarComunidade'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'nome'), 'Matriz Nova');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(repository.gravados.single.$1, 'alterar');
      expect(repository.gravados.single.$2.comuId, 1);
      expect(find.text('Matriz Nova'), findsOneWidget);
    });

    testWidgets('erro ao gravar abre o aviso de erro', (tester) async {
      final repository = _FakeComunidadeRepository([_matriz])
        ..erroGravar = HttpServiceException(message: 'dadosInvalidos', code: 400);
      await montar(tester, criar(repository));

      await tester.tap(find.text('Paróquia Matriz'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(find.text('dadosInvalidos'), findsOneWidget);
    });

    testWidgets('sem o viewmodel da agenda, a aba "Eventos" não aparece', (tester) async {
      await montar(tester, criar(_FakeComunidadeRepository([_matriz])));
      expect(find.widgetWithText(Tab, 'eventos'), findsNothing);
    });

    testWidgets('aba "Eventos": agenda da comunidade escolhida; o menu da comunidade abre a aba com ela', (
      tester,
    ) async {
      final eventos = _FakeEventoRepository();
      await montar(tester, criar(_FakeComunidadeRepository([_matriz, _grupo])), eventos: eventos);

      await abrirAba(tester, 'eventos');
      expect(find.text('Evento da 3'), findsOneWidget, reason: 'a primeira por nome é "Grupo de Oração"');
      expect(find.byTooltip('novoEvento'), findsOneWidget, reason: 'quem gerencia cria eventos');

      await escolher(tester, 'comunidade', 'Paróquia Matriz');
      expect(find.text('Evento da 1'), findsOneWidget);
      expect(eventos.listadas, [3, 1]);

      await abrirAba(tester, 'minhasComunidades');
      await tester.tap(find.byTooltip('acoes').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('eventos').last);
      await tester.pumpAndSettle();
      expect(find.text('Evento da 3'), findsOneWidget, reason: 'o menu do "Grupo de Oração" escolhe ele');
    });

    testWidgets('excluir pelo menu do card pede confirmação e remove', (tester) async {
      final repository = _FakeComunidadeRepository([_matriz, _grupo]);
      await montar(tester, criar(repository));

      await tester.tap(find.byTooltip('acoes').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('excluir'));
      await tester.pumpAndSettle();
      expect(find.text('confirmarExclusao'), findsOneWidget);

      // o botão do aviso mostra o texto em maiúsculas
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();

      expect(repository.excluidos, [_grupo.comuId], reason: 'o primeiro card é "Grupo de Oração", por nome');
      expect(find.text('Grupo de Oração'), findsNothing);
      expect(find.widgetWithText(SnackBar, 'registroExcluido'), findsOneWidget);
    });
  });
}
