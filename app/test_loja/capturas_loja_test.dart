// Capturas de tela para a página do app no Google Play.
//
// Não faz parte da suíte (`flutter test` só roda `test/`). Para gerar:
//   flutter test test_loja/capturas_loja_test.dart
// As imagens (1080 × 1920, PNG) e o gráfico de recursos (1024 × 500) vão para `files/loja/<idioma>/` (pt_br, en_us e
// es_es), na raiz do repositório.
//
// Os textos do app vêm de `test_loja/traducoes.json`, uma cópia de `public.traducao` (o banco da API). Para atualizar:
//   psql -Atc "select json_agg(json_build_object('tradChave',trad_chave,'tradPtBr',trad_pt_br,
//     'tradEsEs',coalesce(trad_es_es,''),'tradEnUs',coalesce(trad_en_us,'')) order by trad_chave)
//     from public.traducao" > test_loja/traducoes.json
//
// As telas são as do app, com dados de exemplo dos repositórios em memória; a legenda e a moldura do celular são só da
// imagem da loja. Os versículos são de versões de domínio público que o app oferece: Tradução Brasileira (pt), King
// James Version (en) e Reina-Valera 1909 (es).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/config/anotacao_leitura.dart';
import 'package:app/config/marca_texto.dart';
import 'package:app/data/model/biblia/capitulo_lido_model.dart';
import 'package:app/data/model/biblia/indice_capitulo_model.dart';
import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/testamento_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/data/model/biblia/versiculo_indicacao_model.dart';
import 'package:app/data/model/biblia/versiculo_texto_model.dart';
import 'package:app/data/model/dashboard/dashboard_card_model.dart';
import 'package:app/data/model/menu/menu_model.dart';
import 'package:app/data/model/musica/musica_model.dart';
import 'package:app/data/model/oracao/oracao_model.dart';
import 'package:app/data/model/traducao_model.dart';
import 'package:app/data/model/versiculo/versiculo_model.dart';
import 'package:app/data/model/versiculo/versiculo_reacao_model.dart';
import 'package:app/features/anotacoes/ui/minhas_anotacoes_view.dart';
import 'package:app/features/anotacoes/ui/minhas_anotacoes_viewmodel.dart';
import 'package:app/features/anotacoes/use_case/minhas_anotacoes_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/biblia/biblia_leitura/ui/biblia_leitura_view.dart';
import 'package:app/features/biblia/biblia_leitura/ui/biblia_leitura_viewmodel.dart';
import 'package:app/features/biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_repository.dart';
import 'package:app/features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_usuario_repository.dart';
import 'package:app/features/biblia/biblia_leitura/versiculo_indicacao/use_case/versiculo_indicacao_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/versiculo_indicacao/use_case/versiculo_indicacao_usuario_usecase.dart';
import 'package:app/features/dashboard/repository/dashboard_repository.dart';
import 'package:app/features/dashboard/ui/dashboard_view.dart';
import 'package:app/features/dashboard/ui/dashboard_viewmodel.dart';
import 'package:app/features/dashboard/use_case/dashboard_usecase.dart';
import 'package:app/features/dashboard/widgets/anotacoes/ui/anotacoes_resumo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/historico_leitura/ui/historico_resumo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/marcacoes/ui/marcacoes_resumo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/marcacoes/use_case/marcacoes_resumo_usecase.dart';
import 'package:app/features/dashboard/widgets/musica/repository/musica_repository.dart';
import 'package:app/features/dashboard/widgets/musica/ui/musica_viewmodel.dart';
import 'package:app/features/dashboard/widgets/musica/use_case/musica_usecase.dart';
import 'package:app/features/dashboard/widgets/oracao/repository/oracao_repository.dart';
import 'package:app/features/dashboard/widgets/oracao/ui/oracao_viewmodel.dart';
import 'package:app/features/dashboard/widgets/oracao/use_case/oracao_usecase.dart';
import 'package:app/features/dashboard/widgets/versiculo/repository/versiculo_repository.dart';
import 'package:app/features/dashboard/widgets/versiculo/ui/versiculo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/versiculo/use_case/versiculo_usecase.dart';
import 'package:app/features/dashboard/widgets/versiculo_reacao/repository/versiculo_reacao_repository.dart';
import 'package:app/features/dashboard/widgets/versiculo_reacao/use_case/versiculo_reacao_usecase.dart';
import 'package:app/features/historico_leitura/repository/historico_leitura_repository.dart';
import 'package:app/features/historico_leitura/ui/historico_leitura_view.dart';
import 'package:app/features/historico_leitura/ui/historico_leitura_viewmodel.dart';
import 'package:app/features/historico_leitura/use_case/historico_leitura_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Tamanho final da imagem (9:16, o formato de celular do Google Play).
const _imagem = Size(1080, 1920);

/// Densidade da imagem: a área lógica fica 432 × 768.
const _densidade = 2.5;

/// Tamanho lógico da tela do celular mostrada dentro da moldura.
const _tela = Size(390, 844);

/// Agora das capturas: domingo, 13/12/2026, 8h.
final _agora = DateTime(2026, 12, 13, 8);

/// Pasta das imagens, a partir de `app/`.
const _saida = '../files/loja';

