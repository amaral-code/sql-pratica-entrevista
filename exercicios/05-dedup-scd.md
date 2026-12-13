# 05 · Deduplicação e SCD tipo 2

**Ideia central:** deduplicar = escolher **uma** linha por chave natural com `row_number()` (ou `DISTINCT ON`). SCD2 = guardar histórico com vigência (`valido_de`, `valido_ate`) e juntar por **intervalo**.

## Exercícios

1. Encontre eventos duplicados (mesmo cliente, instante e tipo) e os ids de cada grupo.
2. Gere a versão deduplicada mantendo o menor `evento_id`, de dois jeitos.
3. Apague as duplicatas de verdade (numa transação que você desfaz).
4. Para cada item vendido, traga o preço **vigente na data do pedido**.
5. Escreva os testes de qualidade do SCD2: sem sobreposição e exatamente uma vigência aberta por produto.
6. Aplique um novo preço como SCD2: fecha a vigência atual e abre a nova, atomicamente.

<details><summary>Dicas</summary>

- E3: `DELETE … USING (subquery com row_number) WHERE rn > 1`.
- E4: `ON data >= valido_de AND data <= coalesce(valido_ate, 'infinity')`.
- E6: CTE com `UPDATE … RETURNING` alimentando o `INSERT`: um só comando, uma só transação.
</details>

Gabarito: [`gabarito/05_dedup_scd.sql`](../gabarito/05_dedup_scd.sql)

## Como explicar na entrevista

> "Na camada de staging eu deduplico com `row_number() OVER (PARTITION BY chave_natural ORDER BY carregado_em DESC)` e fico com `rn = 1`. O critério de desempate precisa ser determinístico; senão cada execução escolhe uma linha diferente e o modelo não é idempotente."

> "Num SCD2, o fato guarda a chave da dimensão ou a data do evento, e o join é por intervalo de vigência. Eu testo duas invariantes: nenhum par de vigências se sobrepõe e só uma está aberta por chave. No Postgres dá para garantir a primeira no banco com `EXCLUDE USING gist` (ver tópico 10)."

**No portfólio:** `varejo-warehouse` (snapshots dbt = SCD2 de clientes e produtos; testes de unicidade).
