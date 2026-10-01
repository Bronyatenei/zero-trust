FROM nginx:stable-alpine3.24

# Обновляем пакеты базового Alpine-образа до доступных исправленных версий
# до запуска security scan в CI.
RUN apk upgrade --no-cache \
    && rm -f /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html
COPY nginx.conf /etc/nginx/nginx.conf
USER 101:101
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
