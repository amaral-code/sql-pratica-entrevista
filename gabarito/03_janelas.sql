SET search_path = pratica;

-- E1. Top 3 produtos por receita dentro de cada categoria (ROW_NUMBER x RANK x DENSE_RANK)
WITH receita AS (
    SELECT pr.categoria_id, pr.produto_id, sum(i.quantidade * i.preco_unit) AS receita
    FROM itens_pedido i JOIN produtos pr USING (produto_id)
    GROUP BY 1, 2
)
SELECT * FROM (
    SELECT r.*, row_number() OVER (PARTITION BY categoria_id ORDER BY receita DESC, produto_id) AS pos
    FROM receita r
) x
WHERE pos <= 3
ORDER BY categoria_id, pos;

-- E2. Receita mensal + variação vs mês anterior (LAG) + acumulado no ano
WITH m AS (
    SELECT date_trunc('month', p.criado_em)::date AS mes, sum(i.quantidade * i.preco_unit) AS receita
    FROM pedidos p JOIN itens_pedido i USING (pedido_id)
    WHERE p.status <> 'cancelado'
    GROUP BY 1
)
SELECT mes, receita,
       receita - lag(receita) OVER w AS delta,
       round(100.0 * (receita / lag(receita) OVER w - 1), 1) AS pct,
       sum(receita) OVER (ORDER BY mes ROWS UNBOUNDED PRECEDING) AS acumulado
FROM m
WINDOW w AS (ORDER BY mes)
ORDER BY mes;

-- E3. Média móvel de 7 dias de commits (ROWS x RANGE: com dias faltando, RANGE é o correto)
SELECT dia, commits,
       round(avg(commits) OVER (ORDER BY dia RANGE BETWEEN interval '6 days' PRECEDING AND CURRENT ROW), 2) AS mm7
FROM commits_dia
ORDER BY dia
LIMIT 14;

-- E4. Participação de cada produto na receita da categoria (janela sem ORDER BY = total da partição)
SELECT pr.categoria_id, pr.produto_id,
       sum(i.quantidade * i.preco_unit) AS receita,
       round(100 * sum(i.quantidade * i.preco_unit)
             / sum(sum(i.quantidade * i.preco_unit)) OVER (PARTITION BY pr.categoria_id), 1) AS pct_categoria
FROM itens_pedido i JOIN produtos pr USING (produto_id)
GROUP BY 1, 2
ORDER BY 1, 4 DESC;

-- E5. Tempo entre pedidos consecutivos do mesmo cliente e média por cliente
SELECT cliente_id,
       count(*) AS pedidos,
       avg(intervalo) AS intervalo_medio
FROM (
    SELECT cliente_id, criado_em - lag(criado_em) OVER (PARTITION BY cliente_id ORDER BY criado_em) AS intervalo
    FROM pedidos
) x
GROUP BY cliente_id
ORDER BY intervalo_medio
LIMIT 10;

-- E6. NTILE: quartis de clientes por gasto total (segmentação)
WITH gasto AS (
    SELECT p.cliente_id, sum(i.quantidade * i.preco_unit) AS total
    FROM pedidos p JOIN itens_pedido i USING (pedido_id)
    WHERE p.status <> 'cancelado'
    GROUP BY 1
)
SELECT quartil, count(*) AS clientes, min(total), max(total), round(avg(total), 2) AS media
FROM (SELECT *, ntile(4) OVER (ORDER BY total DESC) AS quartil FROM gasto) x
GROUP BY quartil
ORDER BY quartil;
