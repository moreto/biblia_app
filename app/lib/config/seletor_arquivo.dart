import 'package:commons/commons.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Arquivo escolhido no aparelho: o nome, o tamanho (bytes; nulo se o sistema não informou) e a leitura do conteúdo,
/// feita só depois de conferir o tamanho.
typedef ArquivoEscolhido = ({String nome, int? tamanho, Future<Uint8List> Function() ler});

/// Escolha de um arquivo no aparelho (galeria de fotos, câmera ou seletor de arquivos do sistema).
///
/// Abstração sobre os plugins `file_picker` e `image_picker` para poder ser substituída nos testes.
abstract interface class SeletorArquivo {
  /// Abre a galeria ([imagem]) ou o seletor de PDF; nulo se a pessoa desistir.
  Future<ArquivoEscolhido?> escolher({required bool imagem});

  /// Abre a câmera ([frontal]: a da frente, para selfie); nulo se a pessoa desistir. Sem permissão de câmera dá
  /// [HandledException] `cameraSemPermissao`; aparelho sem câmera, `cameraIndisponivel`.
  Future<ArquivoEscolhido?> tirarFoto({bool frontal = false});
}

/// [SeletorArquivo] com o seletor nativo do aparelho.
class SeletorArquivoSistema implements SeletorArquivo {
  const SeletorArquivoSistema();

  @override
  Future<ArquivoEscolhido?> escolher({required bool imagem}) async {
    // a compressão das imagens (iOS) converte HEIC em JPEG e reduz o tamanho; o tipo é conferido pelo conteúdo
    final arquivo = imagem
        ? await FilePicker.pickFile(type: FileType.image, compressionQuality: 85)
        : await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['pdf']);
    if (arquivo == null) return null;
    return (nome: arquivo.name, tamanho: await arquivo.length(), ler: arquivo.readAsBytes);
  }

  @override
  Future<ArquivoEscolhido?> tirarFoto({bool frontal = false}) async {
    final XFile? foto;
    try {
      // a câmera já devolve a foto reduzida; a compressão final é feita pelo app (Imagem.comprimir)
      foto = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
        preferredCameraDevice: frontal ? CameraDevice.front : CameraDevice.rear,
      );
    } on PlatformException catch (error) {
      Log.print(error.toString(), name: 'SeletorArquivo', title: 'Câmera');
      throw HandledException(
        message: error.code == 'camera_access_denied' ? 'cameraSemPermissao' : 'cameraIndisponivel',
      );
    }
    if (foto == null) return null;
    return (nome: foto.name, tamanho: await foto.length(), ler: foto.readAsBytes);
  }
}
