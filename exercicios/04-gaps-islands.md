# 04 · Gaps & islands, streaks e sessionização

**Ideia central:** numa sequência consecutiva, `valor - row_number()` é **constante**. Essa diferença vira a chave do grupo (a "ilha").

```
dia         rn   dia - rn
2025-01-03   1   2025-01-02   ┐ ilha A
2025-01-04   2   2025-01-02   ┘
2025-01-07   3   2025-01-04   ┐ ilha B
2025-01-08   4   2025-01-04   ┘
```

## Exercícios

1. Liste as sequências de dias com commit (início, fim, tamanho), maiores primeiro.
2. Maior streak e streak atual.
3. Buracos de 3+ dias sem commit.
4. Sessionize os eventos: nova sessão quando o cliente fica 30+ minutos parado. Quantos eventos por sessão, e a sessão converteu?
5. Períodos de 4+ dias seguidos em que o volume ficou "alto" (≥ 8) ou "baixo".

<details><summary>Dicas</summary>

- E3: `lead(dia) OVER (ORDER BY dia)` entre os dias **ativos**; buraco = `proximo - dia - 1`.
- E4: dois passos. (1) `CASE WHEN ocorrido_em - lag(ocorrido_em) > '30 min' THEN 1 ELSE 0 END` marca o início; (2) `sum(marca) OVER (PARTITION BY cliente ORDER BY ocorrido_em)` numera as sessões.
- E5: diferença de dois `row_number()`: um geral e um particionado pelo estado.
</details>

Gabarito: [`gabarito/04_gaps_islands.sql`](../gabarito/04_gaps_islands.sql)

## Como explicar na entrevista

> "É o problema clássico de gaps and islands. Eu numero as linhas com `row_number()` e subtraio do dia: dentro de uma sequência sem buraco as duas crescem juntas, então a diferença fica constante e vira a chave do `GROUP BY`. É uma passada com ordenação, O(n log n), sem self-join."

> "Sessionização é o mesmo padrão com flag: marco 1 onde o intervalo passa do limite e a soma acumulada da flag vira o id da sessão."

**No portfólio:** `commit-metrics` (streaks e heatmap de 52 semanas).
