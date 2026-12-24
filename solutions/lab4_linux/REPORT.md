# ПРАКТИЧЕСКАЯ РАБОТА №4

## Подсистема хранения Linux: диски, файловые системы, LVM

**Выполнил Свистунов.А.Ю**

## Цель работы

Освоить подсистему хранения Linux: блочные устройства, разделы, файловые системы, монтирование и автомонтирование, логические тома LVM (линейные, чередующиеся, зеркальные), снапшоты и восстановление после отказа диска. Развить навыки bash, доработав скрипт инвентаризации так, чтобы он описывал дисковую подсистему системы.

<div style="break-after: page"></div>

---

## Часть 1. Подключение диска и монтирование файловой системы

### До подключения диска

```bash
lsblk -o NAME,PATH,SIZE,TYPE,MOUNTPOINT
```

```console
NAME   PATH       SIZE TYPE MOUNTPOINT
sda    /dev/sda    20G disk
├─sda1 /dev/sda1   16M part
├─sda2 /dev/sda2  967M part /boot/efi
├─sda3 /dev/sda3   18G part /
└─sda4 /dev/sda4    1G part [SWAP]
sr0    /dev/sr0  1024M rom
```

### После подключения диска

```bash
lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MOUNTPOINT
```

```console
NAME   PATH       SIZE TYPE FSTYPE MOUNTPOINT
sda    /dev/sda    20G disk
├─sda1 /dev/sda1   16M part
├─sda2 /dev/sda2  967M part vfat   /boot/efi
├─sda3 /dev/sda3   18G part ext4   /
└─sda4 /dev/sda4    1G part swap   [SWAP]
sdb    /dev/sdb     2G disk
sr0    /dev/sr0  1024M rom
```

```bash
lsblk -bd -o PATH,SIZE /dev/sdb
```

```console
PATH           SIZE
/dev/sdb 2147483648
```

```bash
sudo blockdev --getss /dev/sdb
```

```console
512
```

```bash
sudo blockdev --getsz /dev/sdb
```

```console
4194304
```

### После разметки и монтирования

```bash
lsblk -o NAME,PATH,SIZE,TYPE,PTTYPE /dev/sdb
```

```console
NAME   PATH      SIZE TYPE PTTYPE
sdb    /dev/sdb    2G disk gpt
└─sdb1 /dev/sdb1   1G part gpt
```

```bash
df -h
```

```console
Файловая система Размер Использовано  Дост Использовано% Cмонтировано в
udev               932M            0  932M            0% /dev
tmpfs              197M         524K  197M            1% /run
/dev/sda3           18G         3,8G   13G           23% /
tmpfs              983M            0  983M            0% /dev/shm
efivarfs           256K          36K  221K           14% /sys/firmware/efi/efivars
tmpfs              5,0M            0  5,0M            0% /run/lock
tmpfs              1,0M            0  1,0M            0% /run/credentials/systemd-journald.service
tmpfs              983M            0  983M            0% /tmp
/dev/sda2          967M         9,6M  958M            1% /boot/efi
tmpfs              1,0M            0  1,0M            0% /run/credentials/getty@tty1.service
tmpfs              197M         8,0K  197M            1% /run/user/1000
/dev/sdb1          974M         284K  906M            1% /mnt/disk1
```

## Часть 2. Параметры файловых систем ext4

### Корневая файловая система

```bash
sudo env LC_ALL=C tune2fs -l /dev/sda3
```

