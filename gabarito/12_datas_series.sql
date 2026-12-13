SET search_path = pratica;

-- E1. Calendário completo: dias SEM pedido também aparecem (generate_series + LEFT JOIN)
SELECT d::date AS dia, count(p.pedido_id) AS pedidos
FROM generate_series(date '2025-03-01', date '2025-03-31', interval '1 day') d
LEFT JOIN pedidos p ON p.criado_em >= d AND p.criado_em < d + interval '1 day'
GROUP BY 1
ORDER BY 1
LIMIT 10;

-- E2. Fuso horário: "dia" depende do fuso. Pedidos por dia em São Paulo x em UTC
SELECT (criado_em AT TIME ZONE 'America/Sao_Paulo')::date AS dia_sp, count(*)
FROM pedidos GROUP BY 1 ORDER BY 1 LIMIT 3;
SELECT (criado_em AT TIME ZONE 'UTC')::date AS dia_utc, count(*)
FROM pedidos GROUP BY 1 ORDER BY 1 LIMIT 3;

-- E3. OHLC semanal dos commits: abertura, máxima, mínima e fechamento da semana
SELECT date_trunc('week', dia)::date AS semana,
       (array_agg(commits ORDER BY dia))[1]      AS abertura,
       max(commits)                              AS maxima,
       min(commits)                              AS minima,
       (array_agg(commits ORDER BY dia DESC))[1] AS fechamento,
       sum(commits)                              AS volume
FROM commits_dia
GROUP BY 1
ORDER BY 1
LIMIT 8;

-- E4. Heatmap: semana do ano x dia da semana (formato do gráfico de contribuições)
SELECT extract(week FROM dia)::int AS semana,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 1) AS seg,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 2) AS ter,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 3) AS qua,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 4) AS qui,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 5) AS sex,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 6) AS sab,
       sum(commits) FILTER (WHERE extract(isodow FROM dia) = 7) AS dom
FROM commits_dia
GROUP BY 1 ORDER BY 1 LIMIT 6;

-- E5. Mesmo período do ano anterior (YoY) e dia útil: últimos 7 dias úteis do ano
SELECT dia, commits
FROM commits_dia
WHERE extract(isodow FROM dia) < 6
ORDER BY dia DESC
LIMIT 7;

-- E6. Tempo até pagar: mediana por método, em horas
SELECT pg.metodo,
       round(extract(epoch FROM percentile_cont(0.5) WITHIN GROUP (ORDER BY pg.pago_em - p.criado_em)) / 3600, 1) AS mediana_horas
FROM pagamentos pg JOIN pedidos p USING (pedido_id)
GROUP BY 1 ORDER BY 2;
