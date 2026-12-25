# Тихое дыхание

Бесплатное приложение для спокойной практики диафрагмального дыхания:
визуальный ритм (лёгкие с диафрагмой, круг или только текст), мягкий звук,
вибрация на телефоне и таймер занятия. Без регистрации, рекламы и сбора
данных: всё хранится только на вашем устройстве, интернет не нужен.

## Скачать

| Ваше устройство | Скачать |
|---|---|
| **Телефон или планшет на Android** — версия 7.0 и новее | [**Скачать для Android**](https://github.com/estread11-dot/tihoe-dyhanie/releases/download/v1.1.0/tihoe-dyhanie-1.1.0-universal.apk) |
| **Компьютер** — Windows 10 или 11 (64-бит) | [**Скачать для Windows**](https://github.com/estread11-dot/tihoe-dyhanie/releases/download/v1.1.0/TihoeDyhanie-Setup-1.1.0.exe) |

Файл для Android один на все телефоны, в том числе старые: достаточно
Android 7.0, он вышел в 2016 году.

### Установка на Android

1. Скачайте файл на телефон и откройте его.
2. Когда телефон спросит, разрешите установку из этого источника.

### Установка на Windows

1. Скачайте файл и запустите его.
2. Если появится окно «Система Windows защитила ваш компьютер», нажмите
   **«Подробнее» → «Выполнить в любом случае»**.
3. Права администратора не нужны. Ярлык появится в меню «Пуск» и, если
   оставить галочку, на рабочем столе.

Удаляется как обычная программа: «Параметры → Приложения».

## Как это выглядит

![Главный экран в Windows](docs/screenshots/windows-home.png)

![Занятие в Windows](docs/screenshots/windows-session.png)

![Android: главный экран и четыре фазы квадратного дыхания](docs/screenshots/android.png)

## Возможности

- Три режима: без задержек, квадратное дыхание и свой ритм.
- Занятие на 1, 3, 5, 10 минут или своё время от 1 до 60.
- Пауза, в том числе автоматическая, если свернуть окно или приложение.
- Экран не гаснет во время занятия.
- На компьютере: **Пробел** — пауза, **Esc** — завершить.
- Светлая и тёмная тема, режим «уменьшить движение», история занятий.

Приложение не ставит диагнозов, не лечит и не обещает улучшения здоровья.
Если закружилась голова или стало неприятно — остановитесь и дышите как обычно.

## Для разработчиков

Одна кодовая база на Flutter: Android, Windows и веб (PWA). Подробности — в
[`tihoe_dyhanie/README.md`](tihoe_dyhanie/README.md).

```powershell
cd tihoe_dyhanie
flutter test
```

Установщик Windows собирается одной командой из корня репозитория (нужны
Flutter, инструменты C++ из Visual Studio и
[Inno Setup 6](https://jrsoftware.org/isinfo.php); в Windows должен быть
включён «Режим разработчика» — этого требуют плагины Flutter):

```powershell
powershell -ExecutionPolicy Bypass -File installer\build.ps1
```

Папка [`desktop/`](desktop/) — прежний способ запуска на ПК: веб-сборка в окне
браузера через локальный сервер на Node.js. Для обычной установки он не нужен.

## Лицензия

[MIT](LICENSE). Шрифт Roboto распространяется по
[своей лицензии](tihoe_dyhanie/assets/fonts/roboto_license.txt).

## In English

*Tikhoe Dykhanie* (“Quiet Breathing”) is a free, offline diaphragmatic
breathing practice app for Windows and Android. The interface is in Russian.
Download it from the
[releases page](https://github.com/estread11-dot/tihoe-dyhanie/releases/latest).
