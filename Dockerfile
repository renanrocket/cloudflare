# Imagem própria só porque a oficial (distroless) não tem shell, e precisamos de um script que
# suba N túneis a partir do .env. O binário do cloudflared é o oficial, na versão fixada.
ARG CLOUDFLARED_VERSION=2026.10.0

FROM cloudflare/cloudflared:${CLOUDFLARED_VERSION} AS cloudflared

FROM alpine:3.22
RUN apk add --no-cache ca-certificates tzdata
COPY --from=cloudflared /usr/local/bin/cloudflared /usr/local/bin/cloudflared
COPY entrypoint.sh healthcheck.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/healthcheck.sh

# Mesmo usuário não privilegiado da imagem oficial.
USER 65532:65532
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