/// Ícone do app (o da App Store, 1024 × 1024), a partir de `app/`.
const _icone = 'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png';

/// Um idioma das capturas: a pasta das imagens, o locale do app, a posição nas traduções de [_traducoes] e a versão da
/// Bíblia mostrada (uma de domínio público, no idioma).
class _Idioma {
  const _Idioma(this.pasta, this.locale, this.indice, this.versao);

  final String pasta;
  final Locale locale;

  /// 0 = português (o texto original), 1 = inglês, 2 = espanhol.
  final int indice;
  final VersaoModel versao;
}

const _idiomas = [
  _Idioma(
    'pt_br',
    Locale('pt', 'BR'),
    0,
    VersaoModel(versaId: 19, versaCodigo: 'TB', versaNome: 'Tradução Brasileira (pt)', versaIdioma: 'pt'),
  ),
  _Idioma(
    'en_us',
    Locale('en', 'US'),
    1,
    VersaoModel(versaId: 20, versaCodigo: 'KJV', versaNome: 'King James Version (en)', versaIdioma: 'en'),
  ),
  _Idioma(
    'es_es',
    Locale('es', 'ES'),
    2,
    VersaoModel(versaId: 21, versaCodigo: 'RV1909', versaNome: 'Reina-Valera 1909 (es)', versaIdioma: 'es'),
  ),
];

/// O idioma da captura em andamento.
var _atual = _idiomas.first;

/// Textos do app (`public.traducao`), lidos uma vez.
late final List<TraducaoModel> _textosApp;

List<TraducaoModel> _lerTextos() => [
  for (final item in jsonDecode(File('test_loja/traducoes.json').readAsStringSync()) as List)
    TraducaoModel.fromJson(item as Map<String, dynamic>),
];

/// Legendas e dados de exemplo: o texto em português e as traduções para inglês e espanhol.
const Map<String, List<String>> _traducoes = {
  'Leia a Bíblia mesmo sem internet, ore, anote e cresça na fé todos os dias.': [
    'Read the Bible even offline, pray, take notes and grow in faith every day.',
    'Lea la Biblia incluso sin internet, ore, anote y crezca en la fe cada día.',
  ],
  'Seu companheiro\ndiário na fé': ['Your daily\ncompanion in faith', 'Su compañero\ndiario en la fe'],
  'Oração, versículo e música\npara começar o dia': [
    'A prayer, a verse and a song\nto start your day',
    'Oración, versículo y música\npara empezar el día',
  ],
  'Leia no seu\nritmo': ['Read at your\nown pace', 'Lea a su\nritmo'],
  'Marca-texto, anotações e leitura\nmesmo sem internet': [
    'Highlights, notes and reading\neven offline',
    'Marcador, anotaciones y lectura\nincluso sin internet',
  ],
  'Guarde o que tocou\nseu coração': ['Keep what touched\nyour heart', 'Guarde lo que tocó\nsu corazón'],
  'Anotações com tags,\ntodas num só lugar': [
    'Notes with tags,\nall in one place',
    'Anotaciones con etiquetas,\ntodas en un solo lugar',
  ],
  'Acompanhe sua\ncaminhada': ['Follow your\njourney', 'Siga su\ncamino'],
  'Capítulos lidos e o progresso\nde cada livro': [
    'Chapters read and the progress\nof each book',
    'Capítulos leídos y el progreso\nde cada libro',
  ],
  // dados de exemplo
  'Pai Nosso': ['Our Father', 'Padre Nuestro'],
  'Pai nosso, que estais nos céus, santificado seja o vosso nome; venha a nós o vosso reino; seja feita a vossa vontade, assim na terra como no céu. O pão nosso de cada dia nos dai hoje; perdoai-nos as nossas ofensas, assim como nós perdoamos a quem nos tem ofendido; e não nos deixeis cair em tentação, mas livrai-nos do mal. Amém.':
      [
        'Our Father, who art in heaven, hallowed be thy name; thy kingdom come; thy will be done on earth as it is in heaven. Give us this day our daily bread; and forgive us our trespasses, as we forgive those who trespass against us; and lead us not into temptation, but deliver us from evil. Amen.',
        'Padre nuestro, que estás en el cielo, santificado sea tu nombre; venga a nosotros tu reino; hágase tu voluntad en la tierra como en el cielo. Danos hoy nuestro pan de cada día; perdona nuestras ofensas, como también nosotros perdonamos a los que nos ofenden; no nos dejes caer en la tentación, y líbranos del mal. Amén.',
      ],
  'Composta por Pete Seeger com a letra tirada quase inteiramente de Eclesiastes 3 ("tudo tem o seu tempo determinado"), acrescentando apenas o título e o verso final pedindo paz.':
      [
        'Written by Pete Seeger with lyrics taken almost entirely from Ecclesiastes 3 ("to every thing there is a season"), adding only the title and the final line asking for peace.',
        'Compuesta por Pete Seeger con la letra tomada casi por completo de Eclesiastés 3 ("todo tiene su tiempo"), añadiendo solo el título y el verso final que pide paz.',
      ],
  'Fé': ['Faith', 'Fe'],
  'Gratidão': ['Gratitude', 'Gratitud'],
  'Oração': ['Prayer', 'Oración'],
  'Deus cuida de mim em cada detalhe.': ['God takes care of me in every detail.', 'Dios cuida de mí en cada detalle.'],
  'Mesmo nos dias difíceis, Ele está comigo.': [
    'Even on hard days, He is with me.',
    'Incluso en los días difíciles, Él está conmigo.',
  ],
  'O amor de Deus é para todos. Compartilhar com o grupo no domingo.': [
    'God\'s love is for everyone. Share it with the group on Sunday.',
    'El amor de Dios es para todos. Compartirlo con el grupo el domingo.',
  ],
  'Confiar mesmo quando eu não entendo tudo.': [
    'Trust even when I don\'t understand everything.',
    'Confiar incluso cuando no lo entiendo todo.',
  ],
  'Força para a semana de provas.': ['Strength for exam week.', 'Fuerza para la semana de exámenes.'],
};

