FROM postgres:16.15-trixie
COPY init.sql /docker-entrypoint-initdb.d/001-init.sql

# Устанавливаем последние исправления Debian-пакетов до Trivy scan.
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# В Kubernetes контейнер запускается сразу от имени postgres (UID 999),
# поэтому root-only helper gosu из базового образа не используется.
# Удаление helper из финального слоя исключает его устаревшие Go-библиотеки
# из итогового image и оставляет Trivy-проверку включённой.
RUN rm -f /usr/local/bin/gosu
USER postgres
