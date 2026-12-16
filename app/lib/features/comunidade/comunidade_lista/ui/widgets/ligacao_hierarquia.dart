import 'package:material_ui/material_ui.dart';

import '../../use_case/comunidade_lista_usecase.dart';

/// Linha de uma pessoa da liderança com a ligação visual da estrutura hierárquica (estilo organograma) à esquerda
/// do [child]:
/// - cotovelo do superior até a pessoa (até o meio da altura; a linha vertical segue para baixo se ela não for a
///   última subordinada);
/// - linhas verticais dos níveis acima que continuam ao lado dela ([LiderancaNo.linhas]);
/// - linha que desce do [child] até o fim da linha, quando ela tem subordinados.
///
/// O [child] começa em [inicio] + [recuo] × nível. A coluna de cada nível fica no meio do recuo, então a linha que
/// desce de uma pessoa passa por baixo do começo do [child] dela. [margemInferior] é o espaço vazio abaixo do
/// [child] (margem do card), por onde a linha dos subordinados sai.
class LigacaoHierarquia extends StatelessWidget {
  const LigacaoHierarquia({
    super.key,
    required this.no,
    required this.child,
    this.inicio = 16,
    this.recuo = 20,
    this.margemInferior = 4,
  });

  final LiderancaNo no;
  final Widget child;
  final double inicio;
  final double recuo;
  final double margemInferior;

  /// Espessura das linhas.
  static const espessura = 1.5;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    // Pintado por trás da linha inteira: o card cobre o que passa por baixo dele.
    child: CustomPaint(
      painter: _LigacaoPainter(
        no: no,
        inicio: inicio,
        recuo: recuo,
        margemInferior: margemInferior,
        cor: Theme.of(context).colorScheme.outline,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: inicio + recuo * no.nivel),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class _LigacaoPainter extends CustomPainter {
  _LigacaoPainter({
    required this.no,
    required this.inicio,
    required this.recuo,
    required this.margemInferior,
    required this.cor,
  });

  final LiderancaNo no;
  final double inicio;
  final double recuo;
  final double margemInferior;
  final Color cor;

  /// Coluna (x) do nível [nivel] (1 = subordinados de quem está no topo).
  double _coluna(int nivel) => inicio + (nivel - 1) * recuo + recuo / 2;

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
      canvas.drawLine(Offset(x, meio), Offset(inicio + recuo * no.nivel, meio), tinta);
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
      old.inicio != inicio ||
      old.recuo != recuo ||
      old.margemInferior != margemInferior;
}
