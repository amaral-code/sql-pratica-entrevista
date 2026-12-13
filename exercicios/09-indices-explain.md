# 09 · Índices e EXPLAIN

**Ideia central:** índice serve para **não ler** o que não precisa. Leia o plano de baixo para cima e compare `rows` estimado × real e `Buffers`.

| Padrão | Índice |
|---|---|
| `WHERE a = ? ORDER BY b DESC LIMIT n` | `(a, b DESC)`: igualdade primeiro, depois ordem/intervalo |
| consulta só olha uma fatia (`status = 'cancelado'`) | parcial: `… WHERE status = 'cancelado'` |
| consulta só precisa de poucas colunas | covering: `(a) INCLUDE (x)` → Index Only Scan |
| paginação funda | keyset `WHERE (t, id) > (?, ?)` em vez de `OFFSET` |
| tabela enorme, append-only, por tempo | BRIN (minúsculo) |
| `jsonb @>`, busca `ILIKE '%x%'` | GIN (`jsonb_path_ops`, `pg_trgm`) |

## Exercícios (tabela de 500 mil linhas criada no gabarito)

1. Compare `OFFSET 400000 LIMIT 20` com keyset. Quantos buffers cada um lê?
2. Crie o índice certo para "últimos 5 pedidos do cliente 42".
3. Índice parcial para cancelados recentes.
4. Faça `sum(total)` de um cliente sair em **Index Only Scan**. Por que o `VACUUM` importa?
5. Mostre uma consulta não-sargable (função na coluna) e reescreva.
6. Liste tamanho e uso de cada índice. Qual você removeria?

Gabarito: [`gabarito/09_indices_explain.sql`](../gabarito/09_indices_explain.sql)

Resultado real do E1 nesta base: **OFFSET leu 401.555 buffers; keyset leu 23.**

## Como explicar na entrevista

> "Primeiro rodo `EXPLAIN (ANALYZE, BUFFERS)` e comparo linhas estimadas com reais. Erro grande de estimativa é problema de estatística, e índice nenhum resolve. Depois vejo onde está o tempo e quantos buffers cada nó leu."

> "Índice não é de graça: cada um custa espaço e escrita, e tira a chance de HOT update. Eu olho `pg_stat_user_indexes.idx_scan` e removo o que não é usado."

**Pergunta típica:** *Por que o planner ignorou meu índice?* Tabela pequena, filtro pouco seletivo (seq scan é mais barato), função ou cast na coluna, tipo diferente no parâmetro, estatística velha.

**No portfólio:** `pg-perf-lab` (12 casos medidos com antes/depois), `ledgerline` (covering index + poda de partição: p99 de 2,4 ms com 20 M linhas).
