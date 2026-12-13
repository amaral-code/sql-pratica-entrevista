SET search_path = pratica;
-- Rode em DUAS sessões psql para ver o efeito. Aqui fica o roteiro e a versão segura.

-- E1. Transferência atômica com trava, na ordem de conta_id (evita deadlock A->B x B->A)
BEGIN;
SELECT conta_id, saldo FROM contas WHERE conta_id IN (1, 2) ORDER BY conta_id FOR UPDATE;
UPDATE contas SET saldo = saldo - 3000 WHERE conta_id = 1;
UPDATE contas SET saldo = saldo + 3000 WHERE conta_id = 2;
INSERT INTO lancamentos (lancamento_id, conta_id, valor) VALUES (5, 1, -3000), (5, 2, 3000);
COMMIT;

-- E2. Saldo insuficiente: o CHECK (saldo >= 0) aborta a transação inteira
DO $$
BEGIN
    UPDATE contas SET saldo = saldo - 999999999 WHERE conta_id = 3;
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'recusado pelo CHECK: %', SQLERRM;
END $$;

-- E3. Invariante de partidas dobradas: todo lancamento_id soma zero
SELECT lancamento_id, sum(valor) FROM lancamentos GROUP BY 1 HAVING sum(valor) <> 0;

-- E4. Saldo materializado bate com a soma dos lançamentos?
SELECT c.conta_id, c.saldo, coalesce(sum(l.valor), 0) AS soma
FROM contas c LEFT JOIN lancamentos l USING (conta_id)
GROUP BY c.conta_id, c.saldo
HAVING c.saldo <> coalesce(sum(l.valor), 0);

-- E5. Fila de trabalho sem disputa: SKIP LOCKED (vários workers pegam itens diferentes)
CREATE TEMP TABLE fila (id int PRIMARY KEY, feito boolean DEFAULT false);
INSERT INTO fila SELECT generate_series(1, 10);
BEGIN;
WITH pega AS (
    SELECT id FROM fila WHERE NOT feito ORDER BY id LIMIT 3 FOR UPDATE SKIP LOCKED
)
UPDATE fila f SET feito = true FROM pega WHERE f.id = pega.id RETURNING f.id;
COMMIT;

-- E6. Desfazer o E1 para manter a base reprodutível
BEGIN;
UPDATE contas SET saldo = saldo + 3000 WHERE conta_id = 1;
UPDATE contas SET saldo = saldo - 3000 WHERE conta_id = 2;
DELETE FROM lancamentos WHERE lancamento_id = 5;
COMMIT;

/* Roteiro em duas sessões (não roda no script):

  -- Lost update em READ COMMITTED sem trava:
  S1: BEGIN; SELECT saldo FROM contas WHERE conta_id = 1;           -- lê 98000
  S2: BEGIN; SELECT saldo FROM contas WHERE conta_id = 1;           -- lê 98000
  S1: UPDATE contas SET saldo = 98000 - 1000 WHERE conta_id = 1; COMMIT;
  S2: UPDATE contas SET saldo = 98000 - 1000 WHERE conta_id = 1; COMMIT;   -- perdeu 1000!
  Correções: UPDATE relativo (saldo = saldo - 1000), SELECT ... FOR UPDATE, ou SERIALIZABLE + retry.

  -- Deadlock:
  S1: BEGIN; UPDATE contas SET saldo = saldo WHERE conta_id = 1;
  S2: BEGIN; UPDATE contas SET saldo = saldo WHERE conta_id = 2;
  S1: UPDATE contas SET saldo = saldo WHERE conta_id = 2;   -- espera S2
  S2: UPDATE contas SET saldo = saldo WHERE conta_id = 1;   -- ERROR 40P01 deadlock detected
  Correção: travar sempre na mesma ordem (ORDER BY conta_id FOR UPDATE).

  -- SERIALIZABLE (write skew): duas transações leem a mesma soma e gravam linhas diferentes;
  uma delas recebe 40001 serialization_failure e a aplicação repete.
*/
