# 07 · CTE recursiva: hierarquias, grafos e séries

**Ideia central:** `WITH RECURSIVE` = parte âncora `UNION ALL` parte recursiva que referencia a própria CTE. Roda até a parte recursiva não devolver linha nova.

## Exercícios

1. Árvore de categorias com nível e caminho (`Eletrônicos > Acessórios > Capas`).
2. Receita por categoria **raiz**, somando todas as subcategorias.
3. Rede de indicações do cliente 1: quantos indicados por profundidade.
4. Crie um ciclo de indicação (numa transação) e detecte com a cláusula `CYCLE`.
5. Gere 7 dias seguidos **sem** `generate_series`.

<details><summary>Dicas</summary>

- E2: propague a `raiz_id` da âncora para os filhos e junte os produtos nessa CTE.
- E3: sempre ponha um limite de profundidade em dado que pode ter ciclo.
- E4: `) CYCLE cliente_id SET tem_ciclo USING caminho` logo depois da CTE (PG 14+). Antes do 14: carregue um `array` de visitados e pare com `NOT x = ANY(visitados)`.
</details>

Gabarito: [`gabarito/07_recursivo.sql`](../gabarito/07_recursivo.sql)

## Como explicar na entrevista

> "A âncora pega as raízes, a parte recursiva junta os filhos de quem já está no resultado. O Postgres executa como um loop com tabela de trabalho, e só as linhas novas de cada iteração entram na próxima. Com `UNION ALL` e dados com ciclo isso não termina, então eu uso `CYCLE` ou um array de visitados, e um limite de profundidade como cinto de segurança."

**Pergunta típica:** *Quando trocar a recursiva por outra modelagem?* Árvore grande e muito lida: *closure table* (todos os pares ancestral-descendente) ou `ltree`. A leitura fica O(1) join, e a escrita paga o custo.