/// [pt] no idioma da captura em andamento.
String _t(String pt) {
  if (_atual.indice == 0) return pt;
  final traducao = _traducoes[pt];
  if (traducao == null) throw StateError('Sem tradução: $pt');
  return traducao[_atual.indice - 1];
}

/// Um texto da Bíblia por idioma da captura: [pt] (Tradução Brasileira), [en] (KJV) e [es] (Reina-Valera 1909).
String _b(String pt, String en, String es) => [pt, en, es][_atual.indice];

Future<void> _carregarFontes() async {
  final raiz = Platform.environment['FLUTTER_ROOT']!;
  final fontes = '$raiz/bin/cache/artifacts/material_fonts';
  Future<void> carregar(String familia, List<String> arquivos) async {
    final loader = FontLoader(familia);
    for (final arquivo in arquivos) {
      final bytes = File(arquivo).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  const roboto = ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf', 'Roboto-Light.ttf'];
  await carregar('Roboto', [for (final f in roboto) '$fontes/$f']);
  await carregar('MaterialIcons', ['$fontes/MaterialIcons-Regular.otf']);

  // Os ícones do app (flutter_material_design_icons), do pacote no pub cache.
  final pacote = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())['packages'] as List;
  final mdi = pacote.firstWhere((p) => p['name'] == 'flutter_material_design_icons')['rootUri'] as String;
  await carregar('packages/flutter_material_design_icons/Material Design Icons', [
    '${Uri.parse(mdi).toFilePath()}/assets/materialdesignicons-webfont.ttf',
  ]);
}

/// O tema claro do app com o Roboto na interface. No aparelho, o estilo sem família usa a fonte do sistema (o Roboto,
/// no Android); no teste, usaria a fonte de blocos.
final ThemeData _tema = () {
  final t = AppTheme.light;
  TextTheme roboto(TextTheme tt) => tt.apply(fontFamily: 'Roboto');
  TextStyle? r(TextStyle? s) => s?.copyWith(fontFamily: 'Roboto');
  ButtonStyle? b(ButtonStyle? s) => s?.copyWith(textStyle: WidgetStatePropertyAll(r(s.textStyle?.resolve({}))));
  return t.copyWith(
    textTheme: roboto(t.textTheme),
    primaryTextTheme: roboto(t.primaryTextTheme),
    appBarTheme: t.appBarTheme.copyWith(titleTextStyle: r(t.appBarTheme.titleTextStyle ?? t.textTheme.titleLarge)),
    filledButtonTheme: FilledButtonThemeData(style: b(t.filledButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: b(t.outlinedButtonTheme.style)),
    textButtonTheme: TextButtonThemeData(style: b(t.textButtonTheme.style)),
    chipTheme: t.chipTheme.copyWith(labelStyle: r(t.chipTheme.labelStyle ?? t.textTheme.labelLarge)),
    navigationBarTheme: t.navigationBarTheme.copyWith(
      labelTextStyle: WidgetStatePropertyAll(
        r(t.navigationBarTheme.labelTextStyle?.resolve({}) ?? t.textTheme.labelMedium),
      ),
    ),
    listTileTheme: t.listTileTheme.copyWith(
      titleTextStyle: r(t.listTileTheme.titleTextStyle ?? t.textTheme.bodyLarge),
      subtitleTextStyle: r(t.listTileTheme.subtitleTextStyle ?? t.textTheme.bodyMedium),
    ),
    inputDecorationTheme: t.inputDecorationTheme.copyWith(
      labelStyle: r(t.inputDecorationTheme.labelStyle),
      hintStyle: r(t.inputDecorationTheme.hintStyle),
    ),
  );
}();

class _Localizacoes extends LocalizationsDelegate<AppLocalizations> {
  const _Localizacoes();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale: locale, translations: _textosApp));

  @override
  bool shouldReload(_Localizacoes old) => false;
}

/// O app com o tema e os textos do idioma da captura, e a tela do celular do tamanho de [_tela]. As telas que navegam
/// (`context.push`) precisam do GoRouter acima delas.
Widget _app(Widget tela) => MaterialApp.router(
  debugShowCheckedModeBanner: false,
  theme: _tema,
  themeMode: ThemeMode.light,
  localizationsDelegates: const [_Localizacoes(), ...GlobalMaterialLocalizations.delegates],
  supportedLocales: AppLocalizations.supportedLocales,
  locale: _atual.locale,
  routerConfig: GoRouter(
    routes: [GoRoute(path: '/', builder: (context, state) => tela)],
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      size: _tela,
      devicePixelRatio: _densidade,
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      viewPadding: const EdgeInsets.only(top: 32, bottom: 16),
      textScaler: TextScaler.noScaling,
    ),
    child: child!,
  ),
);

