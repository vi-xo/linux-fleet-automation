# Приёмка admin-01

[Русская версия](../README_RU.md) · [English](../README.md)

22 декабря 2026 года. Проверки выполнены до первого коммита. Отчёт и снимок терминала относятся к отдельным запускам. Загрузочный диск — 22 ГиБ, корневой том — 16 ГиБ, резерв ubuntu-vg — 4144 МиБ. ВМ выделены 2 vCPU и 2 ГиБ ОЗУ.

| Этап | До изменения | Проверка и ожидание | Результат |
|---|---|---|---|
| Сети | Старые ВМ удалены | Сверить три сегмента с планом | [VMnet2, VMnet3 и VMnet8](screenshots/07-vmware-networks.png). Связность VMnet3 ещё не проверена |
| Маршруты | Два интерфейса | ip route, один маршрут по умолчанию | [Через ens33, шлюз 192.168.80.2](screenshots/02-admin-network.png) |
| SSH | Вход по паролю разрешён | sshd -t и sshd -T, запрет пароля и root | [Параметры подтверждены](screenshots/03-ssh-hardening.png). Вход labadmin по ключу успешен |
| UFW | Фильтрация отключена | Разрешить SSH только через ens34 из 10.10.10.0/24 | [Правило сохранилось после перезагрузки](screenshots/04-ufw-firewall.png) |
| Доступ | SSH ранее доступен через NAT | С Windows проверить TCP 22 по обоим адресам | [Management доступен, NAT заблокирован](screenshots/06-network-isolation.png) |
| Время | systemd-timesyncd | chronyc tracking и sources, выбран источник | [Chrony, Stratum 3, Normal](screenshots/05-chrony-sync.png) |
| APT | Перезагрузка и очистка явно не заданы | Проверить таймеры и параметры APT | [Оба таймера активны, автоочистка и перезагрузка отключены](evidence/admin-01-baseline.txt) |
| Приёмка | Настройки проверялись вручную | Запустить скрипт, ожидать код 0 | [42 PASS, 0 WARN, 0 FAIL](screenshots/01-admin-baseline.png) |

## Повторный сетевой тест

На сервере выполните `ip -4 -br addr`. При изменении адреса DHCP замените второй IP в командах PowerShell на текущий адрес ens33.

```powershell
Test-NetConnection 10.10.10.10 -Port 22
Test-NetConnection 192.168.80.128 -Port 22
```

Ожидаемые значения TcpTestSucceeded — True и False соответственно. Для проверки причины отказа сразу после теста выполните на сервере

```bash
sudo journalctl -k --since '5 minutes ago' --no-pager | grep 'UFW BLOCK' | grep 'IN=ens33 ' | grep 'DPT=22 '
```

## Recovery

При потере SSH откройте консоль VMware и проверьте адрес ens34, синтаксис SSH и правила UFW. Если отсутствует только разрешающее правило управления, восстановите его для адресов этого стенда.

```bash
ip -4 -br addr
sudo sshd -t
sudo ufw status numbered
```

```bash
sudo ufw allow in on ens34 from 10.10.10.0/24 to 10.10.10.10 port 22 proto tcp
```

Повторите сетевой тест и вход по ключу из новой сессии. При ошибке конфигурации SSH восстановите последнюю рабочую версию изменённого файла и выполните `sudo sshd -t && sudo systemctl reload ssh`. Это инструкция для оператора. Аварийное восстановление ещё не отрабатывалось.
