import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../../data/model/plano/plano_model.dart';
import 'loja_assinaturas.dart';

/// A loja do aparelho pelo `in_app_purchase`: Google Play Billing no Android e StoreKit 2 no iOS.
class LojaAssinaturasImpl implements LojaAssinaturas {
  InAppPurchase get _iap => InAppPurchase.instance;

  @override
  String? get loja => Platform.isAndroid
      ? kPlanoLojaGoogle
      : Platform.isIOS
      ? kPlanoLojaApple
      : null;

  @override
  Future<bool> disponivel() async => loja != null && await _iap.isAvailable();

  @override
  Future<List<ProdutoLoja>> produtos(List<PlanoProdutoModel> produtos) async {
    final daLoja = produtos.where((p) => p.loja == loja).toList();
    if (daLoja.isEmpty) return const [];
    final resposta = await _iap.queryProductDetails(daLoja.map((p) => p.produto).toSet());
    final encontrados = <ProdutoLoja>[];
    for (final produto in daLoja) {
      final detalhes = resposta.productDetails.where((d) => d.id == produto.produto).toList();
      final ProductDetails? escolhido;
      if (produto.planoBase case final base?) {
        // no Google, um item por oferta de cada plano básico: vale a oferta básica (sem `offerId`) do plano
        final ofertas = detalhes.whereType<GooglePlayProductDetails>().where((d) {
          final oferta = d.productDetails.subscriptionOfferDetails?[d.subscriptionIndex ?? 0];
          return oferta?.basePlanId == base;
        }).toList();
        escolhido =
            ofertas
                .where((d) => d.productDetails.subscriptionOfferDetails![d.subscriptionIndex!].offerId == null)
                .firstOrNull ??
            ofertas.firstOrNull;
      } else {
        escolhido = detalhes.firstOrNull;
      }
      if (escolhido != null) {
        encontrados.add(ProdutoLoja(produto: produto, preco: escolhido.price, detalhes: escolhido));
      }
    }
    return encontrados;
  }

  @override
  Future<bool> comprar(ProdutoLoja produto, String contaLoja) {
    final detalhes = produto.detalhes! as ProductDetails;
    final param = detalhes is GooglePlayProductDetails
        ? GooglePlayPurchaseParam(productDetails: detalhes, applicationUserName: contaLoja)
        : PurchaseParam(productDetails: detalhes, applicationUserName: contaLoja);
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<void> restaurar(String? contaLoja) => _iap.restorePurchases(applicationUserName: contaLoja);

  @override
  Stream<List<CompraLoja>> get compras => _iap.purchaseStream.map(
    (lista) => [
      for (final d in lista)
        CompraLoja(
          loja: loja ?? '',
          produto: d.productID,
          // Google: o purchaseToken; Apple: o id da transação
          compra: loja == kPlanoLojaGoogle ? d.verificationData.serverVerificationData : (d.purchaseID ?? ''),
          situacao: switch (d.status) {
            PurchaseStatus.pending => SituacaoCompra.pendente,
            PurchaseStatus.purchased => SituacaoCompra.comprada,
            PurchaseStatus.restored => SituacaoCompra.restaurada,
            PurchaseStatus.canceled => SituacaoCompra.cancelada,
            PurchaseStatus.error => SituacaoCompra.erro,
          },
          origem: d,
        ),
    ],
  );

  @override
  Future<void> concluir(CompraLoja compra) async {
    final origem = compra.origem;
    if (origem is PurchaseDetails && origem.pendingCompletePurchase) await _iap.completePurchase(origem);
  }
}
