# 12 · Datas, fusos e séries temporais

**Ideia central:** relatório por dia precisa de **calendário** (dias sem evento também aparecem) e de **fuso definido** ("dia" em São Paulo ≠ dia em UTC). Guarde `timestamptz` e converta só na borda.

## Exercícios

1. Pedidos por dia de março, incluindo dias com zero pedidos.
2. Mesmo relatório por dia em São Paulo e em UTC. Por que os números mudam?
3. OHLC semanal de commits: abertura, máxima, mínima, fechamento e volume.
4. Heatmap semana × dia da semana (o gráfico de contribuições do GitHub).
5. Últimos 7 dias úteis.
6. Mediana do tempo entre pedido e pagamento, por método, em horas.

<details><summary>Dicas</summary>

- E1: `generate_series(…, interval '1 day') d LEFT JOIN pedidos ON criado_em >= d AND criado_em < d + 1 dia`. Intervalo meio-aberto `[início, fim)` sempre.
- E3: abertura = `(array_agg(x ORDER BY dia))[1]`; fechamento = o mesmo com `DESC`.
- E4: `sum(x) FILTER (WHERE extract(isodow FROM dia) = 1)` para cada dia.
</details>

Gabarito: [`gabarito/12_datas_series.sql`](../gabarito/12_datas_series.sql)

## Como explicar na entrevista

> "Filtro de período eu sempre escrevo como intervalo meio-aberto, `>= início AND < fim`. Funciona para qualquer granularidade, não perde o último segundo do dia e usa índice. `BETWEEN` com timestamp e `date(coluna) = x` são as duas armadilhas."

**No portfólio:** `commit-metrics` (OHLC semanal, heatmap de 52 semanas, streaks).