```console
tune2fs 1.47.2 (1-Jan-2025)
Filesystem volume name:   <none>
Last mounted on:          /
Filesystem UUID:          090ca9da-ad60-40cf-b587-a4cf02e11147
Filesystem magic number:  0xEF53
Filesystem revision #:    1 (dynamic)
Filesystem features:      has_journal ext_attr resize_inode dir_index orphan_file filetype needs_recovery extent 64bit flex_bg metadata_csum_seed sparse_super large_file huge_file dir_nlink extra_isize metadata_csum orphan_present
Filesystem flags:         unsigned_directory_hash
Default mount options:    user_xattr acl
Filesystem state:         clean
Errors behavior:          Continue
Filesystem OS type:       Linux
Inode count:              1179648
Block count:              4718336
Reserved block count:     235916
Overhead clusters:        118092
Free blocks:              3623596
Free inodes:              1124997
First block:              0
Block size:               4096
Fragment size:            4096
Group descriptor size:    64
Reserved GDT blocks:      1024
Blocks per group:         32768
Fragments per group:      32768
Inodes per group:         8192
Inode blocks per group:   512
Flex block group size:    16
Filesystem created:       Wed Sep 16 00:26:02 2026
Last mount time:          Wed Dec  9 10:39:20 2026
Last write time:          Wed Dec  9 10:39:19 2026
Mount count:              25
Maximum mount count:      -1
Last checked:             Wed Sep 16 00:26:02 2026
Check interval:           0 (<none>)
Lifetime writes:          6764 MB
Reserved blocks uid:      0 (user root)
Reserved blocks gid:      0 (group root)
First inode:              11
Inode size:               256
Required extra isize:     32
Desired extra isize:      32
Journal inode:            8
Default directory hash:   half_md4
Directory Hash Seed:      3518559d-1a9c-451f-bed9-239598f9b923
Journal backup:           inode blocks
Checksum type:            crc32c
Checksum:                 0xc99e2902
Checksum seed:            0x0bc36376
Orphan file inode:        12
```

```bash
LC_ALL=C df -i /
```

```console
Filesystem      Inodes IUsed   IFree IUse% Mounted on
/dev/sda3      1179648 54672 1124976    5% /
```

### Резерв блоков до изменения

```bash
sudo env LC_ALL=C tune2fs -l /dev/sdb1 | grep -E '^(Block count|Reserved block count):'
```

```console
Block count:              262144
Reserved block count:     13107
```

### Резерв блоков после изменения до 1 %

```bash
sudo env LC_ALL=C tune2fs -l /dev/sdb1 | grep -E '^(Block count|Reserved block count):'
```

```console
Block count:              262144
Reserved block count:     2621
```

## Часть 3. Изменение размера раздела и файловой системы

### До расширения

```bash
sudo fdisk -l /dev/sdb
```

```console
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: HARDDISK
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: AF6B1D42-255C-4B9D-9A17-751D267DBC89

Device     Start     End Sectors Size Type
/dev/sdb1   2048 2099199 2097152   1G Linux filesystem
```

### После расширения

```bash
sudo fdisk -l /dev/sdb
```

```console
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: HARDDISK
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
Disklabel type: gpt
Disk identifier: AF6B1D42-255C-4B9D-9A17-751D267DBC89

Device     Start     End Sectors Size Type
/dev/sdb1   2048 4194270 4192223   2G Linux filesystem
```

### Расширение ext4

```bash
sudo resize2fs /dev/sdb1
```

```console
resize2fs 1.47.2 (1-Jan-2025)
Resizing the filesystem on /dev/sdb1 to 524027 (4k) blocks.
The filesystem on /dev/sdb1 is now 524027 (4k) blocks long.
```

## Часть 4. Логические тома LVM

### Линейный, чередующийся и зеркальный тома

```bash
lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MOUNTPOINT
```

