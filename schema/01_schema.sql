-- Base de prática: uma loja online pequena, com os mesmos formatos de dado
-- dos projetos do portfólio (pedidos, pagamentos, eventos, contas, commits).
-- Postgres 14+. Rode: psql -f schema/01_schema.sql -f schema/02_seed.sql
DROP SCHEMA IF EXISTS pratica CASCADE;
CREATE SCHEMA pratica;
SET search_path = pratica;

CREATE TABLE clientes (
    cliente_id   int  PRIMARY KEY,
    nome         text NOT NULL,
    cidade       text NOT NULL,
    uf           char(2) NOT NULL,
    criado_em    date NOT NULL,
    indicado_por int  REFERENCES clientes (cliente_id)  -- quem indicou (árvore p/ CTE recursiva)
);

CREATE TABLE categorias (
    categoria_id int  PRIMARY KEY,
    nome         text NOT NULL,
    pai_id       int  REFERENCES categorias (categoria_id)  -- hierarquia
);

CREATE TABLE produtos (
    produto_id   int     PRIMARY KEY,
    nome         text    NOT NULL,
    categoria_id int     NOT NULL REFERENCES categorias,
    preco        numeric(10,2) NOT NULL CHECK (preco > 0)
);

CREATE TABLE pedidos (
    pedido_id    int  PRIMARY KEY,
    cliente_id   int  NOT NULL REFERENCES clientes,
    criado_em    timestamptz NOT NULL,
    status       text NOT NULL CHECK (status IN ('criado','pago','enviado','entregue','cancelado')),
    cupom        text            -- NULL na maioria: armadilha de NOT IN / COUNT(col)
);

CREATE TABLE itens_pedido (
    pedido_id    int  NOT NULL REFERENCES pedidos,
    produto_id   int  NOT NULL REFERENCES produtos,
    quantidade   int  NOT NULL CHECK (quantidade > 0),
    preco_unit   numeric(10,2) NOT NULL,
    PRIMARY KEY (pedido_id, produto_id)
);

CREATE TABLE pagamentos (
    pagamento_id int  PRIMARY KEY,
    pedido_id    int  NOT NULL REFERENCES pedidos,
    pago_em      timestamptz NOT NULL,
    metodo       text NOT NULL,
    valor        numeric(10,2) NOT NULL
);

-- Eventos de navegação: funil, sessões, deduplicação (há duplicatas de propósito)
CREATE TABLE eventos (
    evento_id    bigint PRIMARY KEY,
    cliente_id   int    NOT NULL REFERENCES clientes,
    ocorrido_em  timestamptz NOT NULL,
    tipo         text   NOT NULL CHECK (tipo IN ('visita','carrinho','checkout','compra'))
);

-- Histórico de preço (SCD tipo 2): uma linha por vigência
CREATE TABLE precos_hist (
    produto_id   int  NOT NULL REFERENCES produtos,
    preco        numeric(10,2) NOT NULL,
    valido_de    date NOT NULL,
    valido_ate   date,           -- NULL = vigente
    PRIMARY KEY (produto_id, valido_de)
);

-- Atividade diária (gaps & islands, streaks, OHLC semanal)
CREATE TABLE commits_dia (
    dia          date PRIMARY KEY,
    commits      int  NOT NULL CHECK (commits >= 0)
);

-- Ledger mínimo (partidas dobradas, saldos, concorrência)
CREATE TABLE contas (
    conta_id     int  PRIMARY KEY,
    nome         text NOT NULL,
    saldo        bigint NOT NULL DEFAULT 0 CHECK (saldo >= 0)   -- centavos
);
CREATE TABLE lancamentos (
    lancamento_id int  NOT NULL,
    conta_id      int  NOT NULL REFERENCES contas,
    valor         bigint NOT NULL,   -- + entra, - sai
    criado_em     timestamptz NOT NULL DEFAULT now()
);
