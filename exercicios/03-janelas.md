# 03 · Funções de janela

**Ideia central:** a janela calcula **sobre um conjunto de linhas relacionadas sem colapsá-las** (diferente do `GROUP BY`). `PARTITION BY` = grupos; `ORDER BY` = ordem dentro do grupo; frame (`ROWS`/`RANGE`) = quais linhas entram no cálculo.

| Função | Para quê |
|---|---|
| `row_number()` | top-N por grupo, deduplicação (sempre único) |
| `rank()` / `dense_rank()` | ranking com empate (pula / não pula posição) |
| `lag()` / `lead()` | comparar com a linha anterior / seguinte |
| `sum() OVER (ORDER BY …)` | acumulado (saldo corrente) |
| `avg() OVER (… RANGE '6 days' PRECEDING)` | média móvel por tempo |
| `ntile(n)` | quartis, decis, segmentação |

## Exercícios

1. Top 3 produtos por receita **em cada categoria**. Qual a diferença se usar `rank()`?
2. Receita mensal, variação absoluta e % vs mês anterior, e acumulado no ano.
3. Média móvel de 7 dias de commits. Por que `RANGE` e não `ROWS`?
4. % de cada produto na receita da sua categoria.
5. Intervalo médio entre pedidos consecutivos de cada cliente.
6. Divida os clientes em quartis de gasto e mostre min/max/média de cada quartil.

<details><summary>Dicas</summary>

- E1: filtrar o resultado da janela exige subquery/CTE, porque a janela é calculada **depois** do `WHERE`.
- E3: `ROWS 6 PRECEDING` = 6 *linhas*; se faltar um dia, pega 8 dias. `RANGE interval '6 days' PRECEDING` = 7 dias de calendário.
- E4: `sum(sum(x)) OVER (PARTITION BY categoria)`: agregado dentro de janela.
</details>

Gabarito: [`gabarito/03_janelas.sql`](../gabarito/03_janelas.sql)

## Como explicar na entrevista

> "Ordem lógica: `FROM` → `WHERE` → `GROUP BY` → `HAVING` → **janela** → `SELECT` → `ORDER BY` → `LIMIT`. Por isso não dá para filtrar `row_number()` no `WHERE`; eu envolvo numa CTE."

> "O frame padrão com `ORDER BY` é `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`. Com empates no `ORDER BY` isso soma as linhas empatadas juntas. Para saldo corrente linha a linha eu declaro `ROWS UNBOUNDED PRECEDING` e desempato por id."

**No portfólio:** `ledgerline` (`account_statement`: saldo corrente com `sum() OVER`), `commit-metrics` (médias móveis, ranking de repositórios).
