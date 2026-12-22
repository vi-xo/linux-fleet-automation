# Автоматизация Linux-серверов

[English version](README.md) · [Журнал проверок](docs/verification.md)

После перезагрузки **admin-01** вход по SSH с Windows через VMnet2 сохранился. Через NAT та же машина отвечала на ping, но UFW блокировал подключения к TCP-порту 22. Это позволило проверить доступность сервера и ограничение доступа к SSH по отдельности.

Первый этап охватывает один управляющий сервер Ubuntu Server 24.04 LTS в VMware Workstation. Он настроен вручную. Развёртывание трёх целевых узлов и разработка ролей Ansible запланированы.

## Сеть

```mermaid
flowchart TD
    W["Windows · 10.10.10.1"] -->|SSH| M["VMnet2 · Управление"]
    M --> A["admin-01 · ens34 · 10.10.10.10"]
    A -->|ens33 · DHCP| N["VMnet8 · NAT"]
    N -->|APT и NTP| I["Интернет"]
    W -->|TCP 22 через VMnet8| F["UFW на ens33 · блокировка"]
```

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
