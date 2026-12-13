-- Dados determinísticos (setseed): todo mundo que roda obtém os MESMOS números,
-- então os resultados esperados do gabarito valem para qualquer máquina.
SET search_path = pratica;
SELECT setseed(0.42);

INSERT INTO categorias VALUES
    (1,'Eletrônicos',NULL),(2,'Casa',NULL),(3,'Livros',NULL),
    (4,'Celulares',1),(5,'Acessórios',1),(6,'Capas',5),(7,'Cozinha',2),(8,'Ficção',3),(9,'Técnicos',3);

INSERT INTO produtos
SELECT g,
       'Produto ' || g,
       (ARRAY[4,5,6,7,8,9,2,3])[1 + (g % 8)],
       round((10 + random() * 990)::numeric, 2)
FROM generate_series(1, 40) g;

INSERT INTO clientes
SELECT g,
       'Cliente ' || g,
       (ARRAY['São Paulo','Rio de Janeiro','Belo Horizonte','Curitiba','Recife','Porto Alegre'])[1 + (g % 6)],
       (ARRAY['SP','RJ','MG','PR','PE','RS'])[1 + (g % 6)],
       date '2025-01-01' + (random() * 300)::int,
       CASE WHEN g > 10 AND g % 3 = 0 THEN 1 + (random() * (g / 2))::int END
FROM generate_series(1, 300) g;

-- 3.000 pedidos ao longo de 2025; ~8% cancelados; cupom em ~15%
INSERT INTO pedidos
SELECT g,
       1 + (random() * 259)::int,          -- clientes 261..300 nunca compram
       timestamptz '2025-01-01 08:00-03' + (random() * 364) * interval '1 day' + (random() * 14) * interval '1 hour',
       CASE WHEN r < 0.08 THEN 'cancelado' WHEN r < 0.15 THEN 'criado' WHEN r < 0.30 THEN 'pago'
            WHEN r < 0.45 THEN 'enviado' ELSE 'entregue' END,
       CASE WHEN random() < 0.15 THEN (ARRAY['BEMVINDO','FRETEGRATIS','BLACK10'])[1 + (random()*2)::int] END
FROM (SELECT g, random() AS r FROM generate_series(1, 3000) g) s;

INSERT INTO itens_pedido
SELECT DISTINCT ON (p.pedido_id, pr) p.pedido_id, pr, 1 + (random() * 3)::int, prod.preco
FROM pedidos p
CROSS JOIN LATERAL (SELECT 1 + (random() * 35)::int + p.pedido_id * 0 AS pr   -- produtos 37..40 nunca vendem
                    FROM generate_series(1, 1 + (p.pedido_id % 4))) x
JOIN produtos prod ON prod.produto_id = x.pr;

-- Pagamento para pedidos não 'criado'; alguns pedidos pagos em 2 parcelas
INSERT INTO pagamentos
SELECT row_number() OVER (), pedido_id, pago_em, metodo, valor FROM (
    SELECT p.pedido_id,
           p.criado_em + (random() * 48) * interval '1 hour' AS pago_em,
           (ARRAY['pix','cartao','boleto'])[1 + (random() * 2)::int] AS metodo,
           round(t.total / CASE WHEN p.pedido_id % 10 = 0 THEN 2 ELSE 1 END, 2) AS valor
    FROM pedidos p
    JOIN (SELECT pedido_id, sum(quantidade * preco_unit) AS total FROM itens_pedido GROUP BY 1) t USING (pedido_id)
    CROSS JOIN generate_series(1, CASE WHEN p.pedido_id % 10 = 0 THEN 2 ELSE 1 END)
    WHERE p.status <> 'criado'
    ORDER BY 1, 2
) s;

-- Sujeira proposital: 12 pagamentos a menor (divergência para conciliar)
UPDATE pagamentos SET valor = valor - 10 WHERE pagamento_id % 257 = 0;

-- Eventos: 2.500 sessões; cada uma avança no funil visita -> carrinho -> checkout -> compra
-- com desistência a cada etapa, eventos a poucos minutos um do outro.
-- ~2% de duplicatas exatas (mesmo cliente, instante e tipo) vêm logo abaixo.
INSERT INTO eventos
SELECT row_number() OVER (ORDER BY ocorrido_em, cliente_id), cliente_id, ocorrido_em, tipo FROM (
    SELECT s.cliente_id,
           s.inicio + (etapa - 1) * (2 + random() * 8) * interval '1 minute' AS ocorrido_em,
           (ARRAY['visita','carrinho','checkout','compra'])[etapa] AS tipo
    FROM (SELECT 1 + (random() * 299)::int AS cliente_id,
                 timestamptz '2025-06-01 00:00-03' + (random() * 60) * interval '1 day' AS inicio,
                 CASE WHEN r < 0.45 THEN 1 WHEN r < 0.75 THEN 2 WHEN r < 0.90 THEN 3 ELSE 4 END AS etapas
          FROM (SELECT random() AS r FROM generate_series(1, 2500)) x) s
    CROSS JOIN LATERAL generate_series(1, s.etapas) etapa
) e;
INSERT INTO eventos
SELECT 100000 + row_number() OVER (), cliente_id, ocorrido_em, tipo
FROM eventos WHERE evento_id % 50 = 0;

-- Histórico de preços: 3 vigências por produto
INSERT INTO precos_hist
SELECT produto_id, round(preco * f, 2), de, lead(de) OVER (PARTITION BY produto_id ORDER BY de) - 1
FROM produtos
CROSS JOIN (VALUES (date '2025-01-01', 0.90), (date '2025-05-01', 0.95), (date '2025-09-01', 1.00)) v(de, f);

-- Atividade: 365 dias com buracos (dias com 0 commits = quebra de streak)
INSERT INTO commits_dia
SELECT d::date, CASE WHEN random() < 0.30 THEN 0 ELSE 1 + (random() * 12)::int END
FROM generate_series(date '2025-01-01', date '2025-12-31', interval '1 day') d;

INSERT INTO contas VALUES (1,'Ana',100000),(2,'Bia',50000),(3,'Caio',0);
INSERT INTO lancamentos (lancamento_id, conta_id, valor, criado_em) VALUES
    (1,1, 100000,'2025-01-02'),(2,2, 50000,'2025-01-03'),
    (3,1,  -2000,'2025-01-05'),(3,3,  2000,'2025-01-05'),
    (4,2,  -1500,'2025-01-06'),(4,3,  1500,'2025-01-06');
UPDATE contas SET saldo = (SELECT sum(valor) FROM lancamentos l WHERE l.conta_id = contas.conta_id);

ANALYZE;
