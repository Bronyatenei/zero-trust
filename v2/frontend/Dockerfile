FROM nginx:1.27-alpine
RUN rm -f /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html
COPY nginx.conf /etc/nginx/nginx.conf
USER 101:101
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