```console
NAME                        PATH                                 SIZE TYPE FSTYPE      MOUNTPOINT
sda                         /dev/sda                              20G disk
├─sda1                      /dev/sda1                             16M part
├─sda2                      /dev/sda2                            967M part vfat        /boot/efi
├─sda3                      /dev/sda3                             18G part ext4        /
└─sda4                      /dev/sda4                              1G part swap        [SWAP]
sdb                         /dev/sdb                               2G disk
└─sdb1                      /dev/sdb1                              2G part ext4
sdc                         /dev/sdc                               2G disk
└─sdc1                      /dev/sdc1                              2G part LVM2_member
  └─gr01-lv_linear          /dev/mapper/gr01-lv_linear             3G lvm  ext4        /mnt/vol1
sdd                         /dev/sdd                               2G disk
└─sdd1                      /dev/sdd1                              2G part LVM2_member
  └─gr01-lv_linear          /dev/mapper/gr01-lv_linear             3G lvm  ext4        /mnt/vol1
sde                         /dev/sde                               2G disk
└─sde1                      /dev/sde1                              2G part LVM2_member
  └─gr02-lv_stripe          /dev/mapper/gr02-lv_stripe             4G lvm  ext4        /mnt/vol2
sdf                         /dev/sdf                               2G disk
└─sdf1                      /dev/sdf1                              2G part LVM2_member
  └─gr02-lv_stripe          /dev/mapper/gr02-lv_stripe             4G lvm  ext4        /mnt/vol2
sdg                         /dev/sdg                               2G disk
└─sdg1                      /dev/sdg1                              2G part LVM2_member
  ├─gr03-lv_mirror_rmeta_0  /dev/mapper/gr03-lv_mirror_rmeta_0     4M lvm
  │ └─gr03-lv_mirror        /dev/mapper/gr03-lv_mirror             1G lvm  ext4        /mnt/vol3
  └─gr03-lv_mirror_rimage_0 /dev/mapper/gr03-lv_mirror_rimage_0    1G lvm
    └─gr03-lv_mirror        /dev/mapper/gr03-lv_mirror             1G lvm  ext4        /mnt/vol3
sdh                         /dev/sdh                               2G disk
└─sdh1                      /dev/sdh1                              2G part LVM2_member
  ├─gr03-lv_mirror_rmeta_1  /dev/mapper/gr03-lv_mirror_rmeta_1     4M lvm
  │ └─gr03-lv_mirror        /dev/mapper/gr03-lv_mirror             1G lvm  ext4        /mnt/vol3
  └─gr03-lv_mirror_rimage_1 /dev/mapper/gr03-lv_mirror_rimage_1    1G lvm
    └─gr03-lv_mirror        /dev/mapper/gr03-lv_mirror             1G lvm  ext4        /mnt/vol3
sdi                         /dev/sdi                               2G disk
└─sdi1                      /dev/sdi1                              2G part LVM2_member
sr0                         /dev/sr0                            1024M rom
```

```bash
sudo vgs -o vg_name,pv_count,lv_count,vg_size,vg_free,vg_extent_size
```

```console
  VG   #PV #LV VSize VFree    Ext
  gr01   2   1 3,99g 1016,00m 4,00m
  gr02   2   1 3,99g       0  4,00m
  gr03   2   1 3,99g    1,98g 4,00m
```

```bash
sudo lvs -a -o vg_name,lv_name,lv_size,segtype,copy_percent,devices
```

```console
  VG   LV                   LSize Type    Cpy%Sync Devices
  gr01 lv_linear            3,00g linear           /dev/sdc1(0)
  gr01 lv_linear            3,00g linear           /dev/sdd1(0)
  gr02 lv_stripe            3,99g striped          /dev/sde1(0),/dev/sdf1(0)
  gr03 lv_mirror            1,00g raid1   100,00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  gr03 [lv_mirror_rimage_0] 1,00g linear           /dev/sdg1(1)
  gr03 [lv_mirror_rimage_1] 1,00g linear           /dev/sdh1(1)
  gr03 [lv_mirror_rmeta_0]  4,00m linear           /dev/sdg1(0)
  gr03 [lv_mirror_rmeta_1]  4,00m linear           /dev/sdh1(0)
```

```bash
df -hT /mnt/vol1 /mnt/vol2 /mnt/vol3
```

```console
Файловая система           Тип  Размер Использовано  Дост Использовано% Cмонтировано в
/dev/mapper/gr01-lv_linear ext4   2,9G         792K  2,8G            1% /mnt/vol1
/dev/mapper/gr02-lv_stripe ext4   3,9G         1,1M  3,7G            1% /mnt/vol2
/dev/mapper/gr03-lv_mirror ext4   974M         280K  906M            1% /mnt/vol3
```

