import 'dart:typed_data';

import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_imagem_model.dart';
import '../use_case/comunidade_imagem_usecase.dart';

/// Cria o estado das imagens da comunidade `comuId` (a seção descarta ao sair da tela).
typedef CriarComunidadeImagens = ComunidadeImagemViewmodel Function(int comuId);

/// Imagem a adicionar: da galeria ou da [camera]; [pedirTexto] pergunta o texto opcional antes do envio (nulo: a
/// pessoa desistiu).
typedef ComunidadeImagemPedido = ({bool camera, Future<String?> Function(Uint8List bytes) pedirTexto});

/// Estado das imagens da comunidade [comuId]: [carregarCommand] carrega ([dados]; nulo até dar certo). Toda alteração
/// que dá certo ([adicionarCommand], [capaCommand], [textoCommand], [excluirCommand]) recarrega.
class ComunidadeImagemViewmodel extends ChangeNotifier {
  ComunidadeImagemViewmodel({required this.comunidadeImagemUseCase, required this.comuId});

  final ComunidadeImagemUseCase comunidadeImagemUseCase;
  final int comuId;

  late final carregarCommand = Command0<void>(_carregar);

  /// Escolhe e envia; `Ok(null)` se a pessoa desistiu.
  late final adicionarCommand = Command1<ComunidadeImagemModel?, ComunidadeImagemPedido>((pedido) async {
    final result = await comunidadeImagemUseCase.adicionar(
      comuId,
      camera: pedido.camera,
      pedirTexto: pedido.pedirTexto,
    );
    if (result case Ok(value: _?)) await _carregar();
    return result;
  });
  late final capaCommand = Command1<void, ({ComunidadeImagemModel imagem, bool capa})>(
    (p) => _recarregarDepois(comunidadeImagemUseCase.definirCapa(p.imagem, capa: p.capa)),
  );
  late final textoCommand = Command1<void, ({ComunidadeImagemModel imagem, String texto})>(
    (p) => _recarregarDepois(comunidadeImagemUseCase.alterarTexto(p.imagem, p.texto)),
  );
  late final excluirCommand = Command1<void, ComunidadeImagemModel>(
    (imagem) => _recarregarDepois(comunidadeImagemUseCase.excluir(imagem)),
  );

  List<Command> get alteracoes => [adicionarCommand, capaCommand, textoCommand, excluirCommand];

  bool get gravando => alteracoes.any((c) => c.running);

  ComunidadeImagensModel? _dados;
  ComunidadeImagensModel? get dados => _dados;

  bool get podeAdicionar => comunidadeImagemUseCase.seletorArquivo != null;

  /// Imagens no plano da comunidade: nulo = sem limite (ou ainda não carregou), 0 = indisponível.
  int? get limite => _dados?.limite;

  /// A comunidade chegou ao limite de imagens do plano.
  bool get noLimite => switch (_dados) {
    final dados? => ComunidadeImagemUseCase.noLimite(dados),
    null => false,
  };

  bool _descartado = false;

  Future<Result<void>> _carregar() async {
    final result = await comunidadeImagemUseCase.listar(comuId);
    if (result case Ok(:final value)) _dados = value;
    if (!_descartado) notifyListeners();
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(:final error) => Result.error(error),
    };
  }

  Future<Result<void>> _recarregarDepois(Future<Result<void>> acao) async {
    final result = await acao;
    if (result is Ok) await _carregar();
    return result;
  }

  @override
  void dispose() {
    _descartado = true;
    for (final command in [carregarCommand, ...alteracoes]) {
      command.dispose();
    }
    super.dispose();
  }
}
