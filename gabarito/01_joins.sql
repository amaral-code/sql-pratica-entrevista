SET search_path = pratica;

-- E1. Clientes que nunca fizeram pedido (anti-join)
SELECT c.cliente_id, c.nome
FROM clientes c
WHERE NOT EXISTS (SELECT 1 FROM pedidos p WHERE p.cliente_id = c.cliente_id)
ORDER BY c.cliente_id;

-- E2. A armadilha do NOT IN com NULL: pedidos cujo cupom NÃO está na lista de cupons "BLACK10".
-- Errado (devolve 0 linhas se a subquery tiver um NULL):
SELECT count(*) AS errado
FROM pedidos p
WHERE p.cupom NOT IN (SELECT cupom FROM pedidos WHERE status = 'cancelado');
-- Certo: NOT EXISTS trata NULL como "não casou"
SELECT count(*) AS certo
FROM pedidos p
WHERE NOT EXISTS (SELECT 1 FROM pedidos x
                  WHERE x.status = 'cancelado' AND x.cupom = p.cupom);

-- E3. Produtos que nunca foram vendidos, com nome da categoria (LEFT JOIN + IS NULL)
SELECT pr.produto_id, pr.nome, cat.nome AS categoria
FROM produtos pr
JOIN categorias cat USING (categoria_id)
LEFT JOIN itens_pedido i USING (produto_id)
WHERE i.produto_id IS NULL;

-- E4. Semi-join: clientes que compraram pelo menos um produto da categoria 'Livros' (ou filhas)
SELECT c.cliente_id, c.nome
FROM clientes c
WHERE EXISTS (
    SELECT 1
    FROM pedidos p
    JOIN itens_pedido i USING (pedido_id)
    JOIN produtos pr USING (produto_id)
    JOIN categorias cat USING (categoria_id)
    WHERE p.cliente_id = c.cliente_id
      AND (cat.nome = 'Livros' OR cat.pai_id = (SELECT categoria_id FROM categorias WHERE nome = 'Livros'))
)
ORDER BY c.cliente_id
LIMIT 10;

-- E5. Fan-out: total pago x total dos itens por pedido.
-- Errado: juntar pagamentos e itens na mesma query multiplica linhas (pedido com 2 pagamentos dobra itens).
-- Certo: agregar cada lado ANTES do join.
WITH it AS (SELECT pedido_id, sum(quantidade * preco_unit) AS total_itens FROM itens_pedido GROUP BY 1),
     pg AS (SELECT pedido_id, sum(valor) AS total_pago FROM pagamentos GROUP BY 1)
SELECT p.pedido_id, it.total_itens, pg.total_pago, it.total_itens - coalesce(pg.total_pago, 0) AS diferenca
FROM pedidos p
JOIN it USING (pedido_id)
LEFT JOIN pg USING (pedido_id)
WHERE p.status IN ('pago','enviado','entregue')
  AND abs(it.total_itens - coalesce(pg.total_pago, 0)) > 0.01
ORDER BY abs(it.total_itens - coalesce(pg.total_pago, 0)) DESC
LIMIT 10;

-- E6. LATERAL: o pedido mais recente de cada cliente (top-1 por grupo sem janela)
SELECT c.cliente_id, ult.pedido_id, ult.criado_em
FROM clientes c
CROSS JOIN LATERAL (
    SELECT p.pedido_id, p.criado_em FROM pedidos p
    WHERE p.cliente_id = c.cliente_id
    ORDER BY p.criado_em DESC
    LIMIT 1
) ult
ORDER BY c.cliente_id
LIMIT 10;