### До расширения `lv_linear`

```bash
lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MOUNTPOINT /dev/sdc /dev/sdd /dev/sdi
```

```console
NAME               PATH                       SIZE TYPE FSTYPE      MOUNTPOINT
sdc                /dev/sdc                     2G disk
└─sdc1             /dev/sdc1                    2G part LVM2_member
  └─gr01-lv_linear /dev/mapper/gr01-lv_linear   3G lvm  ext4        /mnt/vol1
sdd                /dev/sdd                     2G disk
└─sdd1             /dev/sdd1                    2G part LVM2_member
  └─gr01-lv_linear /dev/mapper/gr01-lv_linear   3G lvm  ext4        /mnt/vol1
sdi                /dev/sdi                     2G disk
└─sdi1             /dev/sdi1                    2G part LVM2_member
```

```bash
sudo lvs -o vg_name,lv_name,lv_size,segtype,devices gr01/lv_linear
```

```console
  VG   LV        LSize Type   Devices
  gr01 lv_linear 3,00g linear /dev/sdc1(0)
  gr01 lv_linear 3,00g linear /dev/sdd1(0)
```

```bash
df -h /mnt/vol1
```

```console
Файловая система           Размер Использовано  Дост Использовано% Cмонтировано в
/dev/mapper/gr01-lv_linear   2,9G         792K  2,8G            1% /mnt/vol1
```

### После расширения `lv_linear`

```bash
lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MOUNTPOINT /dev/sdc /dev/sdd /dev/sdi
```

```console
NAME               PATH                       SIZE TYPE FSTYPE      MOUNTPOINT
sdc                /dev/sdc                     2G disk
└─sdc1             /dev/sdc1                    2G part LVM2_member
  └─gr01-lv_linear /dev/mapper/gr01-lv_linear   4G lvm  ext4        /mnt/vol1
sdd                /dev/sdd                     2G disk
└─sdd1             /dev/sdd1                    2G part LVM2_member
  └─gr01-lv_linear /dev/mapper/gr01-lv_linear   4G lvm  ext4        /mnt/vol1
sdi                /dev/sdi                     2G disk
└─sdi1             /dev/sdi1                    2G part LVM2_member
  └─gr01-lv_linear /dev/mapper/gr01-lv_linear   4G lvm  ext4        /mnt/vol1
```

```bash
sudo lvs -o vg_name,lv_name,lv_size,segtype,devices gr01/lv_linear
```

```console
  VG   LV        LSize Type   Devices
  gr01 lv_linear 4,00g linear /dev/sdc1(0)
  gr01 lv_linear 4,00g linear /dev/sdd1(0)
  gr01 lv_linear 4,00g linear /dev/sdi1(0)
```

```bash
df -h /mnt/vol1
```

```console
Файловая система           Размер Использовано  Дост Использовано% Cмонтировано в
/dev/mapper/gr01-lv_linear   3,9G         792K  3,7G            1% /mnt/vol1
```

```bash
sudo vgs -o vg_name,pv_count,vg_size,vg_free gr01
```

```console
  VG   #PV VSize  VFree
  gr01   3 <5,99g <1,99g
```

## Часть 5. Автоматическое монтирование

```bash
cat /etc/fstab
```

```console
# /etc/fstab: static file system information.
#
# Use 'blkid' to print the universally unique identifier for a
# device; this may be used with UUID= as a more robust way to name devices
# that works even if disks are added and removed. See fstab(5).
#
# systemd generates mount units based on this file, see systemd.mount(5).
# Please run 'systemctl daemon-reload' after making changes here.
#
# <file system> <mount point>   <type>  <options>       <dump>  <pass>
# / was on /dev/sda3 during installation
UUID=090ca9da-ad60-40cf-b587-a4cf02e11147 /               ext4    errors=remount-ro 0       1
# /boot/efi was on /dev/sda2 during installation
UUID=7E9D-FE2D  /boot/efi       vfat    umask=0077      0       1
# swap was on /dev/sda4 during installation
UUID=4d2fa4df-35d5-4f1e-a956-029acaa762d9 none            swap    sw              0       0
/dev/sr0        /media/cdrom0   udf,iso9660 user,noauto     0       0
/dev/mapper/gr01-lv_linear  /mnt/vol1  ext4  defaults,nofail  0  2
/dev/mapper/gr02-lv_stripe  /mnt/vol2  ext4  defaults,nofail  0  2
/dev/mapper/gr03-lv_mirror  /mnt/vol3  ext4  defaults,nofail  0  2
```

