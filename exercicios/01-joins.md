# 01 · Joins, semi-join e anti-join

**Ideia central:** `JOIN` combina linhas; `EXISTS` / `NOT EXISTS` só *testam* se existe par, sem multiplicar linhas.

| Quero… | Use | Cuidado |
|---|---|---|
| linhas de A que têm par em B | `EXISTS` (semi-join) | `JOIN` + `DISTINCT` funciona, mas multiplica e depois desfaz |
| linhas de A **sem** par em B | `NOT EXISTS` ou `LEFT JOIN … WHERE b.pk IS NULL` | `NOT IN` com `NULL` na subquery devolve **zero linhas** |
| top-1 por grupo | `LATERAL (… ORDER BY … LIMIT 1)` ou `DISTINCT ON` | |

## Exercícios

1. Liste os clientes que **nunca** fizeram pedido.
2. Conte os pedidos cujo `cupom` não aparece entre os cupons de pedidos cancelados. Faça com `NOT IN` e com `NOT EXISTS` e explique por que os números diferem.
3. Liste os produtos que nunca foram vendidos, com o nome da categoria.
4. Clientes que compraram pelo menos um produto de **Livros** ou de uma subcategoria direta dela, sem repetir cliente.
5. Para cada pedido pago, compare o total dos itens com o total pago. Mostre só os divergentes. *(Armadilha: fan-out.)*
6. Pedido mais recente de cada cliente.

<details><summary>Dicas</summary>

- E2: `x NOT IN (1, NULL)` é `x <> 1 AND x <> NULL` → `NULL` → a linha cai fora. Sempre.
- E5: pedido com 2 pagamentos e 3 itens vira 6 linhas no join. Agregue cada lado numa CTE **antes** de juntar.
- E6: `CROSS JOIN LATERAL (SELECT … WHERE p.cliente_id = c.cliente_id ORDER BY criado_em DESC LIMIT 1)`.
</details>

Gabarito: [`gabarito/01_joins.sql`](../gabarito/01_joins.sql)

## Como explicar na entrevista

> "Para 'clientes sem pedido' eu uso `NOT EXISTS`. É um anti-join: o planner para no primeiro match e, diferente do `NOT IN`, não quebra quando a subquery tem `NULL`. Se a coluna da subquery fosse `NOT NULL`, os dois dariam o mesmo resultado, mas eu prefiro o que é correto sempre."

> "Quando junto duas tabelas filhas no mesmo pai, como itens e pagamentos, agrego cada uma antes. Senão o join faz produto cartesiano por pedido e a soma sai inflada. Esse é o bug de relatório mais comum que eu já vi."

**Perguntas típicas:** *Qual a diferença entre `WHERE` e `ON` num `LEFT JOIN`?* Filtro da tabela da direita no `WHERE` transforma o left join em inner, porque as linhas sem par têm `NULL` e falham no filtro. Filtro da direita vai no `ON`.

**No portfólio:** `ledgerline` (FK composta tenant+conta), `outbox-cdc` (reconciliador faz anti-join entre origem e destino).
