#!/usr/bin/env bash
# Recria a base de prática e roda todo o gabarito. Falha no primeiro erro de SQL.
#   DATABASE_URL=postgres://user:pass@localhost:5432/db ./scripts/rodar_gabarito.sh
set -euo pipefail
cd "$(dirname "$0")/.."
URL="${DATABASE_URL:-postgres://postgres:postgres@localhost:5432/postgres}"
export PGOPTIONS='-c client_min_messages=warning'
PSQL=(psql "$URL" -X -q -v ON_ERROR_STOP=1 -o /dev/null)

"${PSQL[@]}" -f schema/01_schema.sql -f schema/02_seed.sql
echo "base criada: $(psql "$URL" -XAtc 'SELECT count(*) FROM pratica.pedidos') pedidos"
for f in gabarito/*.sql; do
    start=$(date +%s%N)
    "${PSQL[@]}" -f "$f" 2> >(grep -v NOTICE >&2)
    printf '  ok  %-36s %5d ms\n' "$f" $(( ($(date +%s%N) - start) / 1000000 ))
done

# A base tem de continuar igual depois do gabarito (exercícios que escrevem fazem ROLLBACK)
check=$(psql "$URL" -XAt -v ON_ERROR_STOP=1 -c "
  SELECT (SELECT sum(saldo) FROM pratica.contas) = 150000
     AND (SELECT count(*) FROM pratica.lancamentos) = 6
     AND (SELECT count(*) FROM pratica.precos_hist) = 120
     AND NOT EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'pratica' AND tablename LIKE 't\_%')")
[ "$check" = t ] && echo "base intacta" || { echo "BASE ALTERADA pelo gabarito" >&2; exit 1; }
