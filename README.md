# cloudflare-tunel

Sobe **vários túneis Cloudflare** com um único `docker compose up`. Quantos e quais: só no `.env`.

## Usar

```bash
cp .env.example .env     # TUNNEL_COUNT e TUNNEL_TOKEN_1 .. TUNNEL_TOKEN_N
docker compose up -d --build
docker compose ps        # "healthy" = TODOS os túneis conectados à Cloudflare
docker compose logs -f   # linhas com prefixo [tunel-1], [tunel-2]...
```

Exemplo de `.env` com 3 túneis (qualquer N serve, sem editar o compose):

```
TUNNEL_COUNT=3
TUNNEL_TOKEN_1=...
TUNNEL_TOKEN_2=...
TUNNEL_TOKEN_3=...
```

- Se `TUNNEL_COUNT` não bater com os tokens (faltou um, ou não é número), o container **não sobe** e diz qual está faltando.
- Para adicionar um túnel: aumentar `TUNNEL_COUNT`, incluir `TUNNEL_TOKEN_<n>` e rodar `docker compose up -d` (o container é recriado).
- Cada túnel é um processo supervisionado: se um cair, só ele reinicia (após 5 s); os outros seguem de pé.
- Métricas e prontidão do túnel `n` em `127.0.0.1:(20240+n)` do host (`/metrics`, `/ready`). Se essas portas já estiverem
  em uso (outro `cloudflared` no host, como o do Big Bear durante a troca), mude a base com `TUNNEL_METRICS_BASE`
  (ex.: `20340` → túnel 1 em `20341`). Sem isso o túnel não abre as métricas e o healthcheck consultaria o outro processo.

## CasaOS: não gerenciar este projeto por ele

No servidor o CasaOS mostra este container, mas ele **não é um app do CasaOS** (fica em `~/services`, fora de
`/var/lib/casaos/apps`). Se ele parecer "inativo" na tela, não use editar/importar/instalar personalizado: isso reescreve o
`docker-compose.yml`, copia os tokens para `environment:` (que vence o `.env`) e quebrou o túnel em 04/11/2026.
`docker compose up`, `--build` e `--force-recreate` são seguros e não mexem no arquivo. Para conferir o estado real:
`docker compose ps` (deve estar `healthy`) e `docker compose logs`. O label `icon` do compose só dá o ícone na vitrine.

## Como funciona

A imagem oficial do `cloudflared` não tem shell, então o `Dockerfile` copia o binário oficial (versão fixa) para uma imagem
Alpine pequena, e o `entrypoint.sh` lê o `.env` e sobe um `cloudflared` por token.

## Decisões

- **`network_mode: host`** (como o container do Big Bear): rotas do painel da Cloudflare que apontam para `localhost:PORTA`
  continuam valendo. O `extra_hosts` também mantém as escritas como `host.docker.internal:PORTA`. Para bridge:
  `TUNNEL_NETWORK_MODE=bridge`.
- **`http2`** por padrão (`TUNNEL_PROTOCOL`): o QUIC/UDP ficou instável em 31/10/2026 e derrubou os serviços.
- **Versão fixa** (`CLOUDFLARED_VERSION`), sem `latest` e sem autoupdate; atualizar de propósito e rodar `--build`.
- Roda como usuário não privilegiado (65532), igual à imagem oficial.

## Migrando do compose antigo (1 túnel, `TUNNEL_TOKEN`)

No `.env`: trocar `TUNNEL_TOKEN=...` por `TUNNEL_COUNT=1` e `TUNNEL_TOKEN_1=...`. O container antigo se chama
`cloudflared`; o novo, `cloudflared-tuneis`. Pode subir os dois por um instante com o mesmo token (a Cloudflare trata como
réplicas) e depois remover o antigo (`docker rm -f cloudflared`). **Não mudar as rotas no painel enquanto os dois rodam.**
