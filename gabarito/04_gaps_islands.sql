SET search_path = pratica;

-- E1. Sequências (streaks) de dias com commit: início, fim, tamanho.
-- Truque: em uma sequência de dias consecutivos, dia - row_number() é constante.
WITH ativos AS (
    SELECT dia, dia - (row_number() OVER (ORDER BY dia))::int AS grupo
    FROM commits_dia
    WHERE commits > 0
)
SELECT min(dia) AS inicio, max(dia) AS fim, count(*) AS dias
FROM ativos
GROUP BY grupo
ORDER BY dias DESC, inicio
LIMIT 5;

-- E2. Maior streak e streak atual (terminando no último dia da série)
WITH ativos AS (
    SELECT dia, dia - (row_number() OVER (ORDER BY dia))::int AS grupo
    FROM commits_dia WHERE commits > 0
), ilhas AS (
    SELECT min(dia) AS inicio, max(dia) AS fim, count(*) AS dias FROM ativos GROUP BY grupo
)
SELECT (SELECT max(dias) FROM ilhas) AS maior_streak,
       coalesce((SELECT dias FROM ilhas WHERE fim = (SELECT max(dia) FROM commits_dia)), 0) AS streak_atual;

-- E3. Buracos: períodos de 3+ dias seguidos sem commit (LEAD entre dias ativos)
SELECT dia + 1 AS buraco_de, proximo - 1 AS buraco_ate, proximo - dia - 1 AS dias_sem_commit
FROM (SELECT dia, lead(dia) OVER (ORDER BY dia) AS proximo FROM commits_dia WHERE commits > 0) x
WHERE proximo - dia - 1 >= 3
ORDER BY dias_sem_commit DESC;

-- E4. Sessionização: nova sessão quando o cliente fica 30+ min sem evento.
-- Passo 1: marca início de sessão; passo 2: soma acumulada da marca = id da sessão.
WITH marcados AS (
    SELECT cliente_id, ocorrido_em, tipo,
           CASE WHEN ocorrido_em - lag(ocorrido_em) OVER w > interval '30 minutes'
                  OR lag(ocorrido_em) OVER w IS NULL THEN 1 ELSE 0 END AS nova
    FROM eventos
    WINDOW w AS (PARTITION BY cliente_id ORDER BY ocorrido_em)
), sessoes AS (
    SELECT *, sum(nova) OVER (PARTITION BY cliente_id ORDER BY ocorrido_em) AS sessao
    FROM marcados
)
SELECT cliente_id, sessao, min(ocorrido_em) AS inicio, count(*) AS eventos,
       bool_or(tipo = 'compra') AS converteu
FROM sessoes
GROUP BY cliente_id, sessao
ORDER BY eventos DESC
LIMIT 10;

-- E5. Mudança de estado: períodos em que o volume diário ficou "alto" (>= 8) ou "baixo"
WITH c AS (
    SELECT dia, commits >= 8 AS alto,
           row_number() OVER (ORDER BY dia) - row_number() OVER (PARTITION BY commits >= 8 ORDER BY dia) AS grp
    FROM commits_dia
)
SELECT alto, min(dia) AS de, max(dia) AS ate, count(*) AS dias
FROM c
GROUP BY alto, grp
HAVING count(*) >= 4
ORDER BY de;
