SET search_path = pratica;

-- E1. Árvore de categorias com caminho e nível
WITH RECURSIVE arvore AS (
    SELECT categoria_id, nome, pai_id, 1 AS nivel, nome::text AS caminho
    FROM categorias WHERE pai_id IS NULL
    UNION ALL
    SELECT c.categoria_id, c.nome, c.pai_id, a.nivel + 1, a.caminho || ' > ' || c.nome
    FROM categorias c JOIN arvore a ON c.pai_id = a.categoria_id
)
SELECT * FROM arvore ORDER BY caminho;

-- E2. Receita por categoria RAIZ somando todas as subcategorias
WITH RECURSIVE raiz AS (
    SELECT categoria_id, categoria_id AS raiz_id FROM categorias WHERE pai_id IS NULL
    UNION ALL
    SELECT c.categoria_id, r.raiz_id FROM categorias c JOIN raiz r ON c.pai_id = r.categoria_id
)
SELECT cat.nome AS raiz, sum(i.quantidade * i.preco_unit) AS receita
FROM itens_pedido i
JOIN produtos pr USING (produto_id)
JOIN raiz r USING (categoria_id)
JOIN categorias cat ON cat.categoria_id = r.raiz_id
GROUP BY cat.nome
ORDER BY receita DESC;

-- E3. Rede de indicações: todos os indicados (diretos e indiretos) do cliente 1, com profundidade
WITH RECURSIVE rede AS (
    SELECT cliente_id, indicado_por, 1 AS profundidade
    FROM clientes WHERE indicado_por = 1
    UNION ALL
    SELECT c.cliente_id, c.indicado_por, r.profundidade + 1
    FROM clientes c JOIN rede r ON c.indicado_por = r.cliente_id
    WHERE r.profundidade < 20            -- trava contra ciclos/árvores degeneradas
)
SELECT profundidade, count(*) AS clientes FROM rede GROUP BY 1 ORDER BY 1;

-- E4. Detecção de ciclo (Postgres 14+: cláusula CYCLE). Cria um ciclo de propósito e desfaz.
BEGIN;
UPDATE clientes SET indicado_por = 297
WHERE cliente_id = (SELECT indicado_por FROM clientes WHERE cliente_id = 297);   -- 297 -> X -> 297
WITH RECURSIVE sobe AS (
    SELECT cliente_id, indicado_por FROM clientes WHERE cliente_id = 297
    UNION ALL
    SELECT c.cliente_id, c.indicado_por FROM clientes c JOIN sobe s ON c.cliente_id = s.indicado_por
) CYCLE cliente_id SET tem_ciclo USING caminho
SELECT cliente_id, tem_ciclo, caminho FROM sobe;
ROLLBACK;

-- E5. Gerar série sem generate_series (o que o recursivo faz por baixo)
WITH RECURSIVE dias(d) AS (
    SELECT date '2025-01-01'
    UNION ALL
    SELECT d + 1 FROM dias WHERE d < date '2025-01-07'
)
SELECT d, to_char(d, 'TMDay') AS dia_semana FROM dias;
