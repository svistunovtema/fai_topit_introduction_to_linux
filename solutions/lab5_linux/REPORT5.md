# ПРАКТИЧЕСКАЯ РАБОТА №5

## Docker в Linux: контейнеры, образы, хранение данных и сети

**Выполнил Свистунов.А.Ю**

## Цель работы

Установить Docker Engine, освоить управление контейнерами и сборку образов, настроить хранение данных и сетевое взаимодействие. Развернуть WordPress и MySQL, проверить сохранность данных при пересоздании контейнеров и добавить сведения о Docker в скрипт инвентаризации.

<div style="break-after: page"></div>

---

## Часть 1. Установка и проверка Docker

### Тестовый контейнер hello-world

```bash
sudo docker run hello-world
```

```console
Hello from Docker!
This message shows that your installation appears to be working correctly.

To generate this message, Docker took the following steps:
 1. The Docker client contacted the Docker daemon.
 2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
    (arm64v8)
 3. The Docker daemon created a new container from that image which runs the
    executable that produces the output you are currently reading.
 4. The Docker daemon streamed that output to the Docker client, which sent it
    to your terminal.

To try something more ambitious, you can run an Ubuntu container with:
 $ docker run -it ubuntu bash

Share images, automate workflows, and more with a free Docker ID:
 https://hub.docker.com/

For more examples and ideas, visit:
 https://docs.docker.com/get-started/
```

### Версии клиента и сервера

```bash
sudo docker version
```

```console
Client: Docker Engine - Community
 Version:           29.10.2
 API version:       1.57
 Go version:        go1.27.5
 Git commit:        57d3ebd
 Built:             Thu Dec 10 20:25:47 2026
 OS/Arch:           linux/arm64
 Context:           default

Server: Docker Engine - Community
 Engine:
  Version:          29.10.2
  API version:      1.57 (minimum version 1.40)
  Go version:       go1.27.5
  Git commit:       d47b472
  Built:            Thu Dec 10 20:26:05 2026
  OS/Arch:          linux/arm64
  Experimental:     false
 containerd:
  Version:          v2.4.3
  GitCommit:        4c315d1b6e22360ebab31214e9e4302f503988df
 runc:
  Version:          1.5.3
  GitCommit:        v1.5.3-0-g46365c62
 docker-init:
  Version:          0.19.0
  GitCommit:        de40ad0
```

### Контейнеры, образы и драйвер хранения

```bash
sudo docker system info | grep -E 'Server Version:|Storage Driver:|Containers:|Running:|Paused:|Stopped:|Images:'
```

```console
 Containers: 1
  Running: 0
  Paused: 0
  Stopped: 1
 Images: 1
 Server Version: 29.10.2
 Storage Driver: overlayfs
```

## Часть 2. Первые контейнеры

### Контейнер `web1` в состоянии `Created`

```bash
sudo docker ps
```

```console
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE         COMMAND                  CREATED              STATUS                      PORTS     NAMES
8486381e4122   nginx         "/docker-entrypoint.…"   About a minute ago   Created                               web1
1828a134ca4a   hello-world   "/hello"                 15 minutes ago       Exited (0) 15 minutes ago             clever_golick
```

### Контейнер `web1` в состоянии `Running`

```bash
sudo docker ps
```

