SET search_path = pratica;
-- Modelagem com o banco protegendo a regra (não a aplicação). Tudo numa transação desfeita no fim.
BEGIN;

-- E1. Dinheiro em centavos (bigint), nunca float. Por quê:
SELECT 0.1::float8 + 0.2::float8 = 0.3::float8 AS float_igual,      -- false
       0.1::numeric + 0.2::numeric = 0.3::numeric AS numeric_igual, -- true
       10 + 20 = 30 AS centavos_igual;                               -- true e mais rápido

-- E2. CHECK, UNIQUE parcial e FK composta (o filho só aponta para pai do MESMO tenant)
CREATE TABLE t_contas (
    tenant_id int  NOT NULL,
    conta_id  int  NOT NULL,
    codigo    text NOT NULL CHECK (codigo ~ '^[a-z0-9:_-]+$'),
    ativa     boolean NOT NULL DEFAULT true,
    PRIMARY KEY (tenant_id, conta_id)
);
-- código único só entre contas ativas (pode reutilizar código de conta encerrada)
CREATE UNIQUE INDEX t_contas_codigo_ativo ON t_contas (tenant_id, codigo) WHERE ativa;

CREATE TABLE t_movimentos (
    tenant_id int    NOT NULL,
    conta_id  int    NOT NULL,
    valor     bigint NOT NULL CHECK (valor <> 0),
    FOREIGN KEY (tenant_id, conta_id) REFERENCES t_contas (tenant_id, conta_id)
);

INSERT INTO t_contas VALUES (1, 10, 'caixa'), (2, 20, 'caixa');
INSERT INTO t_movimentos VALUES (1, 10, 500);
SAVEPOINT s;
DO $$ BEGIN
    INSERT INTO pratica.t_movimentos VALUES (1, 20, 500);   -- conta 20 é do tenant 2
EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'FK composta barrou cruzamento de tenant'; END $$;

-- E3. Exclusion constraint: duas vigências do mesmo produto não podem se sobrepor
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE TABLE t_vigencias (
    produto_id int NOT NULL,
    vigencia   daterange NOT NULL,
    preco      numeric(10,2) NOT NULL,
    EXCLUDE USING gist (produto_id WITH =, vigencia WITH &&)
);
INSERT INTO t_vigencias VALUES (1, '[2025-01-01,2025-05-01)', 10), (1, '[2025-05-01,)', 12);
DO $$ BEGIN
    INSERT INTO pratica.t_vigencias VALUES (1, '[2025-04-01,2025-06-01)', 11);
EXCEPTION WHEN exclusion_violation THEN RAISE NOTICE 'sobreposição de vigência barrada'; END $$;

-- E4. Constraint trigger DEFERRED: lançamento só fecha se somar zero, checado no COMMIT
CREATE TABLE t_linhas (lancamento_id int NOT NULL, valor bigint NOT NULL);
CREATE FUNCTION pratica.t_confere_soma() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF (SELECT sum(valor) FROM pratica.t_linhas WHERE lancamento_id = NEW.lancamento_id) <> 0 THEN
        RAISE EXCEPTION 'lançamento % não soma zero', NEW.lancamento_id USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER t_soma_zero AFTER INSERT ON t_linhas
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION pratica.t_confere_soma();

INSERT INTO t_linhas VALUES (1, 100);     -- ainda desbalanceado: ok, a checagem é no fim
INSERT INTO t_linhas VALUES (1, -100);
SET CONSTRAINTS t_soma_zero IMMEDIATE;    -- força a checagem agora: passa
SAVEPOINT s2;
DO $$ BEGIN
    INSERT INTO pratica.t_linhas VALUES (2, 50);
EXCEPTION WHEN check_violation THEN RAISE NOTICE 'lançamento desbalanceado barrado'; END $$;

-- E5. Append-only: proibir UPDATE/DELETE numa tabela de fatos
CREATE FUNCTION pratica.t_proibe() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION '% proibido em %: tabela append-only', TG_OP, TG_TABLE_NAME; END $$;
CREATE TRIGGER t_movimentos_append_only BEFORE UPDATE OR DELETE ON t_movimentos
    FOR EACH ROW EXECUTE FUNCTION pratica.t_proibe();
DO $$ BEGIN
    UPDATE pratica.t_movimentos SET valor = 1;
EXCEPTION WHEN raise_exception THEN RAISE NOTICE 'update barrado: %', SQLERRM; END $$;

ROLLBACK;
