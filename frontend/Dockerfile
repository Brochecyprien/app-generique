
FROM alpine:latest AS builder

WORKDIR /app

COPY index.html .


FROM nginx:alpine
RUN adduser -D -u 1000 appuser

RUN touch /var/run/nginx.pid \
    && chown -R appuser:appuser /usr/share/nginx/html \
    && chown -R appuser:appuser /var/cache/nginx \
    && chown -R appuser:appuser /var/run \
    && chown -R appuser:appuser /var/log/nginx

WORKDIR /usr/share/nginx/html

COPY --from=builder /app/index.html .
COPY nginx.conf /etc/nginx/conf.d/default.conf

USER appuser

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
