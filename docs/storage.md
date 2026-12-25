# Хранилище worker-a

[Главная](../README_RU.md) · [Журнал проверок](verification.md)

## Назначение

Отдельное хранилище для данных будущей фоновой службы.
Системный диск не используется для экспериментов с расширением LVM.
Все проверки выполнены на искусственном наборе данных.

## Архитектура

Два дополнительных виртуальных диска по 6 ГиБ объединены
в группу томов vg_data.

```mermaid
flowchart TD
    A["Virtual disk 1 · 6 GiB"] --> P1["Physical volume 1"]
    B["Virtual disk 2 · 6 GiB"] --> P2["Physical volume 2"]
    P1 --> VG["vg_data · 11.99 GiB"]
    P2 --> VG
    VG --> LV["lv_app · 10 GiB"]
    VG --> R["Free extents · 1.99 GiB"]
    LV --> FS["ext4 · app_data"]
    FS --> M["/srv/app-data"]
```

| Параметр | Значение |
|---|---|
| Volume group | vg_data |
| Logical volume | lv_app |
| Файловая система | ext4 |
| Метка | app_data |
| Точка монтирования | /srv/app-data |
| Идентификатор в fstab | UUID файловой системы |
| Параметры монтирования | defaults,nodev,nosuid |
| Dump / fsck pass | 0 / 2 |

Имена `/dev/sdb` и `/dev/sdc` не считаются постоянными
идентификаторами физических дисков.

## Создание и расширение

| Параметр | До расширения | После расширения |
|---|---:|---:|
| Physical volumes | 1 | 2 |
| Logical volume | 4 ГиБ | 10 ГиБ |
| Inodes | 262144 | 655360 |
| Резерв vg_data | — | около 1,99 ГиБ |

Расширение логического тома и файловой системы
выполнено отдельными операциями.

После расширения размер файловой системы составил
около 9,8 ГиБ, занято 504 МиБ, доступно около 8,9 ГиБ.

[Исходные диски](screenshots/14-storage-before-lvm.png) ·
[Создание LVM](screenshots/15-lvm-created.png) ·
[Монтирование](screenshots/16-lvm-filesystem-mounted.png)

[Расширение VG](screenshots/21-lvm-vg-extended.png) ·
[Состояние до расширения ext4](screenshots/22-lvm-before-filesystem-resize.png) ·
[Расширение ext4](screenshots/23-lvm-filesystem-extended.png)

## Проверка целостности

Контрольный набор состоит из 1005 файлов:
пяти бинарных файлов по 100 МиБ и 1000 небольших файлов.

| Проверка | Результат |
|---|---|
| Исходный набор SHA256 | Создан |
| Доступность mount после reboot | Подтверждена |
| SHA256 после reboot | Совпадает |
| SHA256 после расширения | Совпадает |
| Итоговое состояние LVM и ext4 | Проверено |

[Исходная проверка](screenshots/17-storage-integrity-before.png) ·
[После reboot](screenshots/18-storage-integrity-after-reboot.png) ·
[После расширения](screenshots/24-storage-integrity-after-extension.png)

![Итоговое состояние хранилища](screenshots/25-storage-final-verification.png)

## Повторная проверка

На worker-a выполните следующие команды.
Они не изменяют конфигурацию хранилища.

```bash
hostname
lsblk -o NAME,SIZE,TYPE,FSTYPE,UUID,MOUNTPOINTS
sudo pvs
sudo vgs
sudo lvs -o +devices
findmnt --mountpoint /srv/app-data
df -hT /srv/app-data
df -i /srv/app-data
sudo findmnt --verify --verbose
```

Ожидается активный том lv_app размером 10 ГиБ,
смонтированная файловая система ext4 и свободные
экстенты в группе vg_data.

## Безопасность и ограничения

Перед изменением состава LVM необходимо проверить
идентичность устройств, принадлежность к VG,
существующие сигнатуры и наличие резервной копии.

Расширение LVM не является резервным копированием.
Уменьшение тома не используется как способ отката.

Проверена сохранность тестовых данных после перезагрузки
и расширения. Непрерывность работы приложения под нагрузкой
не проверялась: служба ещё не развёрнута.

Миграция данных между логическими томами и восстановление
метаданных LVM остаются отдельными упражнениями.