/// O fundo das imagens: o azul-marinho do ícone, mais claro no alto.
const _fundo = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B2C4E), AppColors.brandNavy],
  ),
);

/// O celular com a [tela], de largura [largura] e borda [borda], com a barra de status por cima.
Widget _celular({required Widget tela, required double largura, required double borda, required double raio}) =>
    DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF05101F),
        borderRadius: BorderRadius.circular(raio),
        border: Border.all(color: AppColors.brandGold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 30, offset: const Offset(0, 14)),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(borda),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(raio - borda),
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: SizedBox.fromSize(
              size: _tela,
              child: Stack(
                children: [
                  Positioned.fill(child: _app(tela)),
                  const _BarraDeStatus(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

/// A imagem da loja: fundo azul-marinho, legenda em cima (título em dourado) e o celular com a tela, cortado embaixo.
class _Moldura extends StatelessWidget {
  const _Moldura({required this.titulo, required this.subtitulo, required this.tela});

  final String titulo;
  final String subtitulo;
  final Widget tela;

  @override
  Widget build(BuildContext context) {
    const larguraCelular = 330.0;
    const borda = 10.0;
    const escala = (larguraCelular - 2 * borda) / 390;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: _fundo,
        child: Stack(
          children: [
            Positioned(
              left: 28,
              right: 28,
              top: 44,
              child: Column(
                children: [
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      color: AppColors.brandGold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    subtitulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.brandParchment.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 186,
              left: (432 - larguraCelular) / 2,
              width: larguraCelular,
              height: _tela.height * escala + 2 * borda,
              child: _celular(tela: tela, largura: larguraCelular, borda: borda, raio: 44),
            ),
          ],
        ),
      ),
    );
  }
}

/// A barra de status do celular (hora, sinal e bateria).
class _BarraDeStatus extends StatelessWidget {
  const _BarraDeStatus();

  @override
  Widget build(BuildContext context) {
    const cor = Color(0xFF1C1C1A);
    return const Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 32,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              Text(
                '8:00',
                style: TextStyle(fontFamily: 'Roboto', fontSize: 14, fontWeight: FontWeight.w600, color: cor),
              ),
              Spacer(),
              Icon(Icons.signal_cellular_alt_rounded, size: 16, color: cor),
              SizedBox(width: 4),
              Icon(Icons.wifi_rounded, size: 16, color: cor),
              SizedBox(width: 4),
              Icon(Icons.battery_full_rounded, size: 16, color: cor),
            ],
          ),
        ),
      ),
    );
  }
}

/// Monta a imagem, espera a tela carregar, roda [preparar] e grava o PNG.
Future<void> _capturar(
  WidgetTester tester, {
  required String arquivo,
  required String titulo,
  required String subtitulo,
  required Widget tela,
  Future<void> Function()? preparar,
}) async {
  tester.view.physicalSize = _imagem;
  tester.view.devicePixelRatio = _densidade;
  addTearDown(tester.view.reset);
  final chave = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: chave,
      child: _Moldura(titulo: titulo, subtitulo: subtitulo, tela: tela),
    ),
  );
  await tester.pumpAndSettle();
  if (preparar != null) {
    await preparar();
    await tester.pumpAndSettle();
  }
  await _gravar(tester, chave, arquivo, _densidade);
}

