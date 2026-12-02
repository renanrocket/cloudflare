#!/bin/sh
# Sobe TUNNEL_COUNT túneis Cloudflare (um processo cloudflared por TUNNEL_TOKEN_<n>) e
# supervisiona cada um: se um cair, só ele é reiniciado (após 5 s); os outros seguem de pé.
# Cada linha de log recebe o prefixo [tunel-<n>]. Métricas de cada túnel em 127.0.0.1:(TUNNEL_METRICS_BASE+n),
# base 20240 por padrão (troque se outra coisa no host já usa 20241+, ex.: outro cloudflared).
set -u

COUNT="${TUNNEL_COUNT:-}"
PROTOCOL="${TUNNEL_PROTOCOL:-http2}"
LOGLEVEL="${TUNNEL_LOGLEVEL:-info}"
BASE="${TUNNEL_METRICS_BASE:-20240}"

case "$COUNT" in
    ''|*[!0-9]*)
        echo "[erro] TUNNEL_COUNT precisa ser um número inteiro >= 1 (valor atual: '${COUNT}')." >&2
        exit 1
        ;;
esac
if [ "$COUNT" -lt 1 ]; then
    echo "[erro] TUNNEL_COUNT precisa ser >= 1." >&2
    exit 1
fi
case "$BASE" in
    ''|*[!0-9]*)
        echo "[erro] TUNNEL_METRICS_BASE precisa ser um número (valor atual: '${BASE}')." >&2
        exit 1
        ;;
esac

# Valida todos os tokens antes de subir qualquer túnel (erro claro em vez de container em loop).
i=1
while [ "$i" -le "$COUNT" ]; do
    eval "token=\${TUNNEL_TOKEN_${i}:-}"
    if [ -z "$token" ]; then
        echo "[erro] TUNNEL_COUNT=${COUNT}, mas TUNNEL_TOKEN_${i} está vazio ou não existe no .env." >&2
        exit 1
    fi
    i=$((i + 1))
done

executar_tunel() {
    numero="$1"
    token="$2"
    porta=$((BASE + numero))
    while true; do
        echo "[tunel-${numero}] iniciando (protocolo ${PROTOCOL}, métricas 127.0.0.1:${porta})"
        TUNNEL_TOKEN="$token" cloudflared tunnel --no-autoupdate \
            --protocol "$PROTOCOL" --loglevel "$LOGLEVEL" \
            --metrics "127.0.0.1:${porta}" run 2>&1 |
            while IFS= read -r linha; do
                echo "[tunel-${numero}] ${linha}"
            done
        echo "[tunel-${numero}] encerrou; reiniciando em 5 s"
        sleep 5
    done
}

parar_tudo() {
    trap '' TERM INT
    echo "[tuneis] sinal recebido; encerrando todos os túneis"
    kill 0 2>/dev/null
    exit 0
}
trap parar_tudo TERM INT

echo "[tuneis] subindo ${COUNT} túnel(is)"
i=1
while [ "$i" -le "$COUNT" ]; do
    eval "token=\${TUNNEL_TOKEN_${i}}"
    executar_tunel "$i" "$token" &
    i=$((i + 1))
done

wait