### После перезагрузки

```bash
findmnt -rn -o TARGET,SOURCE,FSTYPE | grep -E '^/mnt/vol[123] '
```

```console
/mnt/vol3 /dev/mapper/gr03-lv_mirror ext4
/mnt/vol1 /dev/mapper/gr01-lv_linear ext4
/mnt/vol2 /dev/mapper/gr02-lv_stripe ext4
```

## Часть 6. Отказоустойчивость и снапшоты

### Сценарий А. Восстановление зеркала

```bash
sudo vgchange -ay --activationmode degraded gr03 && sudo mount /dev/gr03/lv_mirror /mnt/vol3 && cat /mnt/vol3/raid-check.txt
```

```console
Данные зеркала до отключения d6.
```

```bash
sudo pvcreate /dev/sdh1
```

```bash
sudo vgextend gr03 /dev/sdh1
```

```bash
sudo lvconvert --repair gr03/lv_mirror /dev/sdh1
```

```bash
sudo vgreduce --removemissing gr03
```

```bash
sudo pvs
```

```console
  PV         VG   Fmt  Attr PSize  PFree
  /dev/sdc1  gr01 lvm2 a--  <2,00g       0
  /dev/sdd1  gr02 lvm2 a--  <2,00g       0
  /dev/sde1  gr01 lvm2 a--  <2,00g       0
  /dev/sdf1  gr02 lvm2 a--  <2,00g       0
  /dev/sdg1  gr01 lvm2 a--  <2,00g   <1,99g
  /dev/sdh1  gr03 lvm2 a--  <2,00g 1016,00m
  /dev/sdi1  gr03 lvm2 a--  <2,00g 1016,00m
```

```bash
sudo lvs -a -o name,copy_percent,devices gr03
```

```console
  LV                   Cpy%Sync Devices
  lv_mirror            100,00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]          /dev/sdh1(1)
  [lv_mirror_rimage_1]          /dev/sdi1(1)
  [lv_mirror_rmeta_0]           /dev/sdh1(0)
  [lv_mirror_rmeta_1]           /dev/sdi1(0)
```

```bash
cat /mnt/vol3/raid-check.txt
```

```console
Данные зеркала до отключения d6.
```

### Сценарий Б. Снапшот логического тома

```bash
sudo bash -c 'while true; do date >> /mnt/vol1/live.txt; sleep 3; done'
```

```bash
tail -f /mnt/vol1/live.txt
```

```bash
sudo vgs gr01
```

```bash
sudo lvcreate -s -L 1G -n snap1 /dev/gr01/lv_linear
```

```bash
sudo lvs -o lv_name,vg_name,lv_size,origin,data_percent gr01
```

```bash
sudo mkdir -p /mnt/snap
```

```bash
sudo mount -o ro /dev/gr01/snap1 /mnt/snap
```

```bash
findmnt --mountpoint /mnt/snap
```

```bash
wc -l /mnt/vol1/live.txt /mnt/snap/live.txt
```

```console
 169 /mnt/vol1/live.txt
 103 /mnt/snap/live.txt
 272 итого
```

```bash
diff /mnt/snap/live.txt /mnt/vol1/live.txt
```

