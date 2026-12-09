import '../biblia/json_reader.dart';

/// Dispositivo do usuário (`public.usuario_dispositivo`), enviado e devolvido por `POST /v1/usuario-dispositivo`.
///
/// Além do aparelho (id, nome e sistema), leva a [udisPlataforma], o app instalado (`package_info_plus`: versão,
/// build, loja e as datas de instalação e da última atualização) e o fuso do aparelho ([udisFuso]). A API atualiza
/// esses dados a cada acesso. [udloIp] só vai no envio (log de acesso); [udisId] e [usuaId] só vêm na resposta.
class UsuarioDispositivoModel {
  const UsuarioDispositivoModel({
    this.udisId,
    this.usuaId,
    required this.udisDeviceId,
    required this.udisNome,
    required this.udisSistemaOperacional,
    this.udisPlataforma,
    this.udisVersaoApp,
    this.udisBuildApp,
    this.udisLoja,
    this.udisAppInstaladoEm,
    this.udisAppAtualizadoEm,
    this.udisFuso,
    this.udloIp,
  });

  /// Valores de [udisPlataforma].
  static const String kAndroid = 'android';
  static const String kIos = 'ios';

  final int? udisId;
  final int? usuaId;
  final String udisDeviceId;
  final String udisNome;
  final String udisSistemaOperacional;

  /// [kAndroid] ou [kIos].
  final String? udisPlataforma;

  /// Versão do app (`versionName` no Android, `CFBundleShortVersionString` no iOS).
  final String? udisVersaoApp;

  /// Build do app (`versionCode` no Android, `CFBundleVersion` no iOS).
  final String? udisBuildApp;

  /// Loja de onde o app foi instalado (ex.: `com.android.vending`, `com.apple.testflight`); nula se instalado à mão.
  final String? udisLoja;
  final DateTime? udisAppInstaladoEm;
  final DateTime? udisAppAtualizadoEm;

  /// Fuso IANA do aparelho (ex.: `America/Sao_Paulo`).
  final String? udisFuso;
  final String? udloIp;

  factory UsuarioDispositivoModel.fromJson(Map<String, dynamic> json) => UsuarioDispositivoModel(
    udisId: JsonReader.inteiroOpcional(json, 'udisId', 'udis_id'),
    usuaId: JsonReader.inteiroOpcional(json, 'usuaId', 'usua_id'),
    udisDeviceId: JsonReader.texto(json, 'udisDeviceId', 'udis_device_id'),
    udisNome: JsonReader.texto(json, 'udisNome', 'udis_nome'),
    udisSistemaOperacional: JsonReader.texto(json, 'udisSistemaOperacional', 'udis_sistema_operacional'),
    udisPlataforma: JsonReader.textoOpcional(json, 'udisPlataforma', 'udis_plataforma'),
    udisVersaoApp: JsonReader.textoOpcional(json, 'udisVersaoApp', 'udis_versao_app'),
    udisBuildApp: JsonReader.textoOpcional(json, 'udisBuildApp', 'udis_build_app'),
    udisLoja: JsonReader.textoOpcional(json, 'udisLoja', 'udis_loja'),
    udisAppInstaladoEm: JsonReader.data(json, 'udisAppInstaladoEm', 'udis_app_instalado_em'),
    udisAppAtualizadoEm: JsonReader.data(json, 'udisAppAtualizadoEm', 'udis_app_atualizado_em'),
    udisFuso: JsonReader.textoOpcional(json, 'udisFuso', 'udis_fuso'),
    udloIp: JsonReader.textoOpcional(json, 'udloIp', 'udlo_ip'),
  );

  /// Corpo do POST (campos nulos são removidos pelo DioProvider); as datas vão em UTC.
  Map<String, dynamic> toJson() => {
    'udisDeviceId': udisDeviceId,
    'udisNome': udisNome,
    'udisSistemaOperacional': udisSistemaOperacional,
    'udisPlataforma': udisPlataforma,
    'udisVersaoApp': udisVersaoApp,
    'udisBuildApp': udisBuildApp,
    'udisLoja': udisLoja,
    'udisAppInstaladoEm': udisAppInstaladoEm?.toUtc().toIso8601String(),
    'udisAppAtualizadoEm': udisAppAtualizadoEm?.toUtc().toIso8601String(),
    'udisFuso': udisFuso,
    'udloIp': udloIp,
  };
}
