SET search_path = pratica;

-- E1. Encontrar duplicatas exatas de eventos (mesmo cliente, instante e tipo)
SELECT cliente_id, ocorrido_em, tipo, count(*) AS copias, array_agg(evento_id ORDER BY evento_id) AS ids
FROM eventos
GROUP BY cliente_id, ocorrido_em, tipo
HAVING count(*) > 1
ORDER BY copias DESC, cliente_id
LIMIT 10;

-- E2. Deduplicar mantendo o menor evento_id (padrão do staging no dbt)
SELECT count(*) AS total_dedup FROM (
    SELECT *, row_number() OVER (PARTITION BY cliente_id, ocorrido_em, tipo ORDER BY evento_id) AS rn
    FROM eventos
) x WHERE rn = 1;

-- Alternativa Postgres: DISTINCT ON
SELECT count(*) AS total_distinct_on FROM (
    SELECT DISTINCT ON (cliente_id, ocorrido_em, tipo) *
    FROM eventos
    ORDER BY cliente_id, ocorrido_em, tipo, evento_id
) x;

-- E3. Apagar as duplicatas de verdade (numa transação; ROLLBACK para não estragar a base)
BEGIN;
DELETE FROM eventos e
USING (
    SELECT evento_id, row_number() OVER (PARTITION BY cliente_id, ocorrido_em, tipo ORDER BY evento_id) AS rn
    FROM eventos
) d
WHERE e.evento_id = d.evento_id AND d.rn > 1;
ROLLBACK;

-- E4. SCD2: preço vigente de cada item NA DATA do pedido (join por intervalo)
SELECT i.pedido_id, i.produto_id, p.criado_em::date AS data_pedido, h.preco AS preco_na_epoca, h.valido_de
FROM itens_pedido i
JOIN pedidos p USING (pedido_id)
JOIN precos_hist h
  ON h.produto_id = i.produto_id
 AND p.criado_em::date >= h.valido_de
 AND p.criado_em::date <= coalesce(h.valido_ate, 'infinity')
ORDER BY i.pedido_id
LIMIT 10;

-- E5. Validar o SCD2: nenhuma sobreposição de vigência e exatamente uma vigente por produto
SELECT 'sobreposicao' AS problema, a.produto_id
FROM precos_hist a JOIN precos_hist b
  ON a.produto_id = b.produto_id AND a.valido_de < b.valido_de
 AND b.valido_de <= coalesce(a.valido_ate, 'infinity')
UNION ALL
SELECT 'vigentes <> 1', produto_id
FROM precos_hist GROUP BY produto_id HAVING count(*) FILTER (WHERE valido_ate IS NULL) <> 1;

-- E6. Aplicar um novo preço como SCD2 (fecha a vigência atual, abre a nova) — atômico
BEGIN;
WITH fecha AS (
    UPDATE precos_hist SET valido_ate = date '2025-12-01' - 1
    WHERE produto_id = 1 AND valido_ate IS NULL
    RETURNING produto_id
)
INSERT INTO precos_hist (produto_id, preco, valido_de)
SELECT produto_id, 199.90, date '2025-12-01' FROM fecha;
SELECT * FROM precos_hist WHERE produto_id = 1 ORDER BY valido_de;
ROLLBACK;