```console
103a104,169
> Вт 22 дек 2026 23:28:13 MSK
> Вт 22 дек 2026 23:28:16 MSK
> Вт 22 дек 2026 23:28:19 MSK
> Вт 22 дек 2026 23:28:22 MSK
> Вт 22 дек 2026 23:28:25 MSK
> Вт 22 дек 2026 23:28:28 MSK
> Вт 22 дек 2026 23:28:31 MSK
> Вт 22 дек 2026 23:28:34 MSK
> Вт 22 дек 2026 23:28:37 MSK
> Вт 22 дек 2026 23:28:40 MSK
> Вт 22 дек 2026 23:28:43 MSK
> Вт 22 дек 2026 23:28:46 MSK
> Вт 22 дек 2026 23:28:49 MSK
> Вт 22 дек 2026 23:28:52 MSK
> Вт 22 дек 2026 23:28:55 MSK
> Вт 22 дек 2026 23:28:58 MSK
> Вт 22 дек 2026 23:29:01 MSK
> Вт 22 дек 2026 23:29:04 MSK
> Вт 22 дек 2026 23:29:07 MSK
> Вт 22 дек 2026 23:29:10 MSK
> Вт 22 дек 2026 23:29:13 MSK
> Вт 22 дек 2026 23:29:16 MSK
> Вт 22 дек 2026 23:29:19 MSK
> Вт 22 дек 2026 23:29:22 MSK
> Вт 22 дек 2026 23:29:25 MSK
> Вт 22 дек 2026 23:29:28 MSK
> Вт 22 дек 2026 23:29:31 MSK
> Вт 22 дек 2026 23:29:34 MSK
> Вт 22 дек 2026 23:29:37 MSK
> Вт 22 дек 2026 23:29:40 MSK
> Вт 22 дек 2026 23:29:43 MSK
> Вт 22 дек 2026 23:29:46 MSK
> Вт 22 дек 2026 23:29:49 MSK
> Вт 22 дек 2026 23:29:52 MSK
> Вт 22 дек 2026 23:29:55 MSK
> Вт 22 дек 2026 23:29:58 MSK
> Вт 22 дек 2026 23:30:01 MSK
> Вт 22 дек 2026 23:30:04 MSK
> Вт 22 дек 2026 23:30:07 MSK
> Вт 22 дек 2026 23:30:10 MSK
> Вт 22 дек 2026 23:30:13 MSK
> Вт 22 дек 2026 23:30:16 MSK
> Вт 22 дек 2026 23:30:19 MSK
> Вт 22 дек 2026 23:30:22 MSK
> Вт 22 дек 2026 23:30:25 MSK
> Вт 22 дек 2026 23:30:28 MSK
> Вт 22 дек 2026 23:30:31 MSK
> Вт 22 дек 2026 23:30:34 MSK
> Вт 22 дек 2026 23:30:37 MSK
> Вт 22 дек 2026 23:30:40 MSK
> Вт 22 дек 2026 23:30:43 MSK
> Вт 22 дек 2026 23:30:46 MSK
> Вт 22 дек 2026 23:30:49 MSK
> Вт 22 дек 2026 23:30:52 MSK
> Вт 22 дек 2026 23:30:55 MSK
> Вт 22 дек 2026 23:30:58 MSK
> Вт 22 дек 2026 23:31:01 MSK
> Вт 22 дек 2026 23:31:04 MSK
> Вт 22 дек 2026 23:31:07 MSK
> Вт 22 дек 2026 23:31:10 MSK
> Вт 22 дек 2026 23:31:13 MSK
> Вт 22 дек 2026 23:31:16 MSK
> Вт 22 дек 2026 23:31:19 MSK
> Вт 22 дек 2026 23:31:22 MSK
> Вт 22 дек 2026 23:31:25 MSK
> Вт 22 дек 2026 23:31:28 MSK
```

```bash
sudo umount /mnt/snap
```

```bash
sudo lvremove /dev/gr01/snap1
```

```bash
sudo lvs gr01
```

```console
  LV        VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 -wi-ao---- 4,00g
```

```bash
sudo vgs gr01
```

```console
  VG   #PV #LV #SN Attr   VSize  VFree
  gr01   3   1   0 wz--n- <5,99g <1,99g
```

