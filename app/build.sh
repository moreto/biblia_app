#!/usr/bin/env bash
# Gera o APK do app em modo release, renomeia para biblia-revelata-<versão>.apk e copia para o Google Drive.
# Uso (na pasta app/ ou de qualquer lugar): ./build.sh
set -euo pipefail

PASTA_APP="$(cd "$(dirname "$0")" && pwd)"
PUBSPEC="$PASTA_APP/pubspec.yaml"
APK_GERADO="$PASTA_APP/build/app/outputs/flutter-apk/app-release.apk"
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

echo "Gerando o APK release $versao..."
flutter build apk --release

if [[ ! -f "$APK_GERADO" ]]; then
  echo "APK não encontrado em $APK_GERADO." >&2
  exit 1
fi

nome="biblia-revelata-$versao.apk"
apk_final="$(dirname "$APK_GERADO")/$nome"
mv -f "$APK_GERADO" "$apk_final"
echo "Renomeado para $nome"

if [[ ! -d "$DESTINO" ]]; then
  echo "Pasta de destino não encontrada: $DESTINO" >&2
  echo "O APK ficou em $apk_final" >&2
  exit 1
fi
cp -f "$apk_final" "$DESTINO/"
echo "Copiado para $DESTINO/$nome"
