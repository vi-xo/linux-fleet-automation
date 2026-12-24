# Автоматизация Linux-серверов

[English version](README.md) · [Журнал проверок](docs/verification.md)

## Стенд

Четыре виртуальные машины VMware Workstation используют 8 vCPU и 9 ГиБ ОЗУ суммарно. ОС установлены вручную. Проверены адресация и связь между узлами. Настройка веб-служб, фоновой задачи и ролей Ansible запланирована.

| Host | Назначение | ОС | VMnet2 | VMnet3 | RAM |
|---|---|---|---|---|---|
| admin-01 | Управление | Ubuntu 24.04.5 LTS | 10.10.10.10 | — | 2 GiB |
| web-a | Веб-сервер | Ubuntu 24.04.5 LTS | 10.10.10.21 | 10.10.20.21 | 2 GiB |
| web-b | Веб-сервер | AlmaLinux 9.9 | 10.10.10.22 | 10.10.20.22 | 2 GiB |
| worker-a | Фоновые задачи | Ubuntu 24.04.5 LTS | 10.10.10.31 | 10.10.20.31 | 3 GiB |

![Четыре ВМ в VMware](docs/screenshots/13-vmware-infrastructure.png)

## Сети

```mermaid
flowchart TD
    W["Windows · 10.10.10.1"] --- M["VMnet2 · 10.10.10.0/24"]
    M --- C["admin-01"]
    M --- A["web-a"]
    M --- B["web-b"]
    M --- D["worker-a"]
    A --- P["VMnet3 · 10.10.20.0/24"]
    B --- P
    D --- P
```

Все четыре ВМ также подключены к VMnet8 (NAT, DHCP). Единственный шлюз по умолчанию — 192.168.80.2. Управление идёт через VMnet2. В VMnet3 входят только три целевых узла. Линии на схеме показывают подключения к сетям.

[Сравнение ОС и матрица проверок](docs/fleet-matrix.md)

После перезагрузки admin-01 вход по ключу через VMnet2 сохранился. На NAT-адресе ping проходил, а UFW блокировал TCP 22.

[Сети VMware](docs/screenshots/07-vmware-networks.png) · [Маршруты](docs/screenshots/02-admin-network.png) · [Правила UFW](docs/screenshots/04-ufw-firewall.png)

![Проверка SSH из Windows через две сети](docs/screenshots/06-network-isolation.png)

## Запуск проверки

На настроенном контроллере изучите [Bash-скрипт](scripts/checks/verify-baseline.sh) перед запуском с правами root. Выполните из корня репозитория

```bash
bash -n scripts/checks/verify-baseline.sh &&
sudo bash scripts/checks/verify-baseline.sh
echo "$?"
```

В [сохранённом отчёте](docs/evidence/admin-01-baseline.txt) прошли все 42 проверки. Код 0 означает успех, 1 — ошибку, 2 — только предупреждения. Скрипт рассчитан на конкретные имя хоста, интерфейсы, адреса и схему LVM. Установка сервера и сетевые тесты с Windows выполняются отдельно.

<details>
<summary>Отчёт контроллера · 42 проверки пройдены</summary>

![Результаты проверки](docs/screenshots/01-admin-baseline.png)

</details>

## Восстановление и ограничения

Скрипт не меняет конфигурацию. При настройке UFW держите открытой консоль VMware и проверьте второе SSH-подключение до закрытия первого. При потере доступа восстановите правило управления через консоль и повторите оба сетевых теста. [Порядок восстановления](docs/verification.md#recovery). Восстановление из снимка и независимой резервной копии пока не проверено.
