# 11 · UPSERT, MERGE, idempotência, outbox e carga incremental

**Ideia central:** em sistema distribuído tudo é reenviado. Toda escrita precisa ser **idempotente**: rodar duas vezes dá o mesmo resultado que rodar uma.

## Exercícios

1. Consolide pedidos por dia com `INSERT … ON CONFLICT DO UPDATE`, reprocessando sem duplicar e sem reescrever linha igual.
2. Idempotency key: mesma chave + mesmo payload devolve o resultado original; payload diferente dá erro.
3. `MERGE`: insere novos, atualiza existentes e apaga removidos a partir de uma carga.
4. Transactional outbox: grave a mudança de status e o evento **na mesma transação**; leia o outbox em lote com `SKIP LOCKED`.
5. Carga incremental com marca d'água e janela de reprocessamento (lookback) de 3 dias.

Gabarito: [`gabarito/11_upsert_idempotencia.sql`](../gabarito/11_upsert_idempotencia.sql)

## Como explicar na entrevista

> "O problema do dual write é gravar no banco e publicar no Kafka em dois passos: um deles falha e os dois sistemas divergem. Com outbox eu gravo o evento numa tabela na mesma transação do dado, e um publicador, ou o CDC lendo o WAL, entrega com *at-least-once*. O consumidor deduplica pelo id do evento, então o efeito fica *exactly-once*."

> "No incremental eu não confio só no `max(updated_at)`: dado atrasado chega depois. Reprocesso uma janela (lookback de 3 dias) com `MERGE`/upsert, que é idempotente, então repetir não duplica."

**No portfólio:** `ledgerline` (idempotency_keys com hash), `outbox-cdc`, `varejo-warehouse` (fato incremental com lookback).
