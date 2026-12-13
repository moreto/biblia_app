#!/usr/bin/env bash
# Gera o APK do app em modo release (renomeado para biblia-revelata-<versão>.apk) e, se pedir, também o AAB para o Google Play
# (biblia-revelata-<versão>.aab), e copia para o Google Drive. Sem android/key.properties (chave de upload) ou sem o .jks dele,
# o build sai assinado com a chave de debug e o Play recusa o AAB.
# Uso (na pasta app/ ou de qualquer lugar): ./build.sh
set -euo pipefail

PASTA_APP="$(cd "$(dirname "$0")" && pwd)"
PUBSPEC="$PASTA_APP/pubspec.yaml"
APK_GERADO="$PASTA_APP/build/app/outputs/flutter-apk/app-release.apk"
AAB_GERADO="$PASTA_APP/build/app/outputs/bundle/release/app-release.aab"
DESTINO='/Users/mmoreto/Library/CloudStorage/GoogleDrive-marcelo@moreto.com.br/My Drive/Biblia'

cd "$PASTA_APP"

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

if $gerar_aab; then
  chave_jks="$(sed -n 's/^storeFile=//p' "$PASTA_APP/android/key.properties" 2>/dev/null || true)"
  if [[ -z "$chave_jks" || ! -f "$chave_jks" ]]; then
    echo "AVISO: sem android/key.properties ou sem o .jks dele; o AAB sai assinado com a chave de debug (o Play recusa)." >&2
  fi

  echo "Gerando o AAB release $versao (Google Play)..."
  flutter build appbundle --release

  if [[ ! -f "$AAB_GERADO" ]]; then
    echo "AAB não encontrado em $AAB_GERADO." >&2
    exit 1
  fi
  aab_final="$(dirname "$AAB_GERADO")/biblia-revelata-$versao.aab"
  mv -f "$AAB_GERADO" "$aab_final"
  echo "Renomeado para $(basename "$aab_final")"
  arquivos+=("$aab_final")
fi

echo "Gerando o APK release $versao..."
flutter build apk --release

if [[ ! -f "$APK_GERADO" ]]; then
  echo "APK não encontrado em $APK_GERADO." >&2
  exit 1
fi
apk_final="$(dirname "$APK_GERADO")/biblia-revelata-$versao.apk"
mv -f "$APK_GERADO" "$apk_final"
echo "Renomeado para $(basename "$apk_final")"
arquivos+=("$apk_final")

if [[ ! -d "$DESTINO" ]]; then
  echo "Pasta de destino não encontrada: $DESTINO" >&2
  printf 'Ficou em %s\n' "${arquivos[@]}" >&2
  exit 1
fi
for arquivo in "${arquivos[@]}"; do
  cp -f "$arquivo" "$DESTINO/"
  echo "Copiado para $DESTINO/$(basename "$arquivo")"
done
