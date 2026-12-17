import 'dart:async';

import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:service/service.dart';

import '../../../data/model/plano/plano_model.dart';
import '../loja/loja_assinaturas.dart';
import '../repository/plano_repository.dart';

/// O que aconteceu com uma compra avisada pela loja, para a tela mostrar.
sealed class EventoCompra {
  const EventoCompra();
}

/// A assinatura foi conferida pela API e vale (comprada agora ou restaurada). [vigente] é o plano que ela deu: o do
/// usuário ou, no plano da comunidade, o da comunidade ([PlanoVigenteModel.comuId]).
class CompraConfirmada extends EventoCompra {
  const CompraConfirmada({required this.restaurada, required this.vigente});
  final bool restaurada;
  final PlanoVigenteModel vigente;
}

/// O pagamento ainda não foi aprovado (boleto, aprovação): o plano muda quando a loja confirmar.
class CompraPendente extends EventoCompra {
  const CompraPendente();
}

/// A compra não valeu: [chave] é a mensagem (chave de tradução).
class CompraRecusada extends EventoCompra {
  const CompraRecusada(this.chave);
  final String chave;
}

/// Uma opção de compra na tela: o plano, o período e o preço na loja do aparelho.
class OpcaoAssinatura {
  const OpcaoAssinatura({required this.plano, required this.produto});

  final PlanoModel plano;
  final ProdutoLoja produto;

  String get periodo => produto.produto.periodo;
  String get preco => produto.preco;
}

/// Os planos à venda com as opções de compra (vazias se a loja não está disponível).
typedef Vitrine = ({List<PlanoModel> planos, List<OpcaoAssinatura> opcoes, bool lojaDisponivel});

/// Regras dos planos e das assinaturas (copiado do orgnzr, com o plano da comunidade). Há dois tipos de plano,
/// cobrados separadamente: o do usuário e o de cada comunidade (assinado por quem a criou, com o id de loja da
/// comunidade). A compra é feita na loja do aparelho e só vale depois que a API a confere: a tela nunca decide o
/// plano. As compras avisadas pela loja (agora, pendentes que foram aprovadas, restauradas) são enviadas à API e
/// concluídas na loja só depois de gravadas: se a API falhar, a loja avisa de novo na próxima abertura. A API diz,
/// pelo produto e pelo id de loja, se a compra foi do usuário ou de uma comunidade.
///
/// Um só para o app (as compras podem chegar com qualquer tela aberta): [iniciar] na abertura.
class PlanoUseCase extends ChangeNotifier {
  PlanoUseCase({required this.planoRepository, required this.loja, required this.logado});

  final PlanoRepository planoRepository;
  final LojaAssinaturas loja;

  /// Há usuário logado (sem ele, a compra espera o próximo login).
  final bool Function() logado;

  StreamSubscription<List<CompraLoja>>? _assinatura;
  final _eventos = StreamController<EventoCompra>.broadcast();

  PlanoVigenteModel? _vigente;

  /// O plano do usuário (nulo até carregar, ou depois de sair da conta).
  PlanoVigenteModel? get vigente => _vigente;

  /// O que aconteceu com cada compra avisada pela loja.
  Stream<EventoCompra> get eventos => _eventos.stream;

  /// Passa a ouvir as compras da loja (uma vez). Sem loja no aparelho, não faz nada.
  void iniciar() {
    if (_assinatura != null || loja.loja == null) return;
    try {
      _assinatura = loja.compras.listen((compras) {
        for (final compra in compras) {
          unawaited(processar(compra));
        }
      });
    } catch (e) {
      Log.print('Loja indisponível: $e');
    }
  }

  /// Esquece o plano (ao sair da conta).
  void limpar() {
    _vigente = null;
    _acrescimos.clear();
    notifyListeners();
  }

  /// Carrega o plano do usuário.
  Future<Result<PlanoVigenteModel>> carregarVigente() async {
    final result = await planoRepository.vigente();
    if (result case Ok(:final value)) _atualizar(value);
    return result;
  }

  /// Carrega o plano da comunidade [comuId] (não fica guardado aqui: é da tela da comunidade).
  Future<Result<PlanoVigenteModel>> carregarComunidade(int comuId) => planoRepository.vigenteComunidade(comuId);

  /// O limite do [recurso] no plano do usuário, quando já está esgotado; nulo se ainda dá para incluir (ou se o
  /// plano não foi carregado: a API confere de novo ao gravar). O uso é o contado no aparelho ([usoLocal]) ou, sem
  /// ele, o da API mais as inclusões feitas no aparelho desde que o plano foi carregado ([registrarUso]).
  PlanoLimiteModel? limiteEsgotado(String recurso, [int? usoLocal]) {
    final limite = _vigente?.limite(recurso);
    if (limite == null) return null;
    final comUso = limite.comUso(usoLocal ?? limite.uso + (_acrescimos[recurso] ?? 0));
    return comUso.esgotado ? comUso : null;
  }

  final _acrescimos = <String, int>{};

  /// Conta uma inclusão do [recurso] feita no aparelho (anotação, capítulo com marca-texto), que a API só vê ao
  /// sincronizar; zera ao carregar o plano de novo.
  void registrarUso(String recurso) => _acrescimos[recurso] = (_acrescimos[recurso] ?? 0) + 1;

