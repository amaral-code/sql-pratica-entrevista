# 10 · Modelagem e constraints: o banco protege a regra

**Ideia central:** regra que importa vai **no banco** (`CHECK`, `UNIQUE`, `FK`, `EXCLUDE`, trigger), porque todo cliente passa por ali: API, job, psql de madrugada.

## Exercícios

1. Prove por que dinheiro não pode ser `float`.
2. FK composta `(tenant_id, conta_id)`: impeça um movimento de apontar para conta de outro tenant. Índice único **parcial** para código único só entre contas ativas.
3. `EXCLUDE USING gist`: duas vigências do mesmo produto não podem se sobrepor.
4. Constraint trigger **deferido**: o lançamento só é aceito se somar zero no `COMMIT`.
5. Tabela append-only: `UPDATE` e `DELETE` proibidos.

Gabarito: [`gabarito/10_modelagem.sql`](../gabarito/10_modelagem.sql)

## Como explicar na entrevista

> "Dinheiro eu guardo em `bigint` de centavos com a moeda ao lado. `float` não representa 0,1 exatamente, e `numeric` funciona mas é mais lento e convida a arredondamento escondido."

> "Num lançamento de partidas dobradas as linhas são inseridas uma a uma, então no meio da transação a soma não é zero. Por isso a checagem é um constraint trigger `DEFERRABLE INITIALLY DEFERRED`: roda no `COMMIT`, uma vez, e vale para qualquer caminho de escrita."

**Normalização em uma frase:** 3FN = cada fato num lugar só. Desnormalize com motivo (leitura quente, histórico imutável, como o preço no item do pedido) e diga qual mecanismo mantém a cópia consistente.

**No portfólio:** `ledgerline` (todas essas, com testes pgTAP).
