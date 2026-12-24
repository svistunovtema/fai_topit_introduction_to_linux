#!/bin/bash

set -eo pipefail
umask 077
export PATH="$PATH:/usr/sbin:/sbin"

log=PASSPORT/log/report.log
tmp=
output=
root_command=()

# ФУНКЦИИ

usage() {
    echo "Использование: ${0##*/} [файл_отчёта]"
    echo "  -h, --help  Справка. Отчёт по умолчанию: PASSPORT/inventory.txt"
}

die() {
    echo "Ошибка: $1" >&2
    exit "${2:-1}"
}

check_tool() {
    command -v "$1" >/dev/null && return 0
    echo "Утилита $1 не найдена. Установите пакет: $2." >&2
    return 1
}

check_privileges() {
    rights="запуск от root"

    (( EUID == 0 )) && return 0

    [[ " $(id -nG) " == *" sudo "* ]] ||
        die "Требуются права root или членство в группе sudo."

    check_tool sudo sudo

    sudo -u root -- true ||
        die "sudo не смог выполнить команду от root."

    root_command=(sudo -u root --)
    rights="пользователь из группы sudo, привилегированные команды выполняются через sudo"
}

dmi_value() {
    local value

    value=$("${root_command[@]}" /usr/sbin/dmidecode -s "$1" 2>/dev/null) ||
        value=

    echo "${value:-Недоступно}"
}

write_section() {
    echo "=== $1 ==="
    [[ -s "$tmp/$2.tmp" ]] && cat "$tmp/$2.tmp" || echo "нет данных"
    echo
}

log_run() {
    echo "Скрипт был запущен: $(date) | формат отчёта: v5" >> "$log"
}

cleanup() {
    if [[ -n "$output" ]]; then
        rm -f -- "$output"
    fi

    if [[ -n "$tmp" ]]; then
        rm -rf -- "$tmp"
    fi
}

# ОБРАБОТКА АРГУМЕНТОВ

case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    --) shift ;;
    -*) die "Неизвестный параметр: $1" 2 ;;
esac

report=${1-PASSPORT/inventory.txt}

