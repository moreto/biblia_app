import 'dart:convert';

import 'package:commons/commons.dart';

import '../config/dependencies.dart';
import '../data/local/conectividade.dart';
import '../data/local/leitura_local_store.dart';
import '../data/model/traducao_model.dart';
import 'traducao_repository.dart';

/// [TraducaoRepository] que funciona sem conexão: guarda cada resposta da API no banco local e, sem conexão (ou se
/// a API falhar), devolve a última guardada. Sem isso, o app offline mostraria as chaves em vez dos textos.
///
/// O banco e a conexão vêm do `locator`; sem eles registrados (ex.: testes), usa só a API.
class TraducaoRepositoryCache implements TraducaoRepository {
  TraducaoRepositoryCache({required this.api});

  static const _chave = 'traducoes';

  final TraducaoRepository api;

  @override
  Future<Result<List<TraducaoModel>>> get() async {
    final store = locator.isRegistered<LeituraLocalStore>() ? locator<LeituraLocalStore>() : null;
    final online = !locator.isRegistered<Conectividade>() || locator<Conectividade>().online;
    if (store == null) return api.get();

    final result = online ? await api.get() : null;
    if (result case Ok<List<TraducaoModel>>(value: final traducoes)) {
      try {
        await store.salvarCache(_chave, jsonEncode(traducoes.map((t) => t.toJson()).toList()));
      } catch (error) {
        Log.print(error.toString(), name: kApp, title: 'Erro cache traduções');
      }
      return result;
    }

    try {
      final salvo = await store.lerCache(_chave);
      if (salvo != null) return Result.ok(traducaoModelFromJson(salvo));
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro cache traduções');
    }
    return result ?? Result.error(HandledException(message: 'semConexao'));
  }
}
