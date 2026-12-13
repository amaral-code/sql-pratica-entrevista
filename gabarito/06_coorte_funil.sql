SET search_path = pratica;

-- E1. Coorte por mês da primeira compra x retenção nos meses seguintes
WITH compras AS (
    SELECT cliente_id, date_trunc('month', criado_em)::date AS mes
    FROM pedidos WHERE status <> 'cancelado'
    GROUP BY 1, 2
), coorte AS (
    SELECT cliente_id, min(mes) AS mes_coorte FROM compras GROUP BY 1
)
SELECT c.mes_coorte,
       (extract(year FROM age(x.mes, c.mes_coorte)) * 12 + extract(month FROM age(x.mes, c.mes_coorte)))::int AS mes_n,
       count(DISTINCT x.cliente_id) AS ativos,
       round(100.0 * count(DISTINCT x.cliente_id)
             / max(count(DISTINCT x.cliente_id)) OVER (PARTITION BY c.mes_coorte), 1) AS pct_retido
FROM coorte c JOIN compras x USING (cliente_id)
GROUP BY 1, 2
HAVING c.mes_coorte <= '2025-03-01'
ORDER BY 1, 2;

-- E2. Funil: quantos clientes fizeram cada etapa (em qualquer ordem) e conversão etapa a etapa
WITH etapas AS (
    SELECT cliente_id,
           bool_or(tipo = 'visita')   AS visitou,
           bool_or(tipo = 'carrinho') AS carrinho,
           bool_or(tipo = 'checkout') AS checkout,
           bool_or(tipo = 'compra')   AS comprou
    FROM eventos GROUP BY 1
)
SELECT count(*) FILTER (WHERE visitou) AS visitou,
       count(*) FILTER (WHERE visitou AND carrinho) AS carrinho,
       count(*) FILTER (WHERE visitou AND carrinho AND checkout) AS checkout,
       count(*) FILTER (WHERE visitou AND carrinho AND checkout AND comprou) AS comprou
FROM etapas;

-- E3. Funil ORDENADO: compra só conta se veio depois de checkout, que veio depois de carrinho...
WITH t AS (
    SELECT cliente_id,
           min(ocorrido_em) FILTER (WHERE tipo = 'visita') AS t_visita
    FROM eventos GROUP BY 1
), t2 AS (
    SELECT t.*, (SELECT min(ocorrido_em) FROM eventos e WHERE e.cliente_id = t.cliente_id
                  AND e.tipo = 'carrinho' AND e.ocorrido_em > t.t_visita) AS t_carrinho
    FROM t
), t3 AS (
    SELECT t2.*, (SELECT min(ocorrido_em) FROM eventos e WHERE e.cliente_id = t2.cliente_id
                   AND e.tipo = 'checkout' AND e.ocorrido_em > t2.t_carrinho) AS t_checkout
    FROM t2
)
SELECT count(t_visita) AS visita, count(t_carrinho) AS carrinho, count(t_checkout) AS checkout,
       count(*) FILTER (WHERE EXISTS (SELECT 1 FROM eventos e WHERE e.cliente_id = t3.cliente_id
                                      AND e.tipo = 'compra' AND e.ocorrido_em > t3.t_checkout)) AS compra
FROM t3;

-- E4. RFM simples: recência, frequência e valor em quintis
WITH base AS (
    SELECT p.cliente_id,
           date '2026-01-01' - max(p.criado_em)::date AS recencia_dias,
           count(DISTINCT p.pedido_id)                AS frequencia,
           sum(i.quantidade * i.preco_unit)           AS valor
    FROM pedidos p JOIN itens_pedido i USING (pedido_id)
    WHERE p.status <> 'cancelado'
    GROUP BY 1
)
SELECT *, r::text || f || m AS segmento
FROM (
    SELECT cliente_id, recencia_dias, frequencia, valor,
           ntile(5) OVER (ORDER BY recencia_dias DESC) AS r,   -- 5 = comprou há pouco
           ntile(5) OVER (ORDER BY frequencia)         AS f,
           ntile(5) OVER (ORDER BY valor)              AS m
    FROM base
) x            -- alias de janela não pode ser usado no ORDER BY com expressão: subquery
ORDER BY r + f + m DESC, cliente_id
LIMIT 10;
