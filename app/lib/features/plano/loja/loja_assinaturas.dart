import '../../../data/model/plano/plano_model.dart';

/// Um produto de assinatura como a loja do aparelho o oferece: o produto do plano e o preço no país do usuário.
class ProdutoLoja {
  const ProdutoLoja({required this.produto, required this.preco, this.detalhes});

  final PlanoProdutoModel produto;

  /// Preço formatado pela loja (ex.: `R$ 9,90`).
  final String preco;

  /// O produto da biblioteca da loja, usado na compra.
  final Object? detalhes;
}

/// Situação de uma compra que a loja avisou.
enum SituacaoCompra {
  /// Esperando o pagamento (boleto, aprovação dos pais).
  pendente,

  /// Comprada agora.
  comprada,

  /// Já comprada antes (restaurar as compras).
  restaurada,

  /// A pessoa desistiu.
  cancelada,

  /// A loja recusou.
  erro,
}

/// Uma compra avisada pela loja: o produto e o id que a API confere (Google: purchaseToken; Apple: id da transação).
class CompraLoja {
  const CompraLoja({
    required this.loja,
    required this.produto,
    required this.compra,
    required this.situacao,
    this.origem,
  });

  final String loja;
  final String produto;
  final String compra;
  final SituacaoCompra situacao;

  /// O aviso original da biblioteca da loja, para concluir a compra.
  final Object? origem;
}

/// A loja do aparelho (Google Play no Android, App Store no iOS). Injetável nos testes.
abstract class LojaAssinaturas {
  /// [kPlanoLojaGoogle] ou [kPlanoLojaApple]; nula onde não há loja (web, desktop).
  String? get loja;

  /// A loja está disponível (instalada, com conta).
  Future<bool> disponivel();

  /// Os [produtos] desta loja como ela os oferece (os que a loja não conhece ficam de fora).
  Future<List<ProdutoLoja>> produtos(List<PlanoProdutoModel> produtos);

  /// Abre a compra na loja; o resultado chega em [compras]. [contaLoja] liga a compra ao usuário ou à comunidade.
  Future<bool> comprar(ProdutoLoja produto, String contaLoja);

  /// Pede à loja as compras já feitas; chegam em [compras] como [SituacaoCompra.restaurada].
  Future<void> restaurar(String? contaLoja);

  /// As compras avisadas pela loja (também as de antes, ainda não concluídas, ao abrir o app).
  Stream<List<CompraLoja>> get compras;

  /// Conclui a compra na loja, depois de gravada na API (sem isso, a loja avisa de novo e o Google reembolsa).
  Future<void> concluir(CompraLoja compra);
}
