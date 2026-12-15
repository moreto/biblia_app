#!/usr/bin/env bash
# Gera o APK do app em modo release (renomeado para biblia-revelata-<versão>.apk) e, se pedir, também o AAB para o Google Play
# (biblia-revelata-<versão>.aab), e copia para o Google Drive. Sem android/key.properties (chave de upload) ou sem o .jks dele,
# o build sai assinado com a chave de debug e o Play recusa o AAB.
#
# A API é sempre a publicada (Vercel): o script confere o kPrdHost no código antes do build, passa
# --dart-define=API_HOST e confere a URL dentro do APK/AAB gerado; se algo não bater, para com erro.
#
# Uso (na pasta app/ ou de qualquer lugar): ./build.sh [--ofuscar]
#   --ofuscar  ofusca o código Dart (flutter build --obfuscate) e separa os símbolos de depuração em
#              simbolos/<versão>/ (fora do git), copiados também para o Google Drive em
#              biblia-revelata-<versão>-simbolos.zip. Guarde-os: sem eles não dá para ler os erros do app
#              (flutter symbolize -i <stack> -d simbolos/<versão>/app.android-arm64.symbols).
set -euo pipefail

ofuscar=false
for parametro in "$@"; do
  case "$parametro" in
    --ofuscar | -o) ofuscar=true ;;
    -h | --help)
      sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Parâmetro desconhecido: $parametro (use --ofuscar)" >&2
      exit 1
      ;;
  esac
done

PASTA_APP="$(cd "$(dirname "$0")" && pwd)"
PUBSPEC="$PASTA_APP/pubspec.yaml"
APK_GERADO="$PASTA_APP/build/app/outputs/flutter-apk/app-release.apk"
AAB_GERADO="$PASTA_APP/build/app/outputs/bundle/release/app-release.aab"
DESTINO='/Users/mmoreto/Library/CloudStorage/GoogleDrive-marcelo@moreto.com.br/My Drive/Biblia'

# API dos builds da loja: sempre a publicada na Vercel, nunca um servidor local. Vai no build por
# --dart-define=API_HOST e é conferida no código (antes) e dentro do APK/AAB (depois).
URL_API='https://revelata-api.vercel.app/api'
API_CORE="$PASTA_APP/../commons/lib/api/api_core.dart"

cd "$PASTA_APP"

# antes de tudo: o release só pode ler a URL da API do API_HOST (padrão: a Vercel)
if ! grep -qxF "const String kVercelHost = '$URL_API';" "$API_CORE" ||
  ! grep -qxF "const String kPrdHost = String.fromEnvironment('API_HOST', defaultValue: kVercelHost);" "$API_CORE"; then
  echo "ERRO: em $API_CORE o kPrdHost (API do release) não aponta para $URL_API." >&2
  echo "Deixe as linhas do kVercelHost e do kPrdHost como estão e troque só o kDesHost (debug)." >&2
  exit 1
fi

# confere que a URL da API publicada está no código compilado (libapp.so) do [pacote]; [prefixo] é onde ficam
# as bibliotecas dentro dele (lib/ no APK, base/lib/ no AAB)
conferir_api() {
  local pacote="$1" prefixo="$2" so achados=0
  so="$(unzip -Z1 "$pacote" | grep -E "^${prefixo}[^/]+/libapp\.so$" | sed -n 1p || true)"
  # grep -c (e não -q): lê o arquivo inteiro, sem o SIGPIPE no unzip que o pipefail contaria como falha
  if [[ -n "$so" ]]; then
    achados="$(unzip -p "$pacote" "$so" | LC_ALL=C grep -acF "$URL_API" || true)"
  fi
  if [[ -z "$so" || "${achados:-0}" -eq 0 ]]; then
    echo "ERRO: $(basename "$pacote") não aponta para $URL_API. Não publique este arquivo." >&2
    exit 1
  fi
  echo "API conferida em $(basename "$pacote"): $URL_API"
}

# versão atual (linha "version: x.y.z+n" do pubspec)
versao="$(sed -n 's/^version:[[:space:]]*//p' "$PUBSPEC" | tr -d '[:space:]')"
if [[ -z "$versao" ]]; then
  echo "Não achei a versão em $PUBSPEC." >&2
  exit 1
