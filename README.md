# TikTac: приложение в стиле TikTok с модами

Функции: вертикальная лента, цвет и иконка лайка, репосты в сообщения,
личные чаты, режим призрака, включение и выключение модов.

## Запуск через Termux + GitHub
1. Создай пустой репозиторий на GitHub (например tiktac).
2. В Termux, в папке с проектом:
   pkg install git
   git init
   git add .
   git commit -m "start"
   git branch -M main
   git remote add origin https://github.com/ЛОГИН/tiktac.git
   git push -u origin main
   (вместо пароля вводишь токен: GitHub > Settings > Developer settings > Tokens)
3. На GitHub во вкладке Actions подожди зелёную галочку (5-10 минут).
4. В Termux: bash get.sh ЛОГИН/tiktac
5. Открой http://127.0.0.1:8080/tiktac.apk в браузере телефона, скачай и установи.
