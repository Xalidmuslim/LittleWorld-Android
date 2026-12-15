# Маленький мир — 0.1.0

Локальная детская игра Godot 4.4.1 (Compatibility), горизонтальная ориентация. Восемь зон: дом, ферма, фигуры и цвета, сад, пазл, рисование, пары, питомец. Без рекламы, покупок, аккаунтов, сети и музыки. Графика — стилизованная 2D; русские подсказки синтезированы eSpeak. Таймер одной сессии, не системный родительский контроль.

## Сборка
В GitHub Actions откройте Android APK. Генератор создаёт локальные SVG, WAV, JSON и game_data.gd. Затем запускаются проверки контента, импорт Godot, smoke tests, экспорт ARM64 APK, проверка подписи, архитектуры и отсутствия INTERNET. Артефакт: LittleWorld-Android-v0.1.0. Debug-ключ временный; постоянный ключ потребуется для обновлений без переустановки.

## Локальный запуск
Linux: установите Python 3 и espeak, выполните `python3 make_assets.py`, затем `python3 -c 'from pathlib import Path; import json; Path("game_data.gd").write_text("extends RefCounted\nconst ZONES = "+json.dumps(json.loads(Path("game.json").read_text())["zones"],ensure_ascii=False,indent=2)+"\n")'`. Импортируйте project.godot в Godot 4.4.1. Для Android установите SDK, Java 17 и export templates.

## Статус
Исходный прототип. До фактической сборки и проверки на устройстве не считать APK готовым. Полноценный интерактивный 3D-мир пока не реализован.