fi
echo "Versão atual: $versao"

read -r -p "Quer mudar a versão? (s/N) " resposta
if [[ "$resposta" =~ ^[sS] ]]; then
  numero_atual="${versao%%+*}"
  build_atual="${versao#*+}"
  [[ "$build_atual" == "$versao" ]] && build_atual=0
  sugestao="$numero_atual+$((build_atual + 1))"

  while true; do
    read -r -p "Nova versão (x.y.z ou x.y.z+n) [$sugestao]: " nova
    nova="${nova:-$sugestao}"
    if [[ "$nova" =~ ^[0-9]+\.[0-9]+\.[0-9]+(\+[0-9]+)?$ ]]; then
      break
    fi
    echo "Formato inválido. Exemplo: 1.2.0 ou 1.2.0+5"
  done

  # sem o número do build, soma 1 ao atual (o Android só atualiza se ele crescer)
  [[ "$nova" != *+* ]] && nova="$nova+$((build_atual + 1))"

  sed -i '' "s/^version:.*/version: $nova/" "$PUBSPEC"
  versao="$nova"
  echo "Versão alterada para $versao"
fi

read -r -p "Gerar também o .aab (Google Play)? (s/N) " resposta_aab
gerar_aab=false
[[ "$resposta_aab" =~ ^[sS] ]] && gerar_aab=true

arquivos=()

# parâmetros extras dos builds: a API publicada e, com --ofuscar, a ofuscação com os símbolos desta versão
extras=("--dart-define=API_HOST=$URL_API")
pasta_simbolos="$PASTA_APP/simbolos/$versao"
if $ofuscar; then
  rm -rf "$pasta_simbolos"
  mkdir -p "$pasta_simbolos"
  extras+=(--obfuscate "--split-debug-info=$pasta_simbolos")
  echo "Ofuscação ligada: símbolos em $pasta_simbolos"
fi

if $gerar_aab; then
  chave_jks="$(sed -n 's/^storeFile=//p' "$PASTA_APP/android/key.properties" 2>/dev/null || true)"
  if [[ -z "$chave_jks" || ! -f "$chave_jks" ]]; then
    echo "AVISO: sem android/key.properties ou sem o .jks dele; o AAB sai assinado com a chave de debug (o Play recusa)." >&2
  fi

  echo "Gerando o AAB release $versao (Google Play)..."
  flutter build appbundle --release "${extras[@]}"

  if [[ ! -f "$AAB_GERADO" ]]; then
    echo "AAB não encontrado em $AAB_GERADO." >&2
    exit 1
  fi
  conferir_api "$AAB_GERADO" "base/lib/"
  aab_final="$(dirname "$AAB_GERADO")/biblia-revelata-$versao.aab"
  mv -f "$AAB_GERADO" "$aab_final"
  echo "Renomeado para $(basename "$aab_final")"
  arquivos+=("$aab_final")
fi

echo "Gerando o APK release $versao..."
flutter build apk --release "${extras[@]}"

if [[ ! -f "$APK_GERADO" ]]; then
  echo "APK não encontrado em $APK_GERADO." >&2
  exit 1
fi
conferir_api "$APK_GERADO" "lib/"
apk_final="$(dirname "$APK_GERADO")/biblia-revelata-$versao.apk"
mv -f "$APK_GERADO" "$apk_final"
echo "Renomeado para $(basename "$apk_final")"
arquivos+=("$apk_final")

if $ofuscar; then
  simbolos_zip="$PASTA_APP/build/biblia-revelata-$versao-simbolos.zip"
  rm -f "$simbolos_zip"
  (cd "$pasta_simbolos" && zip -qr "$simbolos_zip" .)
  echo "Símbolos compactados em $(basename "$simbolos_zip")"
  arquivos+=("$simbolos_zip")
fi

if [[ ! -d "$DESTINO" ]]; then
  echo "Pasta de destino não encontrada: $DESTINO" >&2
  printf 'Ficou em %s\n' "${arquivos[@]}" >&2
  exit 1
fi
for arquivo in "${arquivos[@]}"; do
  cp -f "$arquivo" "$DESTINO/"
  echo "Copiado para $DESTINO/$(basename "$arquivo")"
done
