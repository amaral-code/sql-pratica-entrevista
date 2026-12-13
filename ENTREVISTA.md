# Perguntas conceituais de entrevista sênior (com a resposta curta)

Responda em voz alta **antes** de abrir a resposta. Se não sair em 1 minuto, volte ao tópico.

<details><summary><b>1. Qual a ordem lógica de execução de um SELECT?</b></summary>

`FROM/JOIN` → `WHERE` → `GROUP BY` → `HAVING` → janelas → `SELECT` → `DISTINCT` → `ORDER BY` → `LIMIT`.
Consequências: alias do `SELECT` não existe no `WHERE`; filtro em resultado de janela precisa de subquery.
</details>

<details><summary><b>2. WHERE x HAVING?</b></summary>

`WHERE` filtra linhas antes da agregação (e pode usar índice); `HAVING` filtra grupos depois. Condição que não depende de agregado vai no `WHERE`.
</details>

<details><summary><b>3. Como funciona um índice B-tree e quando ele NÃO ajuda?</b></summary>

Árvore balanceada ordenada pela(s) chave(s): busca, intervalo e ordenação em O(log n). Não ajuda com filtro pouco seletivo (o planner prefere seq scan), função ou cast na coluna, `LIKE '%x'`, coluna que não é prefixo do índice composto, tabela pequena.
</details>

<details><summary><b>4. O que é MVCC e por que existe VACUUM?</b></summary>

Cada `UPDATE` cria uma nova versão da linha; leitores veem o snapshot da transação sem bloquear escritores. Versões mortas ficam na tabela até o `VACUUM` liberar o espaço. Ele também atualiza o visibility map (Index Only Scan depende disso) e congela xids para evitar wraparound. Transação longa aberta impede a limpeza (bloat).
</details>

<details><summary><b>5. Níveis de isolamento no Postgres?</b></summary>

`READ COMMITTED` (padrão; cada comando vê o que já commitou), `REPEATABLE READ` (snapshot da transação; conflito de escrita gera `40001`), `SERIALIZABLE` (SSI: detecta write skew e aborta com `40001`). `READ UNCOMMITTED` se comporta como `READ COMMITTED`. Ver tópico 08.
</details>

<details><summary><b>6. CTE é materializada?</b></summary>

No Postgres 12+ uma CTE não recursiva, referenciada uma vez e sem efeitos colaterais, é *inlined* (o planner otimiza junto). `MATERIALIZED` força virar uma barreira de otimização; `NOT MATERIALIZED` força o inline. Antes do 12 sempre materializava.
</details>

<details><summary><b>7. OLTP x OLAP; star schema; fato x dimensão?</b></summary>

OLTP: muitas transações pequenas, normalizado, por linha (Postgres). OLAP: varreduras grandes, colunar, desnormalizado (DuckDB, BigQuery). Star schema: fato com métricas e chaves no grão definido (1 linha por item de pedido), dimensões descritivas (cliente, produto, data). A primeira pergunta de modelagem é sempre: **qual é o grão?**
</details>

<details><summary><b>8. Particionamento: quando e por quê?</b></summary>

Tabela grande com filtro natural (tempo, tenant): poda de partição lê só o necessário, e manutenção/expurgo vira `DROP`/`DETACH PARTITION` em vez de `DELETE` gigante. Não acelera consulta que não filtra pela chave de partição. A PK e os índices únicos precisam incluir a chave de partição.
</details>

<details><summary><b>9. Como você investiga uma query lenta em produção?</b></summary>

`pg_stat_statements` (top por tempo total, não só médio) → `EXPLAIN (ANALYZE, BUFFERS)` com parâmetros reais → estimado × real (estatísticas? `ANALYZE`, estatística estendida) → onde estão tempo e buffers → índice/reescrita → medir de novo e registrar antes/depois. Olhar também locks (`pg_locks`, `pg_stat_activity.wait_event`).
</details>

<details><summary><b>10. Como garantir que um pagamento não é processado duas vezes?</b></summary>

Idempotency key única por requisição, gravada na mesma transação do efeito (`INSERT … ON CONFLICT DO NOTHING`), com hash do payload para detectar reuso indevido. Retry devolve o resultado original. Ver tópico 11 e o `ledgerline`.
</details>

<details><summary><b>11. DELETE x TRUNCATE x DROP?</b></summary>

`DELETE`: linha a linha, com `WHERE`, dispara triggers, gera versões mortas. `TRUNCATE`: esvazia a tabela inteira, rápido, trava a tabela inteira (`ACCESS EXCLUSIVE`), é transacional no Postgres. `DROP`: remove a tabela.
</details>

<details><summary><b>12. Como fazer uma migração sem downtime numa tabela grande?</b></summary>

Coluna nova nullable (ou com default constante, que no PG 11+ é instantâneo) → backfill em lotes → `NOT NULL` via `CHECK … NOT VALID` + `VALIDATE` → índice com `CREATE INDEX CONCURRENTLY` → código passa a usar → remove o antigo depois. `lock_timeout` curto para não enfileirar atrás de lock.
</details>
