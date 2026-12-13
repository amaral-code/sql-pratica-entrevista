SET search_path = pratica;
-- Base pequena: o planner às vezes prefere Seq Scan mesmo com índice (e está certo).
-- Para ver os índices em ação, os exemplos usam uma tabela maior.
DROP TABLE IF EXISTS pedidos_grande;
CREATE TABLE pedidos_grande AS
SELECT g AS pedido_id,
       (1 + (g::bigint * 7919) % 50000)::int AS cliente_id,
       timestamptz '2024-01-01' + (g % 730) * interval '1 day' + (g % 1440) * interval '1 minute' AS criado_em,
       (ARRAY['criado','pago','enviado','entregue','cancelado'])[1 + g % 5] AS status,
       (g % 100000) / 100.0 AS total
FROM generate_series(1, 500000) g;
ALTER TABLE pedidos_grande ADD PRIMARY KEY (pedido_id);
ANALYZE pedidos_grande;

-- E1. Paginação: OFFSET lê e descarta tudo antes; keyset vai direto pelo índice
CREATE INDEX pg_criado_id ON pedidos_grande (criado_em, pedido_id);
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM pedidos_grande ORDER BY criado_em, pedido_id OFFSET 400000 LIMIT 20;
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM pedidos_grande
WHERE (criado_em, pedido_id) > (timestamptz '2025-07-01', 0)     -- última linha da página anterior
ORDER BY criado_em, pedido_id LIMIT 20;

-- E2. Índice composto: a ordem das colunas importa (igualdade primeiro, depois intervalo/ordem)
CREATE INDEX pg_cliente_criado ON pedidos_grande (cliente_id, criado_em DESC);
EXPLAIN (COSTS OFF)
SELECT * FROM pedidos_grande WHERE cliente_id = 42 ORDER BY criado_em DESC LIMIT 5;

-- E3. Índice parcial: só as linhas que a consulta quente procura
CREATE INDEX pg_cancelados ON pedidos_grande (criado_em) WHERE status = 'cancelado';
EXPLAIN (COSTS OFF)
SELECT count(*) FROM pedidos_grande WHERE status = 'cancelado' AND criado_em >= '2025-12-01';

-- E4. Covering index (INCLUDE) -> Index Only Scan, sem ir na tabela
CREATE INDEX pg_cliente_total ON pedidos_grande (cliente_id) INCLUDE (total);
VACUUM pedidos_grande;   -- visibility map em dia, senão o Index Only Scan visita a heap
EXPLAIN (COSTS OFF)
SELECT sum(total) FROM pedidos_grande WHERE cliente_id = 42;

-- E5. Consulta não-sargable: função na coluna impede o uso do índice
EXPLAIN (COSTS OFF)
SELECT count(*) FROM pedidos_grande WHERE date(criado_em AT TIME ZONE 'UTC') = '2025-03-10';   -- Seq Scan
EXPLAIN (COSTS OFF)
SELECT count(*) FROM pedidos_grande
WHERE criado_em >= '2025-03-10 00:00+00' AND criado_em < '2025-03-11 00:00+00';             -- usa índice

-- E6. Quanto cada índice custa e se é usado
SELECT indexrelname AS indice, pg_size_pretty(pg_relation_size(indexrelid)) AS tamanho, idx_scan AS usos
FROM pg_stat_user_indexes WHERE relname = 'pedidos_grande' ORDER BY pg_relation_size(indexrelid) DESC;

DROP TABLE pedidos_grande;
