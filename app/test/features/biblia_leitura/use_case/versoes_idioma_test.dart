import 'package:app/config/idioma_preferencia.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import 'package:commons/commons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _arc = VersaoModel(
  versaId: 1,
  versaCodigo: 'ARC',
  versaNome: 'Almeida',
  versaIdioma: 'pt',
);
const _antiga = VersaoModel(
  versaId: 2,
  versaCodigo: 'NVI',
  versaNome: 'Nova Versão',
); // cache sem idioma
const _bes = VersaoModel(
  versaId: 3,
  versaCodigo: 'BES',
  versaNome: 'Biblia en Español Sencillo',
  versaIdioma: 'es',
);
const _kjv = VersaoModel(
  versaId: 4,
  versaCodigo: 'KJV',
  versaNome: 'King James Version',
  versaIdioma: 'en',
);

class _FakeRepositorio extends Fake implements BibliaLeituraRepository {
  _FakeRepositorio(this.lista);

  final List<VersaoModel> lista;

  @override
  Future<Result<List<VersaoModel>>> versoes() async => Result.ok(lista);
}

class _FakeIdioma implements IdiomaPreferencia {
  _FakeIdioma(this.locale);

  @override
  Locale? locale;

  @override
  void setLocale(Locale? locale) => this.locale = locale;
}

Future<List<int>> _ids(Locale? locale, List<VersaoModel> lista) async {
  final useCase = BibliaLeituraUseCase(
    bibliaLeituraRepository: _FakeRepositorio(lista),
    idiomaPreferencia: _FakeIdioma(locale),
  );
  return switch (await useCase.versoes()) {
    Ok(value: final v) => v.map((e) => e.versaId).toList(),
    Error() => throw StateError('erro'),
  };
}

void main() {
  const todas = [_arc, _antiga, _bes, _kjv];

  test('oferece só as versões do idioma escolhido no app', () async {
    expect(await _ids(const Locale('pt', 'BR'), todas), [1, 2]);
    expect(await _ids(const Locale('es', 'ES'), todas), [3]);
    expect(await _ids(const Locale('en', 'US'), todas), [4]);
  });

  test('sem versão no idioma do app, oferece todas', () async {
    expect(await _ids(const Locale('en', 'US'), const [_arc, _bes]), [1, 3]);
  });

  test('sem preferência de idioma, oferece todas', () async {
    final useCase = BibliaLeituraUseCase(
      bibliaLeituraRepository: _FakeRepositorio(todas),
    );
    expect((await useCase.versoes() as Ok<List<VersaoModel>>).value, todas);
  });

  test('idiomaDoApp: o escolhido; sem escolha, o do aparelho suportado; senão português', () {
    expect(idiomaDoApp(const Locale('es', 'ES'), const [Locale('en')]), 'es');
    expect(
      idiomaDoApp(null, const [Locale('fr', 'FR'), Locale('en', 'GB')]),
      'en',
    );
    expect(idiomaDoApp(null, const [Locale('fr', 'FR')]), 'pt');
  });
}
