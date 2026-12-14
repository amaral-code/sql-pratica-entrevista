# SQL para entrevista sênior: prática sem IA

Doze tópicos, os padrões que aparecem em entrevistas de engenharia e análise de dados e nos meus projetos
([ledgerline](https://github.com/amaral-code/ledgerline), [portfolio-sql-kaggle](https://github.com/amaral-code/portfolio-sql-kaggle) e os próximos). Cada tópico tem
enunciado, dicas escondidas, gabarito que **roda de verdade** (CI) e um roteiro de como explicar em voz alta.

## Como usar

```bash
docker compose up -d --wait                  # ou qualquer Postgres 14+
psql postgres://postgres:postgres@localhost:5432/postgres \
     -f schema/01_schema.sql -f schema/02_seed.sql
```

A base `pratica` é uma loja online pequena (300 clientes, 3.000 pedidos, 4.858 eventos de navegação, um ledger de 3 contas)
gerada com `setseed`: **todo mundo obtém os mesmos números**. Ela tem sujeira de propósito: clientes que
nunca compram, produtos que nunca vendem, pagamentos a menor, eventos duplicados e cupons `NULL`.

**Regra:** escreva a sua solução antes de abrir as dicas, e confira **sem abrir o gabarito**:

```bash
python3 scripts/conferir.py 03 1 minha_resposta.sql     # tópico 03, exercício E1
✗ 03 E1: resultado diferente           # esqueci o DESC: peguei os 3 MENOS vendidos
  linhas:  você    24   esperado    24
  colunas: você     4   esperado     4
  20 linha(s) suas não estão no esperado; faltam 20 linha(s) esperadas
  dicas: confira filtros (cancelados?), NULL, arredondamento e a ordem das colunas
```

O conferidor roda a sua query e a do gabarito e compara os resultados (ordem das linhas ignorada).
Ele diz quantas linhas faltam ou sobram, mas não mostra a resposta. 41 exercícios são conferíveis assim. Os de
transação, `EXPLAIN` e escrita (08–11 e alguns outros) você confere lendo o gabarito.
`./scripts/rodar_gabarito.sh` recria a base e roda todas as respostas.

## Tópicos

| # | Tópico | Padrões | Onde uso no portfólio |
|---|---|---|---|
| 01 | [Joins](exercicios/01-joins.md) | semi/anti-join, `NOT IN` com `NULL`, fan-out, `LATERAL` | outbox-cdc |
| 02 | [Agregação](exercicios/02-agregacao.md) | `FILTER`, `HAVING`, `ROLLUP`, percentis | varejo-warehouse |
| 03 | [Janelas](exercicios/03-janelas.md) | top-N por grupo, `LAG`, acumulado, `ROWS` × `RANGE`, `NTILE` | ledgerline, commit-metrics |
| 04 | [Gaps & islands](exercicios/04-gaps-islands.md) | streaks, buracos, sessionização | commit-metrics |
| 05 | [Dedup e SCD2](exercicios/05-dedup-scd.md) | `row_number` = 1, `DISTINCT ON`, join por vigência | varejo-warehouse |
| 06 | [Coorte e funil](exercicios/06-coorte-funil.md) | retenção, funil ordenado, RFM | projetos Kaggle |
| 07 | [Recursivo](exercicios/07-recursivo.md) | hierarquia, grafo, `CYCLE` | — |
| 08 | [Transações](exercicios/08-transacoes.md) | lost update, deadlock, `FOR UPDATE`, `SKIP LOCKED` | ledgerline |
| 09 | [Índices e EXPLAIN](exercicios/09-indices-explain.md) | keyset, composto, parcial, covering, sargable | pg-perf-lab |
| 10 | [Modelagem](exercicios/10-modelagem.md) | centavos, FK composta, `EXCLUDE`, trigger deferido | ledgerline |
| 11 | [Idempotência](exercicios/11-upsert-idempotencia.md) | upsert, `MERGE`, idempotency key, outbox, incremental | outbox-cdc, varejo-warehouse |
| 12 | [Datas e séries](exercicios/12-datas-series.md) | calendário, fuso, OHLC, heatmap | commit-metrics |

Mais: [perguntas conceituais com resposta curta](ENTREVISTA.md) (MVCC, isolamento, particionamento, migração sem downtime…).

## Plano de 4 semanas (≈ 1 h por dia)

| Semana | Aqui | Fora daqui |
|---|---|---|
| 1 | 01, 02, 03 | SQLBolt inteiro; pgexercises "Joins" e "Aggregates" |
| 2 | 04, 05, 06 | DataLemur free (fáceis e médias); LeetCode SQL 50 |
| 3 | 07, 08, 10 | pgexercises "Recursive"; reproduzir lost update e deadlock em 2 terminais |
| 4 | 09, 11, 12 + [ENTREVISTA.md](ENTREVISTA.md) | StrataScratch/LeetCode médias e difíceis **cronometradas** (20 min cada) |

Teste final: refaça um tópico inteiro do zero, sem consulta, explicando em voz alta como se fosse para o entrevistador.

## Onde praticar

Poucos, e na ordem em que vale a pena.

| Site | Para quê | Preço |
|---|---|---|
| [SQLBolt](https://sqlbolt.com) | do zero ao join, interativo no navegador | grátis |
| [PostgreSQL Exercises](https://pgexercises.com) | Postgres de verdade: joins, agregação, janelas, recursivo | grátis |
| [DataLemur](https://datalemur.com) | perguntas reais de empresas (análise/dados), com solução | grátis + Premium ~US$ 15/mês ou US$ 60/ano |
| [LeetCode Database](https://leetcode.com/studyplan/top-sql-50/) | "SQL 50" e perguntas por empresa | grátis (SQL 50) + Premium ~US$ 35/mês ou US$ 159/ano |
| [StrataScratch](https://www.stratascratch.com) | muitas perguntas de entrevista de dados, por empresa | grátis (parcial) + Premium ~US$ 19–24/mês |
| [HackerRank SQL](https://www.hackerrank.com/domains/sql) | volume de exercícios fáceis/médios e certificado | grátis |

Preços consultados em dez/2026; confira no site antes de assinar. Para entrevista, **o grátis basta**: SQLBolt +
pgexercises + DataLemur free + LeetCode SQL 50. Assine um Premium só no último mês, se a vaga for de uma
empresa específica com perguntas catalogadas lá.

## Estrutura

```
schema/      base de prática (DDL + seed determinístico)
exercicios/  enunciados, dicas e roteiro de explicação
gabarito/    respostas executáveis (o CI roda todas)
scripts/     rodar_gabarito.sh
```
