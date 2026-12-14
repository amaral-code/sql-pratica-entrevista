#!/usr/bin/env python3
"""Confere a SUA resposta contra o resultado do gabarito, sem mostrar o gabarito.

    python3 scripts/conferir.py 03 1 minha_resposta.sql
    python3 scripts/conferir.py 03 1 -        # lê a query do stdin

Compara o conjunto de linhas (ordem ignorada; colunas na mesma ordem do enunciado).
Usa psql e DATABASE_URL (padrão: postgres://postgres:postgres@localhost:5432/postgres).
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
URL = os.environ.get("DATABASE_URL", "postgres://postgres:postgres@localhost:5432/postgres")

# Exercícios que escrevem na base, mostram plano ou dependem de 2 sessões: confira lendo o gabarito.
MANUAL = {"05": {3, 6}, "07": {4}, "08": "*", "09": "*", "10": "*", "11": "*"}


def canonical_query(topic: str, n: int) -> str:
    """Primeira query (SELECT/WITH) do bloco '-- E<n>.' no gabarito do tópico."""
    files = list((ROOT / "gabarito").glob(f"{topic}_*.sql"))
    if not files:
        sys.exit(f"tópico {topic} não existe")
    text = files[0].read_text()
    m = re.search(rf"^-- E{n}\.(.*?)(?=^-- E\d+\.|\Z)", text, re.S | re.M)
    if not m:
        sys.exit(f"exercício E{n} não existe no tópico {topic}")
    body = "\n".join(ln for ln in m.group(1).splitlines() if not ln.lstrip().startswith("--"))
    q = re.search(r"^\s*((?:WITH|SELECT)\b.*?;)", body, re.S | re.M | re.I)
    if not q:
        sys.exit(f"E{n} do tópico {topic} não tem consulta conferível: leia o gabarito")
    return q.group(1)


def run(sql: str) -> list[str]:
    sql = "SET search_path = pratica;\n" + sql.strip().rstrip(";") + ";"
    r = subprocess.run(["psql", URL, "-X", "-A", "-t", "-F", "|", "-v", "ON_ERROR_STOP=1", "-c", sql],
                       capture_output=True, text=True, check=False)
    if r.returncode != 0:
        sys.exit("erro ao rodar a sua query:\n" + r.stderr.strip())
    lines = r.stdout.splitlines()
    return [ln for ln in lines if ln and ln != "SET"]


def self_test() -> None:
    """CI: todo exercício conferível extrai uma query que roda, e o conferidor detecta erro."""
    total = 0
    for f in sorted((ROOT / "gabarito").glob("*.sql")):
        topic = f.name[:2]
        manual = MANUAL.get(topic, set())
        for n in map(int, re.findall(r"^-- E(\d+)\.", f.read_text(), re.M)):
            if manual == "*" or n in manual:
                continue
            q = canonical_query(topic, n)
            rows = run(q)
            total += 1
            if not rows:          # teste de qualidade: resposta certa é "nenhuma linha"
                continue
            wrong = run(f"SELECT * FROM ({q.rstrip().rstrip(';')}) x OFFSET 1")
            assert sorted(wrong) != sorted(rows), f"{topic} E{n}: erro não detectado"
    print(f"self-test: {total} exercícios conferíveis ok")


def main() -> None:
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    topic, n, path = sys.argv[1].zfill(2), int(sys.argv[2]), sys.argv[3]
    manual = MANUAL.get(topic, set())
    if manual == "*" or n in manual:
        sys.exit(f"{topic} E{n} tem efeito colateral ou é sobre plano/concorrência: confira lendo o gabarito")
    mine = run(sys.stdin.read() if path == "-" else Path(path).read_text())
    expected = run(canonical_query(topic, n))

    if sorted(mine) == sorted(expected):
        print(f"✓ {topic} E{n}: resultado igual ao do gabarito ({len(expected)} linhas)")
        return

    def cols(rows: list[str]) -> int:
        return len(rows[0].split("|")) if rows else 0

    print(f"✗ {topic} E{n}: resultado diferente")
    print(f"  linhas:  você {len(mine):>5}   esperado {len(expected):>5}")
    print(f"  colunas: você {cols(mine):>5}   esperado {cols(expected):>5}")
    extra, missing = len(set(mine) - set(expected)), len(set(expected) - set(mine))
    print(f"  {extra} linha(s) suas não estão no esperado; faltam {missing} linha(s) esperadas")
    print("  dicas: confira filtros (cancelados?), NULL, arredondamento e a ordem das colunas")
    sys.exit(1)


if __name__ == "__main__":
    main()