```console
CONTAINER ID   IMAGE     COMMAND                  CREATED              STATUS          PORTS     NAMES
8486381e4122   nginx     "/docker-entrypoint.…"   About a minute ago   Up 18 seconds   80/tcp    web1
```

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE         COMMAND                  CREATED              STATUS                      PORTS     NAMES
8486381e4122   nginx         "/docker-entrypoint.…"   About a minute ago   Up 23 seconds               80/tcp    web1
1828a134ca4a   hello-world   "/hello"                 15 minutes ago       Exited (0) 15 minutes ago             clever_golick
```

### Контейнер `web1` в состоянии `Exited`

```bash
sudo docker ps
```

```console
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE         COMMAND                  CREATED          STATUS                      PORTS     NAMES
8486381e4122   nginx         "/docker-entrypoint.…"   2 minutes ago    Exited (0) 11 seconds ago             web1
1828a134ca4a   hello-world   "/hello"                 16 minutes ago   Exited (0) 16 minutes ago             clever_golick
```

### Процессы nginx в web2 и на хосте

```bash
sudo docker top web2
```

```console
UID                 PID                 PPID                C                   STIME               TTY                 TIME                CMD
root                17277               17252               0                   01:30               ?                   00:00:00            nginx: master process nginx -g daemon off;
101                 17325               17277               0                   01:30               ?                   00:00:00            nginx: worker process
101                 17326               17277               0                   01:30               ?                   00:00:00            nginx: worker process
```

```bash
ps -ef | grep '[n]ginx'
```

```console
root       17277   17252  0 01:30 ?        00:00:00 nginx: master process nginx -g daemon off;
101        17325   17277  0 01:30 ?        00:00:00 nginx: worker process
101        17326   17277  0 01:30 ?        00:00:00 nginx: worker process
root       17882   17857  0 01:36 ?        00:00:00 nginx: master process nginx -g daemon off;
101        17928   17882  0 01:36 ?        00:00:00 nginx: worker process
101        17929   17882  0 01:36 ?        00:00:00 nginx: worker process
```

### Использование ресурсов и ограничения web3

```bash
sudo docker stats --no-stream
```

```console
CONTAINER ID   NAME      CPU %     MEM USAGE / LIMIT     MEM %     NET I/O         BLOCK I/O         PIDS
3e32664d8a58   web3      0.00%     3.246MiB / 256MiB     1.27%     936B / 126B     156kB / 12.3kB    3
edd563297ddb   web2      0.00%     4.934MiB / 1.919GiB   0.25%     1.52kB / 126B   1.81MB / 16.4kB   3
```

```bash
sudo docker inspect web3 | grep -E '"IPAddress"|"Memory"|"NanoCpus"'
```

```console
            "Memory": 268435456,
            "NanoCpus": 500000000,
                    "IPAddress": "172.17.0.3",
```

### Контейнеры после очистки

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

### Удаление контейнеров с подтверждением

```bash
if IFS= read -rp "Введите I AM SURE: " answer && [ "$answer" = "I AM SURE" ]; then sudo docker ps -aq | xargs -r sudo docker rm -f; else echo "CANCELED"; fi
```

### Неверный ввод `NO`

```console
CANCELED
```

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE     COMMAND                  CREATED         STATUS         PORTS     NAMES
26501c60625d   nginx     "/docker-entrypoint.…"   3 minutes ago   Up 3 minutes   80/tcp    test3
25f7012d8eaf   nginx     "/docker-entrypoint.…"   3 minutes ago   Up 3 minutes   80/tcp    test2
131b864fcb96   nginx     "/docker-entrypoint.…"   3 minutes ago   Up 3 minutes   80/tcp    test1
```

### Верный ввод `I AM SURE`

```console
26501c60625d
25f7012d8eaf
131b864fcb96
```

```bash
sudo docker ps -a
```

```console
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

### Пустой список контейнеров при вводе `I AM SURE`

```bash
echo "Код завершения: ${PIPESTATUS[0]}"
```

```console
Код завершения: 0
```

## Часть 3. Образ и контейнер: commit и Dockerfile

### Изменения контейнера base

```bash
sudo docker diff base | head -n 20
```

```console
C /root
A /root/.bash_history
C /etc
A /etc/nanorc
C /etc/alternatives
A /etc/alternatives/editor
A /etc/alternatives/pico
C /usr
C /usr/bin
A /usr/bin/pico
A /usr/bin/rnano
A /usr/bin/editor
A /usr/bin/nano
C /usr/share
C /usr/share/doc
A /usr/share/doc/nano
A /usr/share/doc/nano/changelog.Debian.gz
A /usr/share/doc/nano/copyright
A /usr/share/doc/nano/examples
C /usr/share/doc-base
```

### Проверка nano в исходном образе

```bash
sudo docker run --rm ubuntu which nano
echo "Код завершения: $?"
```

```console
Код завершения: 1
```

### Проверка nano в образе после commit

```bash
sudo docker run --rm my_ubuntu_nano which nano | tee -a ~/отчёт5.txt
```

```console
/usr/bin/nano
```

```bash
echo "Код завершения: ${PIPESTATUS[0]}"
```

```console
Код завершения: 0
```

### Dockerfile

```bash
cat Dockerfile
```

```console
FROM ubuntu:24.04