[[ $# -le 1 && -n "$report" ]] ||
    die "Укажите один файл отчёта." 2

# ПРОВЕРКА ПРАВ И УТИЛИТ

check_privileges

check_tool getent libc-bin
check_tool chage passwd
check_tool ps procps
check_tool lsblk util-linux
check_tool blockdev util-linux
check_tool blkid util-linux
check_tool findmnt util-linux
check_tool df coreutils

[[ "$(realpath -m -- "$report")" != "$(realpath -m -- "$log")" &&
   ! "$report" -ef "$log" ]] ||
    die "Отчёт и лог должны быть разными файлами." 2

# ОБРАБОТКА ЗАВЕРШЕНИЯ СКРИПТА

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

mkdir -p PASSPORT/log PASSPORT/tmp

tmp=$(mktemp -d PASSPORT/tmp/run.XXXXXX)

# ЭТАП 1. СБОР ДАННЫХ

# Основная информация о системе

for command in date hostname whoami who pwd ls; do
    "$command" > "$tmp/$command.tmp"
done

uname -s > "$tmp/kernel.tmp"
uname -r >> "$tmp/kernel.tmp"

getconf LONG_BIT > "$tmp/bits.tmp"

grep '^PRETTY_NAME=' /etc/os-release > "$tmp/os.tmp" || true

grep -m1 '^model name' /proc/cpuinfo > "$tmp/cpu.tmp" || true
grep -m1 '^cpu MHz' /proc/cpuinfo > "$tmp/freq.tmp" || true
grep -c '^processor' /proc/cpuinfo > "$tmp/cores.tmp" || true

check_tool lscpu util-linux &&
    LC_ALL=C lscpu > "$tmp/lscpu.tmp" &&
    grep -i cache "$tmp/lscpu.tmp" > "$tmp/cache.tmp" || true

check_tool free procps &&
    free -h > "$tmp/ram.tmp" || true

if check_tool /usr/sbin/dmidecode dmidecode; then
    dmi_value baseboard-manufacturer > "$tmp/board.tmp"
    dmi_value baseboard-product-name >> "$tmp/board.tmp"
    dmi_value bios-version > "$tmp/bios.tmp"
    dmi_value bios-release-date >> "$tmp/bios.tmp"
fi

check_tool lspci pciutils &&
    lspci > "$tmp/pci.tmp" || true

printf 'Формат отчёта: v5\nПрава: %s\n' "$rights" > "$tmp/rights.tmp"

# ПОЛЬЗОВАТЕЛИ

getent passwd > "$tmp/passwd.tmp"

: > "$tmp/lastlog2.tmp"

if check_tool lastlog2 'lastlog2 libpam-lastlog2'; then
    LC_ALL=C lastlog2 -a > "$tmp/lastlog2.tmp" 2>/dev/null ||
        "${root_command[@]}" env LC_ALL=C lastlog2 -a \
        > "$tmp/lastlog2.tmp" 2>/dev/null ||
        : > "$tmp/lastlog2.tmp"
fi

{
    echo "lastlog2 читает базу последних входов. lslogins даёт сводку по учётным записям."

    while IFS=: read -r name unused uid rest; do

        [[ "$name" == root || "$uid" -ge 1000 ]] || continue

        groups=$(id -nG -- "$name" 2>/dev/null) || groups=

        last_login=$(awk -v name="$name" '
            $1 == name && NF >= 7 && $(NF-2) ~ /:/ {
                print $(NF-5), $(NF-4), $(NF-3), $(NF-2), $(NF-1), $NF
                exit
            }
        ' "$tmp/lastlog2.tmp")

        info=$(LC_ALL=C chage -l -- "$name" 2>/dev/null) ||
            info=$("${root_command[@]}" env LC_ALL=C \
            chage -l -- "$name" 2>/dev/null) || info=

        changed=$(printf '%s\n' "$info" |
            sed -n 's/^Last password change[[:space:]]*:[[:space:]]*//p')

        printf 'Имя: %s | UID: %s | Группы: %s\n  Последний вход: %s\n  Последняя смена пароля: %s\n\n' \
            "$name" "$uid" "${groups:-нет данных}" \
            "${last_login:-нет данных}" "${changed:-нет данных}"

    done < "$tmp/passwd.tmp"

} > "$tmp/users.tmp"

# ПАРАМЕТРЫ SSH

if check_tool sshd openssh-server &&
    "${root_command[@]}" "$(command -v sshd)" -T -ddd \
    > "$tmp/sshd.tmp" 2>&1; then

    {
        echo "Глобальные параметры sshd. Правила Match зависят от подключения."

        for key in permitrootlogin port logingracetime maxauthtries \
            passwordauthentication pubkeyauthentication; do

            value=$(awk -v key="$key" '
                tolower($1) == key {print $2}
            ' "$tmp/sshd.tmp" | paste -sd ',' -)

            source=$(sed -nE \
                "s/^debug3: (.*:[0-9]+) setting $key[[:space:]].*/\1/Ip" \
                "$tmp/sshd.tmp" | sed -n '1p')

            origin=${source:+"явно задано: $source"}

            echo "$key: ${value:-нет данных} (${origin:-по умолчанию})"

        done

    } > "$tmp/ssh.tmp"

else

    echo "Недоступно: не удалось получить настройки через sshd -T." \
        > "$tmp/ssh.tmp"

    [[ ! -s "$tmp/sshd.tmp" ]] ||
        tail -n 1 "$tmp/sshd.tmp" >> "$tmp/ssh.tmp"

fi

# ПРОЦЕССЫ И УЧЁТНЫЕ ЗАПИСИ

LC_ALL=C ps -ww -eo pid,ppid,user:32,pmem,args --sort=-pmem |
    sed -n '1,6p' > "$tmp/top.tmp"

{
    echo "Пользователи с пустым паролем в /etc/shadow:"

    names=$("${root_command[@]}" awk -F: '$2 == "" {print $1}' \
        /etc/shadow) ||
        names="Недоступно: не удалось прочитать /etc/shadow."

    echo "${names:-Не найдены.}"

    echo "Пользователи с UID 0, кроме root:"

    names=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' \
        "$tmp/passwd.tmp")

    echo "${names:-Не найдены.}"

} > "$tmp/suspicious.tmp"

find /usr/bin /usr/sbin -type f -perm -4000 -print \
    > "$tmp/suid.tmp" ||
    echo "Список может быть неполным: find завершился с ошибкой." \
    >> "$tmp/suid.tmp"

# НОВЫЕ РАЗДЕЛЫ ПР №4

# 1. ДИСКИ

LC_ALL=C lsblk -dn -e7 -o PATH,TYPE,SIZE \
    > "$tmp/disks_raw.tmp"

{
    echo "Устройство | Объём | Размер сектора (байт) | Количество секторов по 512 байт | Модель"

    while read -r device type size; do

        [[ "$type" == "disk" ]] || continue

        sector_size=$("${root_command[@]}" env LC_ALL=C \
            blockdev --getss "$device" 2>/dev/null) || sector_size=

        sector_count=$("${root_command[@]}" env LC_ALL=C \
            blockdev --getsz "$device" 2>/dev/null) || sector_count=

        model=$(LC_ALL=C lsblk -dn -o MODEL "$device" 2>/dev/null |
            sed 's/^[[:space:]]*//;s/[[:space:]]*$//') || model=

        printf '%s | %s | %s | %s | %s\n' \
            "$device" "${size:-—}" "${sector_size:-—}" \
            "${sector_count:-—}" "${model:-—}"

    done < "$tmp/disks_raw.tmp"

} > "$tmp/disks.tmp"

# 2. РАЗДЕЛЫ

LC_ALL=C lsblk -ln -e7 -o PATH,TYPE \
    > "$tmp/devices_raw.tmp"

{
    echo "Раздел | Родительский диск | Размер | Таблица разделов | PARTUUID"

    while read -r device type; do

        [[ "$type" == "disk" ]] || continue

        table=$(LC_ALL=C lsblk -dn -o PTTYPE "$device" \
            2>/dev/null) || table=

        LC_ALL=C lsblk -nr -o PATH,TYPE,SIZE "$device" \
            > "$tmp/children.tmp"

        found=0

        while read -r part part_type size; do

            [[ "$part_type" == "part" ]] || continue

            parent=$(LC_ALL=C lsblk -dn -o PKNAME "$part" \
                2>/dev/null) || parent=

            [[ "/dev/$parent" == "$device" ]] || continue

            found=1

            partuuid=$("${root_command[@]}" env LC_ALL=C \
                blkid -s PARTUUID -o value "$part" \
                2>/dev/null) || partuuid=

            printf '%s | %s | %s | %s | %s\n' \
                "$part" "$device" "${size:-—}" \
                "${table:-—}" "${partuuid:-—}"

        done < "$tmp/children.tmp"

        if [[ "$found" -eq 0 ]]; then
            printf '— | %s | — | %s | —\n' \
                "$device" "${table:-—}"
        fi

    done < "$tmp/devices_raw.tmp"

} > "$tmp/partitions.tmp"

# 3. ФАЙЛОВЫЕ СИСТЕМЫ

LC_ALL=C lsblk -f -e7 > "$tmp/lsblk_fs.tmp"

LC_ALL=C df -hT > "$tmp/df.tmp"

{
    echo "Устройство | Тип ФС | UUID | Метка | Размер ФС | Занято | Использование"

    while read -r device type; do

        [[ "$type" != "rom" ]] || continue

        fstype=$("${root_command[@]}" env LC_ALL=C \
            blkid -s TYPE -o value "$device" \
            2>/dev/null) || fstype=

        uuid=$("${root_command[@]}" env LC_ALL=C \
            blkid -s UUID -o value "$device" \
            2>/dev/null) || uuid=

        label=$("${root_command[@]}" env LC_ALL=C \
            blkid -s LABEL -o value "$device" \
            2>/dev/null) || label=

        # Диски с разделами без собственной ФС уже описаны выше.
        if [[ "$type" == "disk" && -z "$fstype" ]]; then
            continue
        fi

        # Внутренние устройства LVM без ФС здесь не нужны.
        if [[ "$type" != "part" && -z "$fstype" ]]; then
            continue
        fi

        fs_size=
        used=
        percent=

        # Определяем точку монтирования устройства.
        mountpoint=$(LC_ALL=C findmnt -rn -S "$device" \
            -o TARGET 2>/dev/null | sed -n '1p') || mountpoint=

        if [[ -n "$mountpoint" ]]; then

            printf -v mountpoint '%b' "$mountpoint"

            stats=$(LC_ALL=C df -h \
                --output=size,used,pcent -- "$mountpoint" \
                2>/dev/null |
                awk '$3 ~ /%$/ {print $1, $2, $3}') || stats=

            if [[ -n "$stats" ]]; then
                read -r fs_size used percent <<< "$stats"
            fi

        else

            # Для несмонтированной ФС пробуем получить её размер.
            fs_size=$(LC_ALL=C lsblk -dn -o FSSIZE "$device" \
                2>/dev/null) || fs_size=

        fi

        printf '%s | %s | %s | %s | %s | %s | %s\n' \
            "$device" "${fstype:-—}" "${uuid:-—}" \
            "${label:-—}" "${fs_size:-—}" \
            "${used:-—}" "${percent:-—}"

    done < "$tmp/devices_raw.tmp"

    echo
    echo "Дополнительная информация lsblk -f:"
    cat "$tmp/lsblk_fs.tmp"

    echo
    echo "Использование пространства df -hT:"
    cat "$tmp/df.tmp"

} > "$tmp/filesystems.tmp"

# 4. ТОЧКИ МОНТИРОВАНИЯ

LC_ALL=C findmnt -rn --real -o SOURCE,TARGET,FSTYPE,OPTIONS \
    > "$tmp/mounts_raw.tmp" || true

"${root_command[@]}" env LC_ALL=C findmnt \
    --fstab --evaluate -rn -o SOURCE,TARGET,FSTYPE \
    > "$tmp/fstab_raw.tmp" || true

{
    echo "Источник | Точка монтирования | Тип ФС | Опции"

    while read -r device target fstype options; do

        [[ -n "$device" ]] || continue

        printf '%b | %b | %s | %s\n' \
            "$device" "$target" "$fstype" "${options:-—}"

    done < "$tmp/mounts_raw.tmp"

    echo
    echo "Сверка с /etc/fstab:"
    echo "Источник | Точка монтирования | Тип ФС | Состояние"

    while read -r device target fstype; do

        [[ -n "$device" ]] || continue

        # Swap не является обычной точкой монтирования.
        [[ "$fstype" != "swap" ]] || continue

        printf -v device '%b' "$device"
        printf -v target '%b' "$target"

        if LC_ALL=C findmnt -rn \
            --mountpoint "$target" \
            --source "$device" >/dev/null 2>&1; then

            status="Смонтировано"

        elif LC_ALL=C findmnt -rn \
            --mountpoint "$target" >/dev/null 2>&1; then

            status="Смонтирован другой источник"

        else

            status="НЕ СМОНТИРОВАНО"

        fi

        printf '%s | %s | %s | %s\n' \
            "$device" "$target" "$fstype" "$status"

    done < "$tmp/fstab_raw.tmp"

} > "$tmp/mounts.tmp"

# 5. LVM

if check_tool pvs lvm2 2>/dev/null &&
   check_tool vgs lvm2 2>/dev/null &&
   check_tool lvs lvm2 2>/dev/null &&

   "${root_command[@]}" env LC_ALL=C pvs \
       --noheadings --separator ' | ' \
       -o pv_name,vg_name,pv_size,pv_free \
       > "$tmp/pvs.tmp" 2>/dev/null &&

   [[ -s "$tmp/pvs.tmp" ]] &&

   "${root_command[@]}" env LC_ALL=C vgs \
       --noheadings --separator ' | ' \
       -o vg_name,pv_count,lv_count,vg_size,vg_free \
       > "$tmp/vgs.tmp" 2>/dev/null &&

   "${root_command[@]}" env LC_ALL=C lvs \
       --noheadings --separator ' | ' \
       -o lv_name,vg_name,lv_size,lv_attr \
       > "$tmp/lvs.tmp" 2>/dev/null &&

   "${root_command[@]}" env LC_ALL=C lvs \
       -a --noheadings --separator ' | ' \
       -o lv_name,vg_name,segtype,devices \
       > "$tmp/lvm_devices.tmp" 2>/dev/null; then

    {
        echo "Физические тома (PV)"
        echo "PV | VG | Размер | Свободно"
        cat "$tmp/pvs.tmp"

        echo
        echo "Группы томов (VG)"
        echo "VG | Количество PV | Количество LV | Размер | Свободно"

        if [[ -s "$tmp/vgs.tmp" ]]; then
            cat "$tmp/vgs.tmp"
        else
            echo "Группы томов отсутствуют"
        fi

        echo
        echo "Логические тома (LV)"
        echo "LV | VG | Размер | Атрибуты"

        if [[ -s "$tmp/lvs.tmp" ]]; then
            cat "$tmp/lvs.tmp"
        else
            echo "Логические тома отсутствуют"
        fi

        echo
        echo "Типы отображения и используемые устройства"
        echo "LV | VG | Тип отображения | Устройства"

        if [[ -s "$tmp/lvm_devices.tmp" ]]; then
            cat "$tmp/lvm_devices.tmp"
        else
            echo "Логические тома отсутствуют"
        fi

    } > "$tmp/lvm.tmp"

else

    echo "LVM не используется" > "$tmp/lvm.tmp"

fi



# Docker

if ! command -v docker >/dev/null 2>&1; then

    echo "Docker не установлен" > "$tmp/docker.tmp"

elif ! systemctl is-active --quiet docker; then

    echo "Docker установлен, служба не запущена" > "$tmp/docker.tmp"

else

    "${root_command[@]}" docker version \
        --format '{{.Client.Version}}' > "$tmp/docker_client.tmp"

    "${root_command[@]}" docker version \
        --format '{{.Server.Version}}' > "$tmp/docker_server.tmp"

    "${root_command[@]}" docker images \
        --format '{{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}' \
        > "$tmp/docker_images.tmp"

    "${root_command[@]}" docker ps \
        --format '{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' \
        > "$tmp/docker_containers.tmp"

    {
        echo "Служба Docker запущена"

        echo
        echo "Версия клиента: $(cat "$tmp/docker_client.tmp")"
        echo "Версия сервера: $(cat "$tmp/docker_server.tmp")"

        echo
        echo "Образы Docker"
        printf 'REPOSITORY\tTAG\tIMAGE ID\tSIZE\n'
        cat "$tmp/docker_images.tmp"

        echo
        echo "Запущенные контейнеры"

        if [[ -s "$tmp/docker_containers.tmp" ]]; then
            printf 'CONTAINER ID\tNAME\tIMAGE\tSTATUS\tPORTS\n'
            cat "$tmp/docker_containers.tmp"
        else
            echo "Запущенных контейнеров нет"
        fi

    } > "$tmp/docker.tmp"

fi
# ЭТАП 2. ФОРМИРОВАНИЕ ОТЧЁТА

report_dir=$(dirname -- "$report")

mkdir -p -- "$report_dir"

output=$(mktemp -- "$report_dir/.passport.XXXXXX")

sections=(
    'rights|Права запуска'
    'hostname|Информация о хосте'
    'date|Дата формирования'
    'whoami|Пользователь'
    'who|Кто в системе'
    'pwd|Текущий каталог'
    'ls|Список файлов'
    'kernel|Linux Kernel'
    'bits|System Bits'
    'os|OS Version'
    'cpu|CPU Model'
    'freq|CPU Frequency'
    'cores|Logical Cores'
    'cache|CPU Cache'
    'ram|RAM'
    'board|Motherboard'
    'bios|BIOS'
    'pci|PCI Devices'
    'users|Пользователи'
    'ssh|Параметры sshd'
    'top|Топ-5 процессов'
    'suspicious|Подозрительные учётные записи'
    'suid|Файлы с suid'
    'disks|Диски'
    'partitions|Разделы'
    'filesystems|Файловые системы'
    'mounts|Точки монтирования'
    'lvm|LVM'
    'docker|Docker'
)

for section in "${sections[@]}"; do

    IFS='|' read -r file title <<< "$section"

    write_section "$title" "$file"

done > "$output"

cp -- "$output" "$tmp/passport.tmp"

mv -fT -- "$tmp/passport.tmp" PASSPORT/passport.txt

mv -fT -- "$output" "$report"

output=

# ЭТАП 3. ЛОГИРОВАНИЕ

log_run

echo "Отчёт готов: $report"
echo "Лог: $log"