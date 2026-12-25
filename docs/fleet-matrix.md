# Инвентаризация и проверка сети

[Главная](../README_RU.md) · [Журнал проверок](verification.md) · [VMware](screenshots/13-vmware-infrastructure.png)

## Состояние до применения Ansible

На каждой ВМ установлен системный диск 22 ГиБ. Имена интерфейсов приведены в порядке NAT, управление, приложения. В таблице указаны версии Python и заполнение корневой файловой системы на момент первичной проверки каждого узла.

| Узел | Интерфейсы | Python | ФС и размер тома / | Занято на / | Резерв VG |
|---|---|---|---|---|---|
| [admin-01](screenshots/01-admin-baseline.png) | ens33, ens34, — | не замерялся | ext4, 16 ГиБ | 32% | 4144 МиБ |
| [web-a](screenshots/08-web-a-initial-state.png) | ens33, ens34, ens35 | 3.12.3 | ext4, 16 ГиБ | 32% | около 4 ГиБ |
| [web-b](screenshots/09-web-b-initial-state.png) | ens160, ens192, ens224 | 3.9.25 | XFS, 18,98 ГиБ | 10% | 0 |
| [worker-a](screenshots/12-worker-a-initial-state.png) | ens33, ens34, ens35 | 3.12.3 | ext4, 16 ГиБ | 38% | около 4 ГиБ |

На web-b весь объём группы LVM распределён между корнем и swap. В самой файловой системе XFS при этом свободно около 18 ГиБ. На worker-a подключены два дополнительных диска по 6 ГиБ.

## Дополнительное хранилище worker-a

| Параметр | Значение |
|---|---|
| Дополнительные диски | 2 × 6 ГиБ |
| Physical volumes | 2 |
| Volume group | vg_data |
| Размер VG | 11,99 ГиБ |
| Logical volume | lv_app |
| Размер LV | 10 ГиБ |
| Свободно в VG | около 1,99 ГиБ |
| Файловая система | ext4 |
| Метка | app_data |
| Точка монтирования | /srv/app-data |
| Постоянное монтирование | UUID в /etc/fstab |

Хранилище расширено без размонтирования ext4.
После расширения проверены контрольные суммы
и сохранение конфигурации после перезагрузки.

[Архитектура LVM](storage.md) ·
[Резервное копирование](backup-restore.md) ·
[Итоговая проверка](screenshots/25-storage-final-verification.png)

## Различия веб-узлов

| Проверка | web-a | web-b |
|---|---|---|
| Семейство и пакеты | Ubuntu, APT / DEB | AlmaLinux, DNF / RPM |
| Настройка сети | Netplan | NetworkManager |
| Служба SSH | ssh.service | sshd.service |
| Файловая система / | ext4 | XFS |

На web-b [SELinux работает в Enforcing](screenshots/10-web-b-security-baseline.png). Все три интерфейса входят в зону public firewalld. Она разрешает ssh, cockpit и dhcpv6-client. Наличие разрешения не подтверждает запуск службы. Разделение зон по назначению запланировано. Правила UFW контроллера проверялись отдельно.

## Связность

Средний RTT указан в миллисекундах по трём ICMP-запросам. Для каждого направления получено 3 из 3 ответов. Прочерк означает отсутствие замера. [Маршруты и ping с web-b](screenshots/11-interserver-connectivity.png).

| Откуда | Куда | VMnet2 | VMnet3 |
|---|---|---:|---:|
| web-a | admin-01 | 0,584 | — |
| web-b | admin-01 | 0,471 | — |
| web-b | web-a | 0,357 | 0,302 |
| worker-a | admin-01 | 0,324 | — |
| worker-a | web-a | 0,366 | 0,543 |
| worker-a | web-b | 0,460 | 0,535 |

На web-b маршрут к 10.10.10.21 проходит через ens192, к 10.10.20.21 через ens224. Для повторной проверки с worker-a включите остальные ВМ и выполните

```bash
hostname
ip -br -4 addr
ip -4 route
for addr in 10.10.10.10 10.10.10.21 10.10.10.22 10.10.20.21 10.10.20.22; do
    ip route get "$addr"
    ping -c 3 -W 2 "$addr"
done
```

Ожидаемые интерфейсы worker-a — ens34 для управления и ens35 для приложений. Для проверки TCP из PowerShell на Windows выполните

```powershell
foreach ($ip in '10.10.10.10','10.10.10.21','10.10.10.22','10.10.10.31') {
    Test-NetConnection $ip -Port 22
}
```

На всех четырёх узлах получено `TcpTestSucceeded = True`. Аутентификация из Ansible и запреты межсетевого доступа проверяются отдельно.
