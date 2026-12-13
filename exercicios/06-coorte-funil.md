# 06 · Coorte, retenção, funil e RFM

**Ideia central:** coorte = agrupar usuários pelo **momento da primeira ação** e acompanhar o comportamento nos períodos seguintes. Funil = quantos chegam a cada etapa (com ou sem exigir ordem).

## Exercícios

1. Matriz de retenção: coorte (mês da 1ª compra) × meses depois × % retido.
2. Funil "solto": quantos clientes tiveram visita, carrinho, checkout e compra.
3. Funil **ordenado**: cada etapa só conta se aconteceu depois da anterior.
4. Segmentação RFM (recência, frequência, valor) em quintis.

<details><summary>Dicas</summary>

- E1: coorte = `min(mes)` por cliente; `mes_n` = diferença em meses (`age()`). % = ativos / ativos no mês 0 (`max(...) OVER (PARTITION BY coorte)`).
- E2: `bool_or(tipo = 'x')` por cliente, depois `count(*) FILTER`.
- E3: o tempo da etapa N é o `min(ocorrido_em)` da etapa N **depois** do tempo da etapa N-1.
</details>

Gabarito: [`gabarito/06_coorte_funil.sql`](../gabarito/06_coorte_funil.sql)

## Como explicar na entrevista

> "Primeiro defino a coorte com a primeira compra por cliente, depois junto de volta com todas as compras e calculo a distância em meses. O denominador é o tamanho da coorte no mês zero, que pego com uma janela por coorte."

> "O funil solto superestima a conversão porque conta quem comprou sem passar pelo checkout naquele fluxo. O funil ordenado é mais honesto, e a diferença entre os dois já é um achado."

**No portfólio:** `varejo-warehouse` (mart de clientes), projetos Kaggle (Olist e Online Retail: coorte e RFM).