RUN apt-get update && \
    apt-get install -y nano iputils-ping && \
    rm -rf /var/lib/apt/lists/*

CMD ["/bin/bash"]
```

### Размеры образов

```bash
sudo docker images
```

```console
IMAGE                   ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest      8c1bdbe92e92       22.6kB         10.3kB
my-ubuntu:1.0           f179e647ecf3        143MB         29.6MB
my_ubuntu_nano:latest   d89a6c929019        262MB         75.9MB
nginx:latest            d7651a0bea49        262MB         65.2MB
ubuntu:latest           a8417def3fc3        181MB         44.9MB
```

### История слоёв `my_ubuntu_nano`

```bash
sudo docker image history my_ubuntu_nano
```

```console
IMAGE          CREATED          CREATED BY                                      SIZE      COMMENT
d89a6c929019   11 minutes ago   /bin/bash                                       49.8MB
a8417def3fc3   4 weeks ago      umoci raw add-layer --image /home/buildd/roc…   12.3kB    Add rock control metadata
<missing>      4 weeks ago      umoci config --image /home/buildd/rockcraft-…   0B        Set annotations
<missing>      4 weeks ago      umoci config --image /home/buildd/rockcraft-…   0B        Set labels
<missing>      4 weeks ago      umoci config --image /home/buildd/rockcraft-…   0B        Set default PATH for bare-based rock
<missing>      4 weeks ago      umoci config --image /home/buildd/rockcraft-…   0B        Set default commands
<missing>      4 weeks ago      umoci config --image /home/buildd/rockcraft-…   0B        Set entrypoint
<missing>      4 weeks ago      umoci raw add-layer --image /home/buildd/roc…   136MB
```

### История слоёв `my-ubuntu:1.0`

```bash
sudo docker image history my-ubuntu:1.0
```

```console
IMAGE          CREATED         CREATED BY                                      SIZE      COMMENT
f179e647ecf3   3 minutes ago   CMD ["/bin/bash"]                               0B        buildkit.dockerfile.v0
<missing>      3 minutes ago   RUN /bin/sh -c apt-get update &&     apt-get…   2.78MB    buildkit.dockerfile.v0
<missing>      8 days ago      /bin/sh -c #(nop)  CMD ["/bin/bash"]            0B
<missing>      8 days ago      /bin/sh -c #(nop) ADD file:4083c8fc46a7ac99a…   110MB
<missing>      8 days ago      /bin/sh -c #(nop)  LABEL org.opencontainers.…   0B
<missing>      8 days ago      /bin/sh -c #(nop)  ARG LAUNCHPAD_BUILD_ARCH     0B
<missing>      8 days ago      /bin/sh -c #(nop)  ARG RELEASE                  0B
```

## Часть 4. Данные и сеть

### Проверка Bind Mount внутри контейнера

```bash
sudo docker exec d1 ls /app
```

```console
container.txt
host.txt
```

### Чтение файла хоста внутри контейнера

```bash
sudo docker exec d1 cat /app/host.txt
```

```console
Этот файл создан на хосте
```

### Чтение файла контейнера на хосте

```bash
cat /tmp/realdir/container.txt
```

```console
Этот файл создан внутри контейнера
```

### Проверка данных до удаления контейнера

```bash
sudo docker exec d2 cat /data/test.txt
```

```console
Данные сохраняются в томе Docker
```

### Проверка данных после удаления контейнера

```bash
sudo docker exec d3 cat /data/test.txt
```

```console
Данные сохраняются в томе Docker
```

### Список томов Docker

```bash
sudo docker volume ls
```

```console
DRIVER    VOLUME NAME
local     my_data
```

### Информация о томе my_data

```bash
sudo docker volume inspect my_data
```

```console
[
    {
        "CreatedAt": "2026-12-23T02:32:47+03:00",
        "Driver": "local",
        "Labels": null,
        "Mountpoint": "/var/lib/docker/volumes/my_data/_data",
        "Name": "my_data",
        "Options": null,
        "Scope": "local"
    }
]
```

### Проверка доступности nginx

```bash
curl http://localhost:8080
```

```console
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
<style>
html { color-scheme: light dark; }
body { width: 35em; margin: 0 auto;
font-family: Tahoma, Verdana, Arial, sans-serif; }
</style>
</head>
<body>
<h1>Welcome to nginx!</h1>
<p>If you see this page, nginx is successfully installed and working.
Further configuration is required for the web server, reverse proxy,
API gateway, load balancer, content cache, or other features.</p>

<p>For online documentation and support please refer to
<a href="https://nginx.org/">nginx.org</a>.<br/>
To engage with the community please visit
<a href="https://community.nginx.org/">community.nginx.org</a>.<br/>
For enterprise grade support, professional services, additional
security features and capabilities please refer to
<a href="https://f5.com/nginx">f5.com/nginx</a>.</p>

<p><em>Thank you for using nginx.</em></p>
</body>
</html>
```

### Проверка порта 8080

```bash
sudo ss -ltnp | grep 8080
```

```console
LISTEN 0      4096         0.0.0.0:8080       0.0.0.0:*    users:(("docker-proxy",pid=23601,fd=8))
LISTEN 0      4096            [::]:8080          [::]:*    users:(("docker-proxy",pid=23606,fd=8))
```

### Проверка связи между u1 и u2

```bash
sudo docker exec u1 ping -c 2 u2
```

```console
PING u2 (172.18.0.3) 56(84) bytes of data.
64 bytes from u2.my_network (172.18.0.3): icmp_seq=1 ttl=64 time=1.31 ms
64 bytes from u2.my_network (172.18.0.3): icmp_seq=2 ttl=64 time=0.241 ms

--- u2 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1002ms
rtt min/avg/max/mdev = 0.241/0.777/1.314/0.536 ms
```

### Список сетей Docker

```bash
sudo docker network ls
```

```console
NETWORK ID     NAME         DRIVER    SCOPE
7d7d80fb425b   bridge       bridge    local
b2b06b5a7eb7   host         host      local
2c5ec64b0de2   my_network   bridge    local
7365e50a94c1   none         null      local
```

### Информация о сети my_network

```bash
sudo docker network inspect my_network
```

```console
[
    {
        "Name": "my_network",
        "Id": "2c5ec64b0de204af15d057f4eea371c6b4eac09bb874c518f366b1ae7b4f1d20",
        "Created": "2026-12-23T02:41:11.000730971+03:00",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv4": true,
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.18.0.0/16",
                    "Gateway": "172.18.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Options": {},
        "Labels": {},
        "Containers": {
            "0146ff0b91f65e8bbe05a40775b2f9fe3e838e4e3b2e97afd727cafa5e4c0db4": {
                "Name": "u2",
                "EndpointID": "2162d2b5ec7dc15827d773044e8a04723d7f2e5e54084c35216dd79a2a068a60",
                "MacAddress": "f6:56:9e:38:f7:e2",
                "IPv4Address": "172.18.0.3/16",
                "IPv6Address": ""
            },
            "d9080eceda6da4ea24409558b89f3811879825c7f7c0af32e515b38a12e44fab": {
                "Name": "u1",
                "EndpointID": "6c9d560da780fc2999b41b1fcc949c2831bc5871fa038393cd8cbbb29dfa3f91",
                "MacAddress": "d2:00:7f:4d:5b:dc",
                "IPv4Address": "172.18.0.2/16",
                "IPv6Address": ""
            }
        },
        "Status": {
            "IPAM": {
                "Subnets": {
                    "172.18.0.0/16": {
                        "IPsInUse": 5,
                        "DynamicIPsAvailable": 65531
                    }
                }
            }
        }
    }
]
```

### Проверка Bind Mount после удаления контейнера

```bash
cat /tmp/realdir/container.txt
```

```console
Этот файл создан внутри контейнера
```

## Часть 5. Практика: WordPress и MySQL

### Блок А. Запуск с параметрами командной строки

**MySQL**

```bash
sudo docker run \
  -d \
  --name wp_db \
  --network wp_net \
  -v /wp/db_data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=root_pass123 \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wp_user \
  -e MYSQL_PASSWORD=wp_pass123 \
  mysql:8.0
```

**WordPress**

```bash
sudo docker run \
  -d \
  --name wp_web \
  --network wp_net \
  -p 8080:80 \
  -v /wp/wp_data:/var/www/html/wp-content \
  -e WORDPRESS_DB_HOST=wp_db \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wp_user \
  -e WORDPRESS_DB_PASSWORD=wp_pass123 \
  wordpress:6.8-php8.3-apache
```

```bash
sudo docker ps
```

```console
CONTAINER ID   IMAGE                         COMMAND                  CREATED          STATUS          PORTS                                     NAMES
aeb0f66a5577   wordpress:6.8-php8.3-apache   "docker-entrypoint.s…"   52 seconds ago   Up 51 seconds   0.0.0.0:8080->80/tcp, [::]:8080->80/tcp   wp_web
fac50571c70d   mysql:8.0                     "docker-entrypoint.s…"   3 minutes ago    Up 3 minutes    3306/tcp, 33060/tcp                       wp_db
```

```bash
curl -I http://localhost:8080
```

```console
HTTP/1.1 302 Found
Date: Tue, 22 Dec 2026 23:58:37 GMT
Server: Apache/2.4.65 (Debian)
X-Powered-By: PHP/8.3.28
Expires: Wed, 11 Jan 1984 05:00:00 GMT
Cache-Control: no-cache, must-revalidate, max-age=0, no-store, private
X-Redirect-By: WordPress
Location: http://localhost:8080/wp-admin/install.php
Content-Type: text/html; charset=UTF-8
```

### Блок Б. Файлы конфигурации и права доступа

```bash
cat db.env
```

```console
MYSQL_ROOT_PASSWORD=root_pass123
MYSQL_DATABASE=wordpress
MYSQL_USER=wp_user
MYSQL_PASSWORD=wp_pass123
```

```bash
cat wp.env
```

```console
WORDPRESS_DB_HOST=wp_db
WORDPRESS_DB_NAME=wordpress
WORDPRESS_DB_USER=wp_user
WORDPRESS_DB_PASSWORD=wp_pass123
```

```bash
ls -l db.env wp.env
```

```console
-rw------- 1 myuser myuser 103 дек 23 08:25 db.env
-rw------- 1 myuser myuser 111 дек 23 08:25 wp.env
```

### Блок Б. Пересоздание контейнеров с ограничениями

**MySQL**

```bash
sudo docker run \
  -d \
  --name wp_db \
  --network wp_net \
  -v /wp/db_data:/var/lib/mysql \
  --env-file db.env \
  --memory=512m \
  --cpus=0.5 \
  mysql:8.0
```

**WordPress**

```bash
sudo docker run \
  -d \
  --name wp_web \
  --network wp_net \
  -p 8080:80 \
  -v /wp/wp_data:/var/www/html/wp-content \
  --env-file wp.env \
  --memory=512m \
  --cpus=0.5 \
  wordpress:6.8-php8.3-apache
```

```bash
sudo docker ps
```

```console
CONTAINER ID   IMAGE                         COMMAND                  CREATED              STATUS              PORTS                                     NAMES
6e84de23e137   wordpress:6.8-php8.3-apache   "docker-entrypoint.s…"   31 seconds ago       Up 31 seconds       0.0.0.0:8080->80/tcp, [::]:8080->80/tcp   wp_web
0c141519b6f0   mysql:8.0                     "docker-entrypoint.s…"   About a minute ago   Up About a minute   3306/tcp, 33060/tcp                       wp_db
```

```bash
curl -I http://localhost:8080
```

```console
HTTP/1.1 200 OK
Date: Wed, 23 Dec 2026 05:29:15 GMT
Server: Apache/2.4.65 (Debian)
X-Powered-By: PHP/8.3.28
Link: <http://127.0.0.1:8080/index.php?rest_route=/>; rel="https://api.w.org/"
Content-Type: text/html; charset=UTF-8
```

### Параметры запуска в блоках А и Б

| Параметр | Назначение |
|---|---|
| `-d` | Запускает контейнер в фоновом режиме. |
| `--name` | Задаёт имя контейнера. WordPress обращается к MySQL по имени `wp_db`. |
| `--network wp_net` | Подключает оба контейнера к сети `wp_net`. |
| `-v /wp/db_data:/var/lib/mysql` | Подключает каталог ВМ с файлами базы MySQL. |
| `-v /wp/wp_data:/var/www/html/wp-content` | Сохраняет темы, плагины и загрузки WordPress на ВМ. |
| `-p 8080:80` | Направляет запросы с порта 8080 ВМ на порт 80 контейнера WordPress. |
| `-e` | Передаёт одну переменную окружения из командной строки. |
| `--env-file` | Загружает переменные из `db.env` для MySQL или `wp.env` для WordPress. |
| `--memory=512m` | Ограничивает память каждого контейнера до 512 МиБ. |
| `--cpus=0.5` | Ограничивает процессорное время каждого контейнера половиной ресурса одного CPU. |

## Часть 6. Раздел «Docker» в скрипте инвентаризации

| Артефакт | Файл |
|---|---|
| Исходный код | [script_passport_v5.sh](script_passport_v5.sh) |
| Docker работает с контейнерами | [inventory_docker.txt](inventory_docker.txt) |
| Служба Docker остановлена | [inventory_stopped.txt](inventory_stopped.txt) |
| Docker не установлен | [inventory_no_docker.txt](inventory_no_docker.txt) |
| Журнал запусков | [report.log](report.log) |
## Вопросы и задания
1. Чем контейнер отличается от виртуальной машины?
Виртуальная машина имеет собственную ОС и ядро. Контейнер использует ядро хоста, поэтому потребляет меньше ресурсов. Изоляцию обеспечивают namespaces (пространства имён) и cgroups (ограничение ресурсов).
2. Чем образ отличается от контейнера?
Образ — неизменяемый шаблон, контейнер — его экземпляр с изменяемым слоем. При удалении контейнера этот слой удаляется. Nano не появился в исходном образе, поскольку был установлен только в контейнере.
3. Что делают docker commit и docker diff?
docker commit создаёт новый образ из изменений контейнера. docker diff показывает добавленные (A), изменённые (C) и удалённые (D) файлы. В новый образ попадает изменяемый слой контейнера, содержимое подключённых томов и каталогов не включается.
4. Чем commit хуже Dockerfile?
- Сложно воспроизвести процесс создания образа.
- В образ могут попасть пароли и ненужные файлы.
- Сложнее отслеживать изменения и контролировать версии.
- Возможен увеличенный размер образа.
commit уместен для экспериментов, отладки и быстрого сохранения изменений.
5. Был ли MySQL доступен из внешней сети?
Нет, поскольку порт MySQL не публиковался через -p. WordPress подключался к базе данных по имени wp_db через внутреннюю сеть wp_net.
6. Почему сайт сохранился после пересоздания контейнеров?
Благодаря Bind Mount данные MySQL и WordPress хранились на хосте в каталогах /wp/db_data и /wp/wp_data. При пересоздании контейнеров эти каталоги подключили повторно.
7. Как автоматически запускать контейнеры при старте системы?
Использовать параметры --restart=always или --restart=unless-stopped при включённом автозапуске службы Docker.

Для существующих контейнеров:
sudo docker update --restart unless-stopped wp_db wp_web
8. Как установить конкретную версию образа? Почему нежелателен latest?
Необходимо указать тег версии образа.
sudo docker pull ubuntu:24.04
Тег latest может указывать на разные версии со временем, что снижает воспроизводимость и может привести к несовместимости.
9. Как посмотреть строку запуска процесса в Linux?
- ps -ef — список процессов с командами запуска.
- ps -p 17277 -o args= — команда запуска конкретного процесса.
- sudo docker top web2 — процессы внутри контейнера.
10. В чём преимущество --env-file перед -e?
Файл позволяет сократить команду запуска, централизованно хранить настройки и повторно использовать их. Пароли не попадают в историю команд оболочки. Доступ к файлу можно ограничить через chmod 600.
11. Чем опасна команда docker rm -f $(docker ps -aq)?
Она принудительно удаляет все контейнеры, включая работающие. Подтверждение защищает от случайного удаления. Данные в изменяемом слое контейнера теряются, а данные в Bind Mount сохраняются на хосте.
12. Как скрипт определяет наличие и состояние Docker?
Команда command -v docker проверяет наличие Docker, а systemctl is-active --quiet docker — состояние службы.
- Если Docker отсутствует — «Docker не установлен».
- Если служба остановлена — «Docker установлен, служба не запущена».
- Если Docker работает — выводятся версии клиента и сервера, список образов и запущенных контейнеров.