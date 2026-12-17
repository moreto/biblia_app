// Fakes compartilhados pelos testes de Meus dados e das Configurações.

import 'package:app/config/idioma_preferencia.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/config/lembrete_leitura.dart';
import 'package:app/config/tema_preferencia.dart';
import 'package:app/data/model/configuracao/configuracao_app_model.dart';
import 'package:app/data/model/usuario/usuario_configuracao_model.dart';
import 'package:app/data/model/usuario/usuario_detalhe_model.dart';
import 'package:app/features/access/configuracao_app/repository/configuracao_app_repository.dart';
import 'package:app/features/usuario/repository/usuario_repository.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

const kChaveTeste = '5oAaa+hIOTQzGUxHYn8o6mHfQqEi9PXb4kBGpCQ+fn0=';

/// Usuário em memória, com as regras da API: nome de usuário de outro usuário dá 409; senha atual errada dá 401;
/// sem configuração o GET dá 404 e o POST com configuração existente dá 409.
class FakeUsuarioRepository implements UsuarioRepository {
  UsuarioDetalheModel usuario = const UsuarioDetalheModel(
    usuaId: 7,
    usuaUuid: '0b6f-uuid',
    usuaEmail: 'maria@biblia.com',
    usuaAtivo: true,
    udetNome: 'Maria da Silva',
    udetUsuario: 'maria',
  );
  UsuarioConfiguracaoModel? gravada;
  final usuariosDeOutros = <String>{'joao'};
  String senha = 'segredo';

  final detalhesGravados = <UsuarioDetalheBodyModel>[];
  final senhas = <({String atual, String nova})>[];
  final inclusoes = <UsuarioConfiguracaoModel>[];
  final alteracoes = <UsuarioConfiguracaoModel>[];
  Exception? erroDetalhe;

  /// Simula a configuração gravada em outro aparelho depois do carregamento.
  UsuarioConfiguracaoModel? gravadaEmOutroAparelho;

  @override
  Future<Result<UsuarioDetalheModel>> detalhe() async {
    final e = erroDetalhe;
    return e == null ? Result.ok(usuario) : Result.error(e);
  }

  @override
  Future<Result<UsuarioDetalheModel>> alterarDetalhe(UsuarioDetalheBodyModel body) async {
    detalhesGravados.add(body);
    if (usuariosDeOutros.contains(body.udetUsuario.toLowerCase())) {
      return Result.error(HttpServiceException(message: 'nomeUsuarioDuplicado', code: 409));
    }
    usuario = UsuarioDetalheModel(
      usuaId: usuario.usuaId,
      usuaUuid: usuario.usuaUuid,
      usuaEmail: usuario.usuaEmail,
      usuaAtivo: usuario.usuaAtivo,
      udetNome: body.udetNome,
      udetUsuario: body.udetUsuario,
    );
    return Result.ok(usuario);
  }

  @override
  Future<Result<void>> alterarSenha({required String senhaAtual, required String novaSenha}) async {
    final atual = await Encrypt().decryptString(senhaAtual, kChaveTeste);
    final nova = await Encrypt().decryptString(novaSenha, kChaveTeste);
    senhas.add((atual: atual, nova: nova));
    if (atual != senha) return Result.error(HttpServiceException(message: 'senhaAtualInvalida', code: 401));
    senha = nova;
    return const Result.ok(null);
  }

  @override
  Future<Result<UsuarioConfiguracaoModel>> configuracao() async {
    final atual = gravada ?? gravadaEmOutroAparelho;
    if (atual == null) return Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404));
    return Result.ok(atual);
  }

  @override
  Future<Result<UsuarioConfiguracaoModel>> incluirConfiguracao(UsuarioConfiguracaoModel configuracao) async {
    inclusoes.add(configuracao);
    if (gravada != null || gravadaEmOutroAparelho != null) {
      return Result.error(HttpServiceException(message: 'usuarioConfiguracaoDuplicada', code: 409));
    }
    gravada = configuracao.copyWith(uconId: 1);
    return Result.ok(gravada!);
  }

  @override
  Future<Result<UsuarioConfiguracaoModel>> alterarConfiguracao(UsuarioConfiguracaoModel configuracao) async {
    alteracoes.add(configuracao);
    gravada = configuracao;
    return Result.ok(configuracao);
  }

  /// Fotos gravadas por [alterarImagem], em ordem (null = remoção).
  final imagens = <ImagemComprimida?>[];
  Exception? erroImagem;

  @override
  Future<Result<UsuarioDetalheModel>> alterarImagem(ImagemComprimida? imagem) async {
    imagens.add(imagem);
    final e = erroImagem;
    if (e != null) return Result.error(e);
    usuario = UsuarioDetalheModel(
      usuaId: usuario.usuaId,
      usuaUuid: usuario.usuaUuid,
      usuaEmail: usuario.usuaEmail,
      usuaAtivo: usuario.usuaAtivo,
      udetNome: usuario.udetNome,
      udetUsuario: usuario.udetUsuario,
      usuaImagem: imagem == null ? null : 'https://storage/foto.jpg',
      usuaMiniatura: imagem == null ? null : 'https://storage/miniatura.jpg',
    );
    return Result.ok(usuario);
  }

  /// Idiomas gravados por [gravarIdioma], em ordem.
  final idiomas = <String>[];

  @override
  Future<Result<void>> gravarIdioma(String idioma) async {
    idiomas.add(idioma);
    return const Result.ok(null);
  }
}

class FakeConfiguracaoAppRepository implements ConfiguracaoAppRepository {
  @override
  Future<Result<List<ConfiguracaoAppModel>>> listar() async =>
      const Result.ok([ConfiguracaoAppModel(citeChave: kConfCryptKeyB64, citeValor: kChaveTeste)]);
}

class TestLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const TestLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale: locale, translations: const []));

  @override
  bool shouldReload(TestLocalizationsDelegate old) => false;
}

/// Tema, idioma e lembrete em memória.
class FakePreferencias implements TemaPreferencia, IdiomaPreferencia, LembretePreferencia {
  @override
  TemaApp tema = TemaApp.sistema;

  @override
  Locale? locale;

  @override
  HorarioLembrete? lembrete;

  @override
  void setTema(TemaApp tema) => this.tema = tema;

  @override
  void setLocale(Locale? locale) => this.locale = locale;

  @override
  void setLembrete(HorarioLembrete? horario) => lembrete = horario;
}

class FakeLembrete implements LembreteLeitura {
  bool permitido = true;
  final agendados = <(HorarioLembrete, String)>[];
  int cancelados = 0;

  @override
  Future<bool> agendar(HorarioLembrete horario, {required String titulo, required String texto}) async {
    if (!permitido) return false;
    agendados.add((horario, titulo));
    return true;
  }

  @override
  Future<void> cancelar() async => cancelados++;
}
