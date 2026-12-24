# Anrox OS

Рабочий стол для Debian 13 в стиле консоли сайта AnroxComputers: красное на чёрном, экран загрузки, строки развёртки,
звуки старого ПК. Ставится отдельной сессией рядом с GNOME и ничего в нём не меняет.

## Установка

Собрать пакет на Debian и поставить его:

    bash tools/build-deb.sh
    sudo apt install ./anrox-desktop_1.0.8_all.deb

Затем выйти из сеанса, на экране входа нажать шестерёнку и выбрать **ANROX OS**. Удаление: `sudo apt remove anrox-desktop`.
Нужен Quickshell 0.3+ (команда `qs`), в репозитории Debian 13 его нет.

## Клавиши

| Клавиши | Действие |
| --- | --- |
| Super | меню; можно сразу печатать имя программы |
| Super+T | терминал |
| Super+E | файлы |
| Super+I | параметры |
| Super+L | блокировка |
| Super+стрелки | развернуть, прижать окно к краю |
| Super+1…4, Super+Shift+1…4 | перейти в сектор, отправить туда окно |
| Alt+Tab, Alt+F4 | переключить, закрыть окно |
| Print, Shift+Print | снимок экрана, снимок области |
| Super+F12 | эффект монитора: выкл / строки / полный |
| Ctrl+Alt+Delete | завершение работы |

## Устройство

- `root/usr/share/anrox-desktop/shell` — оболочка (QML, Quickshell); палитра в `Theme.qml`
- `root/usr/share/anrox-desktop/labwc` — клавиши и меню окон; своя копия кладётся в `~/.config/anrox/labwc`
- `root/usr/share/anrox-desktop/bin` — запуск сеанса, `anrox-ctl`, `anrox-term`
- `root/usr/share/themes/Anrox` — рамки окон, GTK 3 и GTK 4
- `tools/gen_assets.py`, `tools/gen_icons.py` — звуки, курсоры, текстуры, папки
- `tools/build-deb.sh` — сборка пакета (на Debian)
- `tools/test-headless.sh`, `tools/test-steps.sh` — проверка на невидимом экране

Настройки пользователя: `~/.config/anrox/settings.json`.

## Чужие части

- `root/usr/share/themes/Anrox/gtk-4.0/layout.css` — отступы взяты из libadwaita, LGPL-2.1+
- Quickshell, labwc, GTK, значки Papirus и Adwaita, шрифт Terminus в проект не входят: их ставит система
