import 'package:material_ui/material_ui.dart';

import '../../use_case/comunidade_lista_usecase.dart';

/// Linha de uma pessoa da liderança com a ligação visual da estrutura hierárquica (estilo organograma) à esquerda
/// do [child]:
/// - cotovelo do superior até a pessoa (até o meio da altura; a linha vertical segue para baixo se ela não for a
///   última subordinada);
/// - linhas verticais dos níveis acima que continuam ao lado dela ([LiderancaNo.linhas]);
/// - linha que desce do [child] até o fim da linha, quando ela tem subordinados.
///
/// Posições: no topo (nível 0) o [child] começa em [inicio]. A linha do nível 1 fica em [primeiraColuna] e a de cada
/// nível seguinte [recuo] à direita; o [child] de um nível começa [cotovelo] depois da coluna dele. Sem
/// [primeiraColuna] e [cotovelo], a coluna fica no meio do recuo e o [child] começa em [inicio] + [recuo] × nível
/// (a linha que desce de uma pessoa passa por baixo do começo do [child] dela). Para a linha sair de baixo do ícone
/// do card do superior (como na tela de menus), use a coluna no centro do ícone. [margemInferior] é o espaço vazio
/// abaixo do [child] (margem do card), por onde a linha dos subordinados sai.
///
/// Linhas na cor `outlineVariant` do tema, com [espessura], como os conectores da tela de menus.
class LigacaoHierarquia extends StatelessWidget {
  const LigacaoHierarquia({
    super.key,
    required this.no,
    required this.child,
    this.inicio = 16,
    this.recuo = 20,
    this.margemInferior = 4,
    this.primeiraColuna,
    this.cotovelo,
  });

  final LiderancaNo no;
  final Widget child;
  final double inicio;
  final double recuo;
  final double margemInferior;
  final double? primeiraColuna;
  final double? cotovelo;

  /// Espessura das linhas (a mesma dos conectores da tela de menus).
  static const espessura = 2.0;

  /// Coluna (x) da linha do nível [nivel] (1 = subordinados de quem está no topo).
  double coluna(int nivel) => (primeiraColuna ?? inicio + recuo / 2) + (nivel - 1) * recuo;

  /// Começo (x) do [child] no nível [nivel].
  double esquerda(int nivel) => nivel == 0 ? inicio : coluna(nivel) + (cotovelo ?? recuo / 2);

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    // Pintado por trás da linha inteira: o card cobre o que passa por baixo dele.
    child: CustomPaint(
      painter: _LigacaoPainter(
        no: no,
        ligacao: this,
        margemInferior: margemInferior,
        cor: Theme.of(context).colorScheme.outlineVariant,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: esquerda(no.nivel)),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class _LigacaoPainter extends CustomPainter {
  _LigacaoPainter({required this.no, required this.ligacao, required this.margemInferior, required this.cor});

  final LiderancaNo no;
  final LigacaoHierarquia ligacao;
  final double margemInferior;
  final Color cor;

  double _coluna(int nivel) => ligacao.coluna(nivel);

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = cor
      ..strokeWidth = LigacaoHierarquia.espessura
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final altura = size.height;
    final meio = altura / 2;

    // níveis acima que continuam ao lado
    for (var nivel = 1; nivel < no.nivel; nivel++) {
      if (nivel - 1 < no.linhas.length && no.linhas[nivel - 1]) {
        final x = _coluna(nivel);
        canvas.drawLine(Offset(x, 0), Offset(x, altura), tinta);
      }
    }

    // cotovelo do superior até esta pessoa
    if (no.nivel > 0) {
      final x = _coluna(no.nivel);
      canvas.drawLine(Offset(x, 0), Offset(x, no.ultimo ? meio : altura), tinta);
      canvas.drawLine(Offset(x, meio), Offset(ligacao.esquerda(no.nivel), meio), tinta);
    }

    // linha que desce até os subordinados, saindo de baixo do child
    if (no.temSubordinados) {
      final x = _coluna(no.nivel + 1);
      canvas.drawLine(Offset(x, altura - margemInferior), Offset(x, altura), tinta);
    }
  }

  @override
  bool shouldRepaint(_LigacaoPainter old) =>
      old.no != no ||
      old.cor != cor ||
      old.ligacao.inicio != ligacao.inicio ||
      old.ligacao.recuo != ligacao.recuo ||
      old.ligacao.primeiraColuna != ligacao.primeiraColuna ||
      old.ligacao.cotovelo != ligacao.cotovelo ||
      old.margemInferior != margemInferior;
}