## Часть 7. Описание дисковой подсистемы в скрипте инвентаризации


- [Исходный код script_passport_v4.sh](script_passport_v4.sh)
- [Отчёт инвентаризации с LVM](inventory.txt)
- [Отчёт инвентаризации без LVM](inventory_no_lvm.txt)
- [Журнал запусков скрипта](report.log)


## Вопросы и задания

1. Что такое inode? Какие поля он содержит в ext4?
Inode — структура данных, содержащая метаданные файла. Включает тип файла, права доступа, UID, GID, размер, временные метки, количество жёстких ссылок и информацию о расположении данных на диске. Имя файла хранится в каталоге.

2. Чем блок отличается от сектора диска?
Сектор — единица адресации диска. Блок — единица выделения пространства файловой системой. В нашей работе размер сектора составляет 512 байт, блока — 4096 байт. Один блок занимает 8 секторов.

3. Как вы увеличили раздел в Части 3?
Использовались команды umount, fdisk, e2fsck -f, resize2fs, mount. Раздел был удалён и создан заново с тем же начальным сектором, но увеличенным конечным. Затем файловая система была проверена и расширена. Сохранение начального сектора необходимо для сохранения данных.

4. Почему лучше использовать UUID или имя LVM-тома? Для чего нужен nofail?
Имена /dev/sdX могут изменяться после перезагрузки или подключения дисков. UUID и имена LVM-томов обеспечивают стабильную идентификацию. Опция nofail позволяет системе продолжить загрузку при невозможности смонтировать файловую систему.

5. Чем различаются типы логических томов?
Тип	Принцип работы	При отказе одного диска
Линейный	Последовательное размещение данных	Часть данных теряется, ФС может стать недоступной
Чередующийся	Распределение данных между дисками поочерёдно	Нарушается целостность всего тома
Зеркальный	Дублирование данных на дисках	Данные остаются доступными благодаря второй копии

6. Можно ли расширить lv_stripe одним диском?
С сохранением двухполосного чередования — нет. Для расширения необходимо свободное место на двух физических томах. Поскольку существующие диски заполнены, потребуется добавить ещё два диска. Red Hat Documentation
7. Почему в Части 4 не потребовалось размонтирование?
LVM и ext4 поддерживают увеличение размера во время работы. Команда lvextend -r расширяет логический том вместе с файловой системой. В Части 3 потребовалось изменение таблицы разделов и выполнение e2fsck, поэтому файловую систему предварительно размонтировали.

8. Почему хватило снапшота размером 1 ГБ?
Благодаря механизму Copy-on-Write снапшот хранит исходные версии изменяемых блоков. Объём изменений оказался меньше 1 ГБ. При заполнении обычный LVM-снапшот становится недействительным, а исходный том продолжает работать. 

9. Отличались ли файлы в снапшоте и оригинале?
Да. В оригинале было 169 строк, в снапшоте — 103. После создания снапшота запись времени в исходный файл продолжалась, а снапшот сохранил состояние файла на момент создания.

10. Почему RAID 1 не заменяет резервное копирование?
RAID 1 защищает от физического отказа диска. При случайном удалении, повреждении или шифровании файлов изменения распространяются на обе копии. Резервная копия позволяет восстановить предыдущее состояние данных.

11. Как скрипт определяет отсутствие LVM? Как он работает без прав root?
Скрипт проверяет наличие pvs, vgs, lvs, успешность их выполнения и наличие физических томов. При отсутствии LVM выводится «LVM не используется». Пользователь с правами sudo может запустить скрипт, а пользователь без административных прав получит отказ.

12. Чем LVM отличается от программного RAID mdadm?
LVM предназначен для гибкого управления дисковым пространством, изменения размеров томов и создания снапшотов. mdadm предназначен для создания и управления программными RAID-массивами.
- LVM выбирают для гибкого управления хранилищем.
- mdadm — для организации RAID и обеспечения отказоустойчивости.
- Обе технологии можно использовать совместно.