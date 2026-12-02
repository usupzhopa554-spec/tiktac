#!/data/data/com.termux/files/usr/bin/bash
# Использование: bash get.sh ЛОГИН/РЕПО
pkg install -y curl python >/dev/null 2>&1
curl -L -o tiktac.apk "https://github.com/$1/releases/download/latest/tiktac.apk"
echo "Открой в браузере: http://127.0.0.1:8080/tiktac.apk"
python -m http.server 8080
