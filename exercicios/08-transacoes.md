# 08 · Transações, isolamento e concorrência

**Ideia central:** o bug de concorrência mais comum é **ler, calcular na aplicação e gravar** (lost update). Corrige-se com escrita relativa (`saldo = saldo - x`), trava (`FOR UPDATE`) ou `SERIALIZABLE` + retry, e a invariante final fica num `CHECK`.

| Nível (Postgres) | Evita | Não evita |
|---|---|---|
| `READ COMMITTED` (padrão) | leitura suja | lost update em read-modify-write, write skew |
| `REPEATABLE READ` | + leitura não repetível (snapshot fixo); lost update vira erro `40001` | write skew |
| `SERIALIZABLE` (SSI) | + write skew (aborta com `40001`) | nada, mas exige retry |

## Exercícios

1. Transferência atômica de 30,00 de Ana para Bia, travando as duas contas em ordem.
2. Tente deixar uma conta negativa e mostre o `CHECK` barrando.
3. Invariante: todo `lancamento_id` soma zero.
4. Saldo materializado bate com a soma dos lançamentos?
5. Fila com vários workers: cada um pega itens diferentes sem esperar (`SKIP LOCKED`).
6. **Em duas sessões psql:** reproduza um lost update, um deadlock e corrija os dois (roteiro no fim do gabarito).

Gabarito: [`gabarito/08_transacoes.sql`](../gabarito/08_transacoes.sql)

## Como explicar na entrevista

> "No ledger eu travo as linhas de saldo com `SELECT … FOR UPDATE ORDER BY account_id`. A ordem fixa elimina deadlock, porque duas transferências cruzadas pedem os locks na mesma sequência. Quem chega depois espera em vez de abortar. E o que garante o saldo não negativo não é o lock, é um `CHECK` na tabela. O lock só serializa."

> "Eu consideraria `SERIALIZABLE` quando a invariante envolve várias linhas que ninguém trava, tipo 'pelo menos um médico de plantão'. O custo é a taxa de abort sob contenção, então a aplicação precisa de retry com backoff para `40001` e `40P01`."

**No portfólio:** `ledgerline` (ADR 0003, teste de concorrência com 50 workers), `outbox-cdc` (publicador com `SKIP LOCKED`).
