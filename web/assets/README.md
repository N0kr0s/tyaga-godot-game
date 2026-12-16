# Горизонтальные экраны TYAGA

Обе иллюстрации созданы встроенным imagegen на основе существующих рисунков, затем подготовлены в PNG 1920×1080. Оригиналы landscape1.png и web/landscape2.png сохранены.

- auth-landscape-v1.png — исходник горизонтального фона входа. Публикуется в public/auth локальной серверной копии и на theseus; из PCK исключён.
- loader-landscape-v1.png — горизонтальный фон загрузчика, задан в project.godot как boot_splash/image; HTML использует штатный GODOT_SPLASH.

Промпт входа: preserve exact Yanibox face, cream hoodie and coffee mug, muted Russian courtyard cartoon style; wide horizontal composition with character at left and quiet courtyard wall at right for HTML logo/login; no UI, no added heading, safe margins for phone cropping.

Промпт загрузчика: preserve Nokros, glasses/headphones, black hoodie, laptop with strawberry/Linux stickers and black cat; group at left 55%, quiet near-black room at right for live loading UI; same cartoon style, no embedded interface or lettering.

HTML-шаблон: web/tyaga_shell.html. Исходники входа: /home/nokros/Documents/tyaga-server-progression/public/auth. Логика Twitch/challenge в script.js не менялась. Страница входа адаптируется к обеим ориентациям; в вертикальной используется сохранённая landscape1.png. На загрузчике игры вертикальное положение блокируется отдельной плашкой, а загрузка файлов продолжается.

Загрузчик размещает рисунок уменьшенным по центру; логотип сверху, живой прогресс и подсказка снизу. HTML скрывается после завершения запуска движка и сигнала `tyaga:first-frame` из `scripts/auth_auto.gd` после отрисовки первого кадра. Поэтому при изменении этого протокола HTML и PCK необходимо публиковать вместе. Если первый кадр не появился за 15 секунд после запуска движка, показывается ошибка с перезагрузкой.

Бэкапы перед изменениями: /home/nokros/Documents/tyaga-backups/landscape-20261215 (локально), /home/nokros/tyaga-backups/landscape-20261215 (theseus: auth-before и game-before; vdsina: nginx-tyaga.conf).

Перед публикацией центрированного загрузчика сохранена полная предыдущая веб-сборка на theseus: /home/nokros/tyaga-backups/loader-center-20261216-133746/game-before.

Проверки: экспортировать Web в отдельную папку, установить Playwright в окружение разработки и запустить tests/web/check_landscape.cjs с NODE_PATH на его node_modules и TYAGA_WEB_EXPORT на папку экспорта. Проверяются обе ориентации входа, query/hash challenge, touch, плашка загрузчика после запуска, прогресс/ошибки, отсутствие движка и запуск настоящего Web-экспорта. Сетевые запросы авторизации в последней проверке подменяются, реальные аккаунты не используются. Нативные тесты авторизации: tests/auth/test_auth_flow.gd.
