import 'package:commons/commons.dart';

import 'apresentacao_repository.dart';

/// Persiste a marcação em secure storage ([kApresentacaoVista]), como as demais preferências do dispositivo.
class ApresentacaoRepositoryImpl implements ApresentacaoRepository {
  ApresentacaoRepositoryImpl({BBSecureStorage? storage}) : _storage = storage ?? BBSecureStorage();

  final BBSecureStorage _storage;

  static const _vista = 'true';

  @override
  Future<bool> vista() async => await _storage.readSecureData(kApresentacaoVista) == _vista;

  @override
  Future<void> marcarVista() => _storage.writeSecureData(SecureStorageModel(kApresentacaoVista, _vista));
}
