SET search_path = pratica;
BEGIN;

-- E1. UPSERT: consolidar contagem diária (insere ou soma)
CREATE TABLE t_vendas_dia (dia date PRIMARY KEY, pedidos int NOT NULL, atualizado_em timestamptz NOT NULL);
INSERT INTO t_vendas_dia
SELECT criado_em::date, count(*), now() FROM pedidos WHERE criado_em < '2025-02-01' GROUP BY 1;
-- reprocessar janeiro + fevereiro: dias existentes são SOBRESCRITOS (idempotente), novos inseridos
INSERT INTO t_vendas_dia AS v
SELECT criado_em::date, count(*), now() FROM pedidos WHERE criado_em < '2025-03-01' GROUP BY 1
ON CONFLICT (dia) DO UPDATE
   SET pedidos = EXCLUDED.pedidos, atualizado_em = EXCLUDED.atualizado_em
 WHERE v.pedidos IS DISTINCT FROM EXCLUDED.pedidos;   -- não reescreve linha que não mudou
SELECT count(*) AS dias, sum(pedidos) AS pedidos FROM t_vendas_dia;

-- E2. Idempotency key: a mesma requisição duas vezes grava uma vez só
CREATE TABLE t_requisicoes (chave text PRIMARY KEY, hash bytea NOT NULL, resultado int NOT NULL);
CREATE FUNCTION pratica.t_processa(p_chave text, p_payload jsonb) RETURNS int LANGUAGE plpgsql AS $$
DECLARE v_hash bytea := sha256(convert_to(p_payload::text, 'UTF8')); v_prev pratica.t_requisicoes;
BEGIN
    INSERT INTO pratica.t_requisicoes VALUES (p_chave, v_hash, (p_payload->>'valor')::int)
    ON CONFLICT (chave) DO NOTHING;
    IF FOUND THEN RETURN (p_payload->>'valor')::int; END IF;    -- primeira vez
    SELECT * INTO v_prev FROM pratica.t_requisicoes WHERE chave = p_chave;
    IF v_prev.hash <> v_hash THEN
        RAISE EXCEPTION 'chave % reutilizada com outro payload', p_chave USING ERRCODE = 'unique_violation';
    END IF;
    RETURN v_prev.resultado;                                     -- replay
END $$;
SELECT pratica.t_processa('abc', '{"valor": 10}') AS primeira,
       pratica.t_processa('abc', '{"valor": 10}') AS replay;
SELECT count(*) AS gravadas FROM t_requisicoes;

-- E3. MERGE (Postgres 15+): sincronizar cadastro vindo de uma carga
CREATE TABLE t_produtos AS SELECT produto_id, nome, preco FROM produtos WHERE produto_id <= 5;
CREATE TEMP TABLE carga (produto_id int, nome text, preco numeric, removido boolean);
INSERT INTO carga VALUES (1, 'Produto 1', 1.00, false), (2, NULL, NULL, true), (99, 'Novo', 5.00, false);
MERGE INTO t_produtos t
USING carga c ON c.produto_id = t.produto_id
WHEN MATCHED AND c.removido THEN DELETE
WHEN MATCHED THEN UPDATE SET nome = c.nome, preco = c.preco
WHEN NOT MATCHED AND NOT c.removido THEN INSERT VALUES (c.produto_id, c.nome, c.preco);
SELECT * FROM t_produtos ORDER BY produto_id;

-- E4. Transactional outbox: o evento é gravado na MESMA transação do dado
CREATE TABLE t_outbox (id bigserial PRIMARY KEY, agregado text, tipo text, payload jsonb,
                       criado_em timestamptz DEFAULT now(), publicado_em timestamptz);
WITH novo AS (
    UPDATE pedidos SET status = 'enviado' WHERE pedido_id = 1 RETURNING pedido_id, status
)
INSERT INTO t_outbox (agregado, tipo, payload)
SELECT 'pedido:' || pedido_id, 'pedido_enviado', jsonb_build_object('pedido_id', pedido_id, 'status', status)
FROM novo;
-- o publicador lê em lotes, sem disputa entre réplicas:
SELECT id, tipo, payload FROM t_outbox WHERE publicado_em IS NULL ORDER BY id LIMIT 100 FOR UPDATE SKIP LOCKED;

-- E5. Carga incremental com marca d'água (watermark) + janela de atraso (lookback)
CREATE TABLE t_controle (tabela text PRIMARY KEY, ate timestamptz NOT NULL);
INSERT INTO t_controle VALUES ('pagamentos', '2025-06-01');
SELECT count(*) AS a_processar
FROM pagamentos
WHERE pago_em > (SELECT ate FROM t_controle WHERE tabela = 'pagamentos') - interval '3 days';  -- reprocessa 3 dias
UPDATE t_controle SET ate = (SELECT max(pago_em) FROM pagamentos) WHERE tabela = 'pagamentos';

ROLLBACK;