  /// Os planos à venda do [tipo] e as opções de compra na loja do aparelho (com o preço dela). Sem loja, só os planos.
  Future<Result<Vitrine>> vitrine([String tipo = kPlanoTipoUsuario]) async {
    final result = await planoRepository.planos(tipo);
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(value: final planos):
        var opcoes = <OpcaoAssinatura>[];
        var disponivel = false;
        try {
          disponivel = await loja.disponivel();
          if (disponivel) {
            final produtos = await loja.produtos([for (final p in planos) ...p.produtos]);
            // cada produto da loja vem de um plano (a mesma instância de PlanoProdutoModel)
            opcoes = [
              for (final plano in planos)
                for (final produto in produtos)
                  if (plano.produtos.contains(produto.produto)) OpcaoAssinatura(plano: plano, produto: produto),
            ]..sort(_porPeriodo);
          }
        } catch (e) {
          Log.print('Produtos da loja: $e');
          disponivel = false;
        }
        return Result.ok((planos: planos, opcoes: opcoes, lojaDisponivel: disponivel && opcoes.isNotEmpty));
    }
  }

  /// Mensal antes do anual.
  static int _porPeriodo(OpcaoAssinatura a, OpcaoAssinatura b) =>
      (a.periodo == kPlanoPeriodoMensal ? 0 : 1).compareTo(b.periodo == kPlanoPeriodoMensal ? 0 : 1);

  /// Abre a compra na loja para o plano [para] (o do usuário, por padrão; o de uma comunidade, com o id de loja
  /// dela). O resultado chega em [eventos]. Com uma assinatura já comprada na loja, a troca de período e o
  /// cancelamento são feitos na própria loja (`assinaturaJaAtiva`).
  Future<Result<void>> comprar(OpcaoAssinatura opcao, {PlanoVigenteModel? para}) async {
    final alvo = para ?? _vigente;
    if (alvo == null || alvo.contaLoja == null) {
      return Result.error(HandledException(message: 'planoNaoCarregado'));
    }
    if (alvo.assinaturaNaLoja) return Result.error(HandledException(message: 'assinaturaJaAtiva'));
    try {
      final aberta = await loja.comprar(opcao.produto, alvo.contaLoja!);
      return aberta ? const Result.ok(null) : Result.error(HandledException(message: 'compraNaoIniciada'));
    } catch (e) {
      Log.print('Compra na loja: $e');
      return Result.error(HandledException(message: 'compraNaoIniciada'));
    }
  }

  /// Pede à loja as compras já feitas (outro aparelho, reinstalação); chegam em [eventos] e a API diz de quem são.
  Future<Result<void>> restaurar() async {
    try {
      if (!await loja.disponivel()) return Result.error(HandledException(message: 'lojaIndisponivel'));
      await loja.restaurar(_vigente?.contaLoja);
      return const Result.ok(null);
    } catch (e) {
      Log.print('Restaurar compras: $e');
      return Result.error(HandledException(message: 'lojaIndisponivel'));
    }
  }

  /// Trata uma compra avisada pela loja: comprada ou restaurada vai para a API e, gravada, é concluída na loja. Já
  /// ligada a outra conta, é concluída (a loja pararia de avisar) e não vale aqui. Erro de rede ou da API: fica sem
  /// concluir, para a loja avisar de novo. Sem usuário logado, espera o próximo login.
  @visibleForTesting
  Future<void> processar(CompraLoja compra) async {
    switch (compra.situacao) {
      case SituacaoCompra.pendente:
        _eventos.add(const CompraPendente());
      case SituacaoCompra.cancelada:
        await _concluir(compra);
      case SituacaoCompra.erro:
        await _concluir(compra);
        _eventos.add(const CompraRecusada('compraNaoConcluida'));
      case SituacaoCompra.comprada || SituacaoCompra.restaurada:
        if (!logado() || compra.compra.isEmpty) return;
        final result = await planoRepository.registrar(
          loja: compra.loja,
          produto: compra.produto,
          compra: compra.compra,
        );
        switch (result) {
          case Ok(:final value):
            await _concluir(compra);
            // o plano da comunidade é da tela da comunidade; o do usuário fica aqui
            if (!value.daComunidade) _atualizar(value);
            _eventos.add(CompraConfirmada(restaurada: compra.situacao == SituacaoCompra.restaurada, vigente: value));
          case Error(:final error):
            final chave = _chave(error);
            if (chave == kPlanoAssinaturaOutraConta) await _concluir(compra);
            _eventos.add(CompraRecusada(chave));
        }
    }
  }

  Future<void> _concluir(CompraLoja compra) async {
    try {
      await loja.concluir(compra);
    } catch (e) {
      Log.print('Concluir compra: $e');
    }
  }

  void _atualizar(PlanoVigenteModel vigente) {
    _vigente = vigente;
    _acrescimos.clear();
    notifyListeners();
  }

  static String _chave(Exception error) => switch (error) {
    HandledException(:final message) => message,
    HttpServiceException(message: final message?) => message,
    _ => kDefaultAppError,
  };

  @override
  void dispose() {
    unawaited(_assinatura?.cancel());
    unawaited(_eventos.close());
    super.dispose();
  }
}
