SET search_path = pratica;

-- E1. Receita e ticket médio por mês (só pedidos não cancelados)
SELECT date_trunc('month', p.criado_em)::date AS mes,
       count(DISTINCT p.pedido_id)            AS pedidos,
       sum(i.quantidade * i.preco_unit)       AS receita,
       round(sum(i.quantidade * i.preco_unit) / count(DISTINCT p.pedido_id), 2) AS ticket_medio
FROM pedidos p
JOIN itens_pedido i USING (pedido_id)
WHERE p.status <> 'cancelado'
GROUP BY 1
ORDER BY 1;

-- E2. COUNT(*) x COUNT(col) x COUNT(DISTINCT col)
SELECT count(*) AS pedidos, count(cupom) AS com_cupom, count(DISTINCT cupom) AS cupons_distintos
FROM pedidos;

-- E3. Pivot com FILTER: pedidos por status em colunas, por UF
SELECT c.uf,
       count(*) FILTER (WHERE p.status = 'entregue')  AS entregues,
       count(*) FILTER (WHERE p.status = 'cancelado') AS cancelados,
       round(100.0 * count(*) FILTER (WHERE p.status = 'cancelado') / count(*), 1) AS pct_cancelado
FROM pedidos p JOIN clientes c USING (cliente_id)
GROUP BY c.uf
ORDER BY pct_cancelado DESC;

-- E4. HAVING: clientes com 15+ pedidos e nenhum cancelado
SELECT cliente_id, count(*) AS pedidos
FROM pedidos
GROUP BY cliente_id
HAVING count(*) >= 15 AND bool_and(status <> 'cancelado')
ORDER BY pedidos DESC;

-- E5. Subtotais com ROLLUP (UF -> cidade -> total geral)
SELECT coalesce(c.uf, 'TOTAL') AS uf,
       coalesce(c.cidade, CASE WHEN c.uf IS NOT NULL THEN 'subtotal' END) AS cidade,
       count(*) AS pedidos
FROM pedidos p JOIN clientes c USING (cliente_id)
GROUP BY ROLLUP (c.uf, c.cidade)
ORDER BY c.uf NULLS LAST, c.cidade NULLS LAST;

-- E6. Mediana e p90 do valor do pedido (percentile_cont)
WITH t AS (SELECT pedido_id, sum(quantidade * preco_unit) AS total FROM itens_pedido GROUP BY 1)
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY total) AS mediana,
       percentile_cont(0.9) WITHIN GROUP (ORDER BY total) AS p90,
       round(avg(total), 2) AS media
FROM t;
