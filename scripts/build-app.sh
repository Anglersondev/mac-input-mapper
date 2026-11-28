#!/bin/bash
# Compila e monta "build/Mouse Mapper Mac.app", com o Helper dentro.
#
#   ./scripts/build-app.sh             compila para este Mac
#   ./scripts/build-app.sh --install   compila, copia para /Applications e abre
#   swift test                         roda os testes (não fazem parte deste script)
#
# Variáveis opcionais:
#   UNIVERSAL=1                 binário único para Apple Silicon e Intel (precisa do Xcode completo)
#   SIGN_IDENTITY="Meu Cert"    assina com um certificado seu; sem isso a assinatura é ad-hoc
set -euo pipefail
cd "$(dirname "$0")/.."

# O app e o Helper precisam ter a mesma versão: o app troca um Helper de outro build.
plist_value() { /usr/libexec/PlistBuddy -c "Print $1" "$2"; }
for plist in Resources/Info.plist Resources/Helper-Info.plist; do
    plutil -lint "$plist" >/dev/null
done
for key in CFBundleShortVersionString CFBundleVersion; do
    if [[ "$(plist_value "$key" Resources/Info.plist)" != "$(plist_value "$key" Resources/Helper-Info.plist)" ]]; then
        echo "Erro: $key diferente entre Resources/Info.plist e Resources/Helper-Info.plist." >&2
        exit 1
    fi
done

BUILD_FLAGS=(-c release)
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    BUILD_FLAGS+=(--arch arm64 --arch x86_64)
fi

swift build "${BUILD_FLAGS[@]}"
BIN="$(swift build "${BUILD_FLAGS[@]}" --show-bin-path)"
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    for executable in MouseMapperMac MouseMapperMacHelper; do
        lipo "$BIN/$executable" -verify_arch arm64
        lipo "$BIN/$executable" -verify_arch x86_64
    done
fi

APP="build/Mouse Mapper Mac.app"
HELPER="$APP/Contents/Library/LoginItems/Mouse Mapper Mac Helper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$HELPER/Contents/MacOS" "$HELPER/Contents/Resources"

# Ícone: gera o .icns a partir do PNG de 1024 px.
ICONSET="build/AppIcon.iconset"
HELPER_ICONSET="build/HelperIcon.iconset"
rm -rf "$ICONSET" "$HELPER_ICONSET"
mkdir -p "$ICONSET" "$HELPER_ICONSET"
for size in 16 32 128 256 512; do
    sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
    if [[ "$size" -le 128 ]]; then
        cp "$ICONSET/icon_${size}x${size}.png" "$ICONSET/icon_${size}x${size}@2x.png" "$HELPER_ICONSET/"
    fi
done
iconutil -c icns "$ICONSET" -o build/AppIcon.icns
iconutil -c icns "$HELPER_ICONSET" -o build/HelperIcon.icns

cp "$BIN/MouseMapperMac" "$APP/Contents/MacOS/MouseMapperMac"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$BIN/MouseMapperMacHelper" "$HELPER/Contents/MacOS/MouseMapperMacHelper"
cp Resources/Helper-Info.plist "$HELPER/Contents/Info.plist"
cp build/HelperIcon.icns "$HELPER/Contents/Resources/AppIcon.icns"

strip -x "$APP/Contents/MacOS/MouseMapperMac" "$HELPER/Contents/MacOS/MouseMapperMacHelper" 2>/dev/null || true

# Assina de dentro para fora: primeiro o Helper, depois o app.
SIGN="${SIGN_IDENTITY:--}"
codesign --force --options runtime --sign "$SIGN" "$HELPER"
codesign --force --options runtime --sign "$SIGN" "$APP"
codesign --verify --deep --strict "$APP"

echo "Pronto: $APP ($(du -sh "$APP" | cut -f1))"

if [[ "${1:-}" == "--install" ]]; then
    # SIGTERM é tratado como "Sair": o Helper devolve o ponteiro aos ajustes do macOS antes.
    APP_PROCESSES='MouseMapperMac(Helper)?|MouseFixPro(Helper)?'
    pkill -TERM -x "$APP_PROCESSES" 2>/dev/null || true
    for _ in $(seq 1 50); do
        pgrep -x "$APP_PROCESSES" >/dev/null || break
        sleep 0.1
    done
    rm -rf "/Applications/Mouse Mapper Mac.app"
    cp -R "$APP" /Applications/
    open "/Applications/Mouse Mapper Mac.app"
    echo "Instalado em /Applications."
    if [[ -d "/Applications/Mouse Fix Pro.app" ]]; then
        echo "Mova a versão anterior, Mouse Fix Pro.app, para a Lixeira. Seus ajustes e perfis são preservados."
    fi
fi
