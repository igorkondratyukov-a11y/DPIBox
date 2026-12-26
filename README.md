# DPIBox 1.o1

**A cross-platform DPI circumvention toolkit powered by zapret2 and ByeDPI.**

[English](#english) | [Русский](#русский)

---

# English

## Overview

DPIBox is a cross-platform DPI circumvention toolkit for Windows and Linux. It provides two operating modes based on the zapret2 and ByeDPI network engines, along with a unified interface for managing configurations, testing strategies and controlling system services.

The project is designed to simplify the management of DPI circumvention tools while preserving access to configurable strategies and domain lists.

### Key features

- Support for Windows x86-64, Linux x86-64 and Linux ARM64.
- Two independent operating modes.
- Automatic strategy testing.
- Manual selection of alternative configurations.
- Custom domain lists and exclusions.
- Optional system autostart.
- Integration with multiple Linux init systems.
- A unified command-line management interface.

## Operating modes

### DPIBox — system-wide mode

DPIBox is the primary operating mode developed for this project and based on zapret2 v1.0.9.

It processes network traffic at the system level using the following components:

- `winws2` on Windows.
- `nfqws2` on Linux.

This mode requires administrator privileges on Windows or root privileges on Linux.

It is intended for system-wide operation and does not require individual applications to be configured to use a proxy.

### ExtraBox — proxy-based mode

ExtraBox is an alternative operating mode based on ByeDPI.

Unlike the primary DPIBox mode, ExtraBox operates as a local SOCKS5 proxy.

Default proxy address:

- Host: `127.0.0.1`
- Port: `1080`
- Protocol: SOCKS5

ExtraBox does not require root or administrator privileges for normal operation. Applications must be configured to use the local proxy.

DPIBox and ExtraBox should not be used simultaneously.

## Supported platforms

| Operating system | Architecture |
|---|---|
| Windows | x86-64 |
| Linux | x86-64 |
| Linux | ARM64 |

### Linux requirements

- Bash
- curl
- nftables
- A supported CPU architecture

### Supported init systems

- systemd
- OpenRC
- runit
- dinit
- SysVinit

## Getting started

### Windows

1. Download and extract the release archive.
2. Run `service.bat` as administrator.
3. Select option `4` to perform automatic strategy testing.
4. Select option `1` to enable autostart.

For a one-time launch, use:

```bat id="a6q5px"
general.bat
```

### Linux

Run the service management script from the project directory:

```bash id="4g3kmu"
sudo ./service.sh
```

Then:

1. Select option `4` to perform automatic strategy testing.
2. Select option `1` to enable autostart.

For a one-time launch, use:

```bash id="w2t7fs"
sudo ./general.sh
```

### ExtraBox

ExtraBox can be launched through the management menu or directly using:

- `extrabox.bat` on Windows.
- `extrabox.sh` on Linux.

## Configuration

DPIBox provides configurable domain lists and alternative strategies.

| Path | Description |
|---|---|
| `lists/general.txt` | Domains to process |
| `lists/exclude.txt` | Domains excluded from processing |
| `strategies/*.txt` | Alternative strategy configurations |
| `alts/` | Alternative launch scripts |

## Compatibility and limitations

Before starting DPIBox:

- Disable other DPI circumvention tools, such as zapret or GoodbyeDPI.
- Disable VPN connections to prevent network configuration conflicts.
- Ensure that another instance of DPIBox or ExtraBox is not running.

Antivirus software may flag WinDivert because it operates with low-level network traffic. This behavior is associated with its functionality and does not, by itself, indicate malicious activity.

The effectiveness of each strategy depends on the network environment and the internet service provider.

## Third-party components

DPIBox uses the following external projects:

- [zapret2 v1.0.9](https://github.com/bol-van/zapret2) — system-wide network traffic processing.
- [ByeDPI](https://github.com/hufrea/byedpi) — proxy-based network traffic processing.
- [WinDivert](https://github.com/basil00/WinDivert) — network packet processing on Windows.
- Cygwin runtime — Windows compatibility components included in the zapret2 release.

DPIBox is an independent integration project. It is not an official distribution of zapret2 or ByeDPI.

---

# Русский

## Описание проекта

DPIBox — кросплатформенный инструмент обхода DPI для Windows и Linux. Проект объединяет два режима работы на базе сетевых движков zapret2 и ByeDPI, предоставляя единый интерфейс управления конфигурациями, тестирования стратегий и настройки системных служб.

Основная задача проекта — упростить использование и обслуживание инструментов обхода DPI, сохранив возможность гибкой настройки стратегий и списков доменов.

### Основные возможности

- Поддержка Windows x86-64, Linux x86-64 и Linux ARM64.
- Два независимых режима работы.
- Автоматическое тестирование стратегий.
- Ручной выбор альтернативных конфигураций.
- Настраиваемые списки доменов и исключений.
- Опциональная настройка автозапуска.
- Интеграция с несколькими Linux init-системами.
- Единый интерфейс управления через командную строку.

## Режимы работы

### DPIBox — системный режим

DPIBox является основным режимом работы, разработанным в рамках проекта на базе zapret2 версии 1.0.9.

Режим осуществляет обработку сетевого трафика на системном уровне с использованием следующих компонентов:

- `winws2` — Windows.
- `nfqws2` — Linux.

Для работы требуются права администратора в Windows или права root в Linux.

Системный режим не требует отдельной настройки прокси в каждом приложении.

### ExtraBox — прокси-режим

ExtraBox — альтернативный режим работы на базе ByeDPI.

В отличие от основного режима DPIBox, ExtraBox функционирует в качестве локального SOCKS5-прокси.

Параметры прокси по умолчанию:

- Адрес: `127.0.0.1`
- Порт: `1080`
- Протокол: SOCKS5

Для обычной работы ExtraBox не требуются права администратора или root. Приложения необходимо настроить на использование локального прокси.

Не рекомендуется одновременно запускать DPIBox и ExtraBox.

## Поддерживаемые платформы

| Операционная система | Архитектура |
|---|---|
| Windows | x86-64 |
| Linux | x86-64 |
| Linux | ARM64 |

### Требования для Linux

- Bash
- curl
- nftables
- Поддерживаемая архитектура процессора

### Поддерживаемые init-системы

- systemd
- OpenRC
- runit
- dinit
- SysVinit

## Начало работы

### Windows

1. Скачайте и распакуйте архив релиза.
2. Запустите `service.bat` от имени администратора.
3. Выберите пункт `4` для автоматического тестирования стратегий.
4. Выберите пункт `1` для настройки автозапуска.

Для разового запуска используйте:

```bat id="v4o6km"
general.bat
```

### Linux

Запустите скрипт управления из каталога проекта:

```bash id="h9x4fd"
sudo ./service.sh
```

Затем:

1. Выберите пункт `4` для автоматического тестирования стратегий.
2. Выберите пункт `1` для установки автозапуска.

Для разового запуска используйте:

```bash id="m8c2rt"
sudo ./general.sh
```

### ExtraBox

ExtraBox доступен через меню управления или отдельные скрипты:

- `extrabox.bat` — Windows.
- `extrabox.sh` — Linux.

## Конфигурация

DPIBox поддерживает пользовательские списки доменов и альтернативные стратегии.

| Путь | Назначение |
|---|---|
| `lists/general.txt` | Домены для обработки |
| `lists/exclude.txt` | Исключения из обработки |
| `strategies/*.txt` | Конфигурации альтернативных стратегий |
| `alts/` | Скрипты альтернативного запуска |

## Совместимость и ограничения

Перед запуском DPIBox:

- Отключите другие инструменты обхода DPI, например zapret или GoodbyeDPI.
- Отключите VPN во избежание конфликтов сетевых конфигураций.
- Убедитесь, что другая копия DPIBox или ExtraBox не запущена.

Антивирусное программное обеспечение может выдавать предупреждения о WinDivert из-за его низкоуровневой работы с сетевым трафиком. Такое предупреждение само по себе не означает наличия вредоносного кода.

Эффективность стратегий зависит от сетевого окружения и особенностей интернет-провайдера.

## Сторонние компоненты

В DPIBox используются следующие сторонние проекты:

- [zapret2 v1.0.9](https://github.com/bol-van/zapret2) — системная обработка сетевого трафика.
- [ByeDPI](https://github.com/hufrea/byedpi) — обработка трафика через прокси.
- [WinDivert](https://github.com/basil00/WinDivert) — обработка сетевых пакетов в Windows.
- Cygwin runtime — компоненты совместимости Windows, входящие в состав релиза zapret2.

DPIBox является самостоятельным проектом интеграции и управления перечисленными компонентами и не представляет собой официальную сборку zapret2 или ByeDPI.

---

**DPIBox 1.o1**

Special thanks to : bol-van, hufrea
