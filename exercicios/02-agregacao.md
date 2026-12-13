# 02 · Agregação: GROUP BY, HAVING, FILTER, ROLLUP, percentis

**Ideia central:** `WHERE` filtra linhas **antes** de agrupar; `HAVING` filtra **grupos** depois. `FILTER (WHERE …)` faz várias contagens condicionais numa passada só.

## Exercícios

1. Receita, nº de pedidos e ticket médio por mês, sem cancelados.
2. Mostre a diferença entre `count(*)`, `count(cupom)` e `count(DISTINCT cupom)`.
3. Por UF: pedidos entregues, cancelados e % de cancelamento, em colunas (pivot).
4. Clientes com 15+ pedidos e **nenhum** cancelado.
5. Pedidos por UF e cidade com subtotal por UF e total geral.
6. Mediana, p90 e média do valor do pedido. Por que a média engana?

<details><summary>Dicas</summary>

- E1: `count(DISTINCT pedido_id)` porque o join com itens repete o pedido.
- E4: `bool_and(status <> 'cancelado')` no `HAVING`.
- E5: `GROUP BY ROLLUP (uf, cidade)`; as linhas de subtotal têm `NULL` nas colunas "enroladas". Para diferenciar `NULL` real de subtotal, use `GROUPING(uf)`.
- E6: `percentile_cont(0.5) WITHIN GROUP (ORDER BY total)`.
</details>

Gabarito: [`gabarito/02_agregacao.sql`](../gabarito/02_agregacao.sql)

## Como explicar na entrevista

> "Para pivotar status em colunas eu uso `count(*) FILTER (WHERE status = 'x')`. É uma passada só na tabela e fica mais legível que `sum(CASE WHEN …)`. Em bancos sem `FILTER` o `CASE` é o equivalente."

> "Em métricas de valor eu reporto mediana e p90 junto da média: poucos pedidos enormes puxam a média para cima, e a mediana mostra o pedido típico."

**Pergunta típica:** *Por que `SELECT cliente_id, nome, count(*) … GROUP BY cliente_id` funciona no Postgres?* Porque `cliente_id` é PK: o Postgres sabe que `nome` é funcionalmente dependente. Em outros bancos dá erro.

**No portfólio:** `varejo-warehouse` (marts por mês e UF), `commit-metrics` (totais e percentis).