/// Grava o PNG do [RepaintBoundary] de [chave] na pasta do idioma.
Future<void> _gravar(WidgetTester tester, GlobalKey chave, String arquivo, double densidade) async {
  final limite = chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final imagem = await limite.toImage(pixelRatio: densidade);
    final bytes = await imagem.toByteData(format: ui.ImageByteFormat.png);
    final pasta = Directory('$_saida/${_atual.pasta}')..createSync(recursive: true);
    File('${pasta.path}/$arquivo').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Tamanho do gráfico de recursos do Google Play (o destaque da página).
const _grafico = Size(1024, 500);

/// Densidade do gráfico: a área lógica fica 512 × 250.
const _densidadeGrafico = 2.0;

/// O gráfico de recursos: ícone, nome e a descrição breve à esquerda; o celular com [tela] à direita, cortado embaixo.
Future<void> _graficoRecursos(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = _grafico;
  tester.view.devicePixelRatio = _densidadeGrafico;
  addTearDown(tester.view.reset);
  final icone = MemoryImage(File(_icone).readAsBytesSync());
  final chave = GlobalKey();
  const larguraCelular = 200.0;
  const borda = 7.0;
  await tester.pumpWidget(
    RepaintBoundary(
      key: chave,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DecoratedBox(
          decoration: _fundo,
          child: Stack(
            children: [
              Positioned(
                left: 32,
                top: 0,
                bottom: 0,
                width: 235,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image(image: icone, width: 56, height: 56),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Bíblia\nRevelata',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 27,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: AppColors.brandGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _t('Leia a Bíblia mesmo sem internet, ore, anote e cresça na fé todos os dias.'),
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandParchment.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 30,
                right: 36,
                width: larguraCelular,
                height: _tela.height * (larguraCelular - 2 * borda) / _tela.width + 2 * borda,
                child: _celular(tela: tela, largura: larguraCelular, borda: borda, raio: 28),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => precacheImage(icone, chave.currentContext!));
  await tester.pumpAndSettle();
  await _gravar(tester, chave, 'grafico_recursos.png', _densidadeGrafico);
}

// ---------------------------------------------------------------- dados de exemplo

/// Os livros mostrados (os nomes vêm da API, em português).
const _salmos = LivroModel(livrId: 19, testId: 1, livrNome: 'Salmos', livrAbrev: 'Sl', livrCapituloCount: 150);
const _proverbios = LivroModel(livrId: 20, testId: 1, livrNome: 'Provérbios', livrAbrev: 'Pv', livrCapituloCount: 31);
const _genesis = LivroModel(livrId: 1, testId: 1, livrNome: 'Gênesis', livrAbrev: 'Gn', livrCapituloCount: 50);
const _mateus = LivroModel(livrId: 40, testId: 2, livrNome: 'Mateus', livrAbrev: 'Mt', livrCapituloCount: 28);
const _joao = LivroModel(livrId: 43, testId: 2, livrNome: 'João', livrAbrev: 'Jo', livrCapituloCount: 21);
const _filipenses = LivroModel(livrId: 50, testId: 2, livrNome: 'Filipenses', livrAbrev: 'Fp', livrCapituloCount: 4);
const _livros = [_genesis, _salmos, _proverbios, _mateus, _joao, _filipenses];

/// Salmo 23 na versão do idioma.
List<String> get _salmo23 => [
  _b(
    'Jeová é o meu pastor; nada me faltará.',
    'A Psalm of David. The LORD is my shepherd; I shall not want.',
    'Salmo de David. Jehová es mi pastor; nada me faltará.',
  ),
  _b(
    'Faz-me repousar em pastos verdejantes; conduz-me às águas de descanso.',
    'He maketh me to lie down in green pastures: he leadeth me beside the still waters.',
    'En lugares de delicados pastos me hará yacer: junto á aguas de reposo me pastoreará.',
  ),
  _b(
    'Ele refrigera a minha alma, guia-me nas veredas da justiça por amor do seu nome.',
    'He restoreth my soul: he leadeth me in the paths of righteousness for his name’s sake.',
    'Confortará mi alma; guiaráme por sendas de justicia por amor de su nombre.',
  ),
  _b(
    'Ainda que eu ande pelo vale da sombra da morte, não recearei mal algum, porque tu és comigo. O teu cajado e o teu bordão, eles me confortam.',
    'Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me.',
    'Aunque ande en valle de sombra de muerte, no temeré mal alguno; porque tú estarás conmigo: tu vara y tu cayado me infundirán aliento.',
  ),
  _b(
    'Diante de mim preparas uma mesa na presença dos meus inimigos; ungiste com óleo a minha cabeça; o meu cálice trasborda.',
    'Thou preparest a table before me in the presence of mine enemies: thou anointest my head with oil; my cup runneth over.',
    'Aderezarás mesa delante de mí, en presencia de mis angustiadores: ungiste mi cabeza con aceite: mi copa está rebosando.',
  ),
  _b(
    'Unicamente a bondade e a misericórdia me seguirão todos os dias da minha vida; e habitarei na Casa de Jeová por longos dias.',
    'Surely goodness and mercy shall follow me all the days of my life: and I will dwell in the house of the LORD for ever.',
    'Ciertamente el bien y la misericordia me seguirán todos los días de mi vida: y en la casa de Jehová moraré por largos días.',
  ),
];

/// `versId` do Salmo 23:n (o formato não importa para as telas, só precisa ser único).
int _versSalmo(int n) => 19023000 + n;

/// O trecho [trecho] do versículo [texto]: início e fim (exclusivo).
(int, int) _posicao(String texto, String trecho) {
  final inicio = texto.indexOf(trecho);
  if (inicio < 0) throw StateError('Trecho "$trecho" não está em "$texto"');
  return (inicio, inicio + trecho.length);
}

TagLeitura get _tagFe => (id: 'fe', nome: _t('Fé'), cor: CorTag.azul);
TagLeitura get _tagGratidao => (id: 'gratidao', nome: _t('Gratidão'), cor: CorTag.verde);
TagLeitura get _tagOracao => (id: 'oracao', nome: _t('Oração'), cor: CorTag.roxo);

class _BibliaLoja implements BibliaLeituraRepository {
  @override
  Future<Result<List<VersaoModel>>> versoes() async => Result.ok([_atual.versao]);

  @override
  Future<Result<List<TestamentoModel>>> testamentos() async => const Result.ok([
    TestamentoModel(testId: 1, testNome: 'Antigo Testamento'),
    TestamentoModel(testId: 2, testNome: 'Novo Testamento'),
  ]);

  @override
  Future<Result<List<LivroModel>>> livros() async => const Result.ok(_livros);

  @override
  Future<Result<List<IndiceCapituloModel>>> indice(int versaId) async => Result.ok([
    for (final livro in _livros)
      for (var c = 1; c <= livro.livrCapituloCount; c++)
        IndiceCapituloModel(
          testId: livro.testId,
          livrId: livro.livrId,
          livrNome: livro.livrNome,
          capiNumero: c,
          versTotal: livro == _salmos && c == 23 ? 6 : 20,
        ),
  ]);

  @override
  Future<Result<List<VersiculoTextoModel>>> capitulo(int versaId, int livrId, int capiNumero) async => Result.ok([
    for (final (i, texto) in _salmo23.indexed)
      VersiculoTextoModel(
        versId: _versSalmo(i + 1),
        versNumero: i + 1,
        versTexto: texto,
        livrId: _salmos.livrId,
        livrNome: _salmos.livrNome,
        capiNumero: 23,
      ),
  ]);

  @override
  Future<Result<List<CapituloLidoModel>>> lidos(int versaId) async => Result.ok(_lidos);

  @override
  Future<Result<int>> marcarCapitulo(int versaId, int livrId, int capiNumero, {required bool lido}) async =>
      const Result.ok(0);

  /// Os 3 primeiros versículos já lidos.
  @override
  Future<Result<List<VersiculoReacaoModel>>> reacoesCapitulo(int versaId, int livrId, int capiNumero) async =>
      Result.ok([
        for (var n = 1; n <= 3; n++) VersiculoReacaoModel(vreaId: n, versId: _versSalmo(n), usuaId: 1, vreaLido: true),
      ]);
}

/// O histórico de leitura: o que foi lido nos últimos dias.
List<CapituloLidoModel> get _lidos {
  CapituloLidoModel lido(LivroModel l, int c, int lidos, int total, DateTime? em) => CapituloLidoModel(
    livrId: l.livrId,
    livrNome: l.livrNome,
    livrAbrev: l.livrAbrev,
    capiNumero: c,
    versTotal: total,
    versLidos: lidos,
    lidoEm: em,
  );
  return [
    lido(_salmos, 23, 3, 6, DateTime(2026, 12, 13, 7, 40)),
    lido(_joao, 3, 36, 36, DateTime(2026, 12, 12, 21, 15)),
    lido(_joao, 2, 25, 25, DateTime(2026, 12, 12, 20, 50)),
    lido(_joao, 1, 51, 51, DateTime(2026, 12, 11, 22, 5)),
    lido(_proverbios, 3, 35, 35, DateTime(2026, 12, 10, 7, 20)),
    lido(_filipenses, 4, 23, 23, DateTime(2026, 12, 9, 6, 55)),
    lido(_mateus, 5, 30, 48, DateTime(2026, 12, 7, 19, 30)),
    lido(_genesis, 1, 31, 31, DateTime(2026, 12, 5, 8, 10)),
    lido(_genesis, 2, 25, 25, DateTime(2026, 12, 5, 8, 30)),
  ];
}

class _HistoricoLoja implements HistoricoLeituraRepository {
  @override
  Future<Result<List<CapituloLidoModel>>> lidos(int versaId) async => Result.ok(_lidos);
}

/// Marca-texto do Salmo 23: o versículo 1 inteiro em amarelo e "porque tu és comigo" em verde.
class _MarcaTextoLoja implements MarcaTextoArmazenamento {
  @override
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) async {
    final v1 = _salmo23[0];
    final (i4, f4) = _posicao(
      _salmo23[3],
      _b('porque tu és comigo', 'for thou art with me', 'porque tú estarás conmigo'),
    );
    return [
      (versId: _versSalmo(1), inicio: 0, fim: v1.length, cor: HighlightColor.amarelo),
      (versId: _versSalmo(4), inicio: i4, fim: f4, cor: HighlightColor.verde),
    ];
  }

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas) async {}

  @override
  Future<List<CapituloVersao>> capitulos() async => [(versaId: _atual.versao.versaId, livrId: 19, capiNumero: 23)];
}

/// As anotações: duas no Salmo 23 e uma em João 3, Provérbios 3 e Filipenses 4.
class _AnotacoesLoja implements AnotacaoArmazenamento {
  Map<String, List<AnotacaoTrecho>> get _porCapitulo {
    final v = _atual.versao.versaId;
    AnotacaoTrecho nota(String id, int versId, String texto, List<String> tags, DateTime em) => (
      id: id,
      versIdInicio: versId,
      inicio: 0,
      versIdFim: versId,
      fim: 10,
      texto: _t(texto),
      tags: tags,
      atualizadaEm: em,
    );
    final (i4, f4) = _posicao(
      _salmo23[3],
      _b('porque tu és comigo', 'for thou art with me', 'porque tú estarás conmigo'),
    );
    return {
      '$v:19:23': [
        (
          id: 'a1',
          versIdInicio: _versSalmo(1),
          inicio: 0,
          versIdFim: _versSalmo(1),
          fim: _salmo23[0].length,
          texto: _t('Deus cuida de mim em cada detalhe.'),
          tags: ['gratidao'],
          atualizadaEm: DateTime(2026, 12, 13, 7, 45),
        ),
        (
          id: 'a2',
          versIdInicio: _versSalmo(4),
          inicio: i4,
          versIdFim: _versSalmo(4),
          fim: f4,
          texto: _t('Mesmo nos dias difíceis, Ele está comigo.'),
          tags: ['fe'],
          atualizadaEm: DateTime(2026, 12, 13, 7, 42),
        ),
      ],
      '$v:43:3': [
        nota('a3', 43003016, 'O amor de Deus é para todos. Compartilhar com o grupo no domingo.', [
          'fe',
          'oracao',
        ], DateTime(2026, 12, 12, 21, 20)),
      ],
      '$v:20:3': [
        nota('a4', 20003005, 'Confiar mesmo quando eu não entendo tudo.', ['fe'], DateTime(2026, 12, 10, 7, 25)),
      ],
      '$v:50:4': [
        nota('a5', 50004013, 'Força para a semana de provas.', ['oracao'], DateTime(2026, 12, 9, 7, 0)),
      ],
    };
  }

  @override
  Future<List<AnotacaoTrecho>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      _porCapitulo['$versaId:$livrId:$capiNumero'] ?? const [];

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<AnotacaoTrecho> anotacoes) async {}

  @override
  Future<List<CapituloVersao>> capitulos() async => [
    for (final chave in _porCapitulo.keys) ?capituloDaChave('x:$chave', 'x'),
  ];

  @override
  Future<List<TagLeitura>> tags() async => [_tagFe, _tagGratidao, _tagOracao];

  @override
  Future<void> salvarTags(List<TagLeitura> tags) async {}
}

class _IndicacaoLoja implements VersiculoIndicacaoRepository {
  @override
  Future<Result<List<VersiculoIndicacaoModel>>> indicacoes(int versId) async => const Result.ok([]);

  @override
  Future<Result<List<VersiculoIndicacaoModel>>> indicacoesCapitulo(int versaId, int livrId, int capiNumero) async =>
      const Result.ok([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IndicacaoUsuarioLoja implements VersiculoIndicacaoUsuarioRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReacaoLoja implements VersiculoReacaoRepository {
  @override
  Future<Result<List<VersiculoReacaoModel>>> reacoes(int versId) async => const Result.ok([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DashboardLoja implements DashboardRepository {
  /// O menu de baixo como vem da API (`menu_nome`, sem tradução).
  @override
  Future<Result<MenuModel>> menu() async => Result.ok(
    MenuModel(
      menu: [
        Menu(
          menuId: 5,
          menuNome: 'Dashboard',
          menuChave: 'dashboard',
          menuIcone: 'home',
          menuSequencia: 1,
          menuRota: '/dashboard',
        ),
        Menu(
          menuId: 1,
          menuNome: 'Biblia',
          menuChave: 'biblia',
          menuIcone: 'book-open-variant-outline',
          menuSequencia: 2,
        ),
        Menu(menuId: 11, menuNome: 'Comunidade', menuChave: 'comunidade', menuIcone: 'account-group', menuSequencia: 3),
        Menu(menuId: 16, menuNome: 'App', menuChave: 'app', menuIcone: 'apps', menuSequencia: 4),
      ],
    ),
  );

  @override
  Future<Result<int>> mensagensNaoLidas() async => const Result.ok(0);

  @override
  Future<Result<List<DashboardCardModel>>> cards() async => const Result.ok([]);

  @override
  Future<Result<List<DashboardCardModel>>> salvarCards(List<DashboardCardModel> cards) async => Result.ok(cards);
}

class _OracaoLoja implements OracaoRepository {
  @override
  Future<Result<OracaoModel>> aleatoria() async => Result.ok(
    OracaoModel(
      oracId: 4,
      oracNome: _t('Pai Nosso'),
      oracTexto: _t(
        'Pai nosso, que estais nos céus, santificado seja o vosso nome; venha a nós o vosso reino; seja feita a vossa vontade, assim na terra como no céu. O pão nosso de cada dia nos dai hoje; perdoai-nos as nossas ofensas, assim como nós perdoamos a quem nos tem ofendido; e não nos deixeis cair em tentação, mas livrai-nos do mal. Amém.',
      ),
    ),
  );
}

class _VersiculoLoja implements VersiculoRepository {
  @override
  Future<Result<VersiculoModel>> aleatorio({int? versaId}) async => Result.ok(
    VersiculoModel(
      versId: 50004013,
      versNumero: 13,
      versTexto: _b(
        'Tudo posso naquele que me fortalece.',
        'I can do all things through Christ which strengtheneth me.',
        'Todo lo puedo en Cristo que me fortalece.',
      ),
      capiNumero: 4,
      livrId: _filipenses.livrId,
      livrNome: _filipenses.livrNome,
      livrAbrev: _filipenses.livrAbrev,
      testNome: 'Novo Testamento',
      versaId: _atual.versao.versaId,
      versaCodigo: _atual.versao.versaCodigo,
      versaNome: _atual.versao.versaNome,
      versReferencia: 'Filipenses 4:13',
    ),
  );
}

class _MusicaLoja implements MusicaRepository {
  @override
  Future<Result<MusicaModel>> aleatoria() async => Result.ok(
    MusicaModel(
      musiId: 5,
      musiNome: 'Turn! Turn! Turn!',
      musiArtista: 'The Byrds',
      mgenNome: 'Folk Rock',
      musiInspiracao: _t(
        'Composta por Pete Seeger com a letra tirada quase inteiramente de Eclesiastes 3 ("tudo tem o seu tempo determinado"), acrescentando apenas o título e o verso final pedindo paz.',
      ),
      musiSpotify: 'https://open.spotify.com',
      musiDeezer: 'https://www.deezer.com',
      musiAppleMusic: 'https://music.apple.com',
    ),
  );
}

// ---------------------------------------------------------------- telas

Widget _telaDashboard() => DashboardView(
  viewModel: DashboardViewmodel(dashboardUseCase: DashboardUseCase(dashboardRepository: _DashboardLoja())),
  oracaoViewModel: OracaoViewmodel(oracaoUseCase: OracaoUseCase(oracaoRepository: _OracaoLoja())),
  versiculoViewModel: VersiculoViewmodel(versiculoUseCase: VersiculoUseCase(versiculoRepository: _VersiculoLoja())),
  musicaViewModel: MusicaViewmodel(musicaUseCase: MusicaUseCase(musicaRepository: _MusicaLoja())),
  historicoViewModel: HistoricoResumoViewmodel(historicoLeituraUseCase: _historicoUseCase()),
  anotacoesViewModel: AnotacoesResumoViewmodel(minhasAnotacoesUseCase: _anotacoesUseCase()),
  marcacoesViewModel: MarcacoesResumoViewmodel(
    marcacoesResumoUseCase: MarcacoesResumoUseCase(
      marcaTextoArmazenamento: _MarcaTextoLoja(),
      bibliaLeituraRepository: _BibliaLoja(),
    ),
  ),
);

BibliaLeituraUseCase _leituraUseCase() => BibliaLeituraUseCase(
  bibliaLeituraRepository: _BibliaLoja(),
  marcaTextoArmazenamento: _MarcaTextoLoja(),
  anotacaoArmazenamento: _AnotacoesLoja(),
  estaLogado: () => true,
);

Widget _telaLeitura() => BibliaLeituraView(
  viewModel: BibliaLeituraViewmodel(
    bibliaLeituraUseCase: _leituraUseCase(),
    versiculoIndicacaoUseCase: VersiculoIndicacaoUseCase(
      versiculoIndicacaoRepository: _IndicacaoLoja(),
      usuarioLogado: () => 1,
    ),
    versiculoReacaoUseCase: VersiculoReacaoUseCase(versiculoReacaoRepository: _ReacaoLoja(), usuarioLogado: () => 1),
    versiculoIndicacaoUsuarioUseCase: VersiculoIndicacaoUsuarioUseCase(
      versiculoIndicacaoUsuarioRepository: _IndicacaoUsuarioLoja(),
    ),
    destino: LeituraDestino(versaId: _atual.versao.versaId, livrId: _salmos.livrId, capiNumero: 23),
  ),
);

MinhasAnotacoesUseCase _anotacoesUseCase() =>
    MinhasAnotacoesUseCase(anotacaoArmazenamento: _AnotacoesLoja(), bibliaLeituraRepository: _BibliaLoja());

Widget _telaAnotacoes() =>
    MinhasAnotacoesView(viewModel: MinhasAnotacoesViewmodel(minhasAnotacoesUseCase: _anotacoesUseCase()));

HistoricoLeituraUseCase _historicoUseCase() => HistoricoLeituraUseCase(
  historicoLeituraRepository: _HistoricoLoja(),
  bibliaLeituraUseCase: BibliaLeituraUseCase(bibliaLeituraRepository: _BibliaLoja(), estaLogado: () => true),
  relogio: () => _agora,
);

Widget _telaHistorico() =>
    HistoricoLeituraView(viewModel: HistoricoLeituraViewmodel(historicoLeituraUseCase: _historicoUseCase()));

void main() {
  setUpAll(() async {
    _textosApp = _lerTextos();
    await _carregarFontes();
  });

  for (final idioma in _idiomas) {
    group(idioma.pasta, () {
      setUp(() => _atual = idioma);
      _capturas();
    });
  }
}

void _capturas() {
  testWidgets('0 · gráfico de recursos', (tester) async {
    await _graficoRecursos(tester, _telaLeitura());
  });

  testWidgets('1 · início', (tester) async {
    await _capturar(
      tester,
      arquivo: '1_inicio.png',
      titulo: _t('Seu companheiro\ndiário na fé'),
      subtitulo: _t('Oração, versículo e música\npara começar o dia'),
      tela: _telaDashboard(),
    );
  });

  testWidgets('2 · leitura', (tester) async {
    await _capturar(
      tester,
      arquivo: '2_leitura.png',
      titulo: _t('Leia no seu\nritmo'),
      subtitulo: _t('Marca-texto, anotações e leitura\nmesmo sem internet'),
      tela: _telaLeitura(),
    );
  });

  testWidgets('3 · anotações', (tester) async {
    await _capturar(
      tester,
      arquivo: '3_anotacoes.png',
      titulo: _t('Guarde o que tocou\nseu coração'),
      subtitulo: _t('Anotações com tags,\ntodas num só lugar'),
      tela: _telaAnotacoes(),
    );
  });

  testWidgets('4 · histórico', (tester) async {
    await _capturar(
      tester,
      arquivo: '4_historico.png',
      titulo: _t('Acompanhe sua\ncaminhada'),
      subtitulo: _t('Capítulos lidos e o progresso\nde cada livro'),
      tela: _telaHistorico(),
    );
  });
}
