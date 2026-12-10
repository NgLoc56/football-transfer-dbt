"""
gen_sql.py - sinh 3 file SQL cho lop raw cua project football transfer.

Cach dung (chay trong Command Prompt / PowerShell, KHONG phai trong psql):
    python gen_sql.py
    python gen_sql.py "D:\\duong\\dan\\khac"      (neu CSV nam o thu muc khac)

Ket qua nam trong <DATA_DIR>/sql:
    01_create_tables.sql   tao schema raw + cac bang (moi cot kieu TEXT)
    02_load_raw.sql        cac lenh \\copy nap CSV vao bang
    03_check_counts.sql    dem so dong cua tung bang

Chay bang psql:
    psql -U postgres -d <ten_db> -f "<DATA_DIR>/sql/01_create_tables.sql"
    psql -U postgres -d <ten_db> -f "<DATA_DIR>/sql/02_load_raw.sql"
    psql -U postgres -d <ten_db> -f "<DATA_DIR>/sql/03_check_counts.sql"
"""
import csv
import sys
from pathlib import Path

# Thu muc chua cac file CSV (doi o day, hoac truyen duong dan khi chay)
DATA_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(r"C:\DE Proj")

# Ten bang = ten file CSV bo duoi .csv
TABLES = [
    "appearances",
    "club_games",
    "clubs",
    "competitions",
    "countries",
    "game_events",
    "game_lineups",
    "games",
    "national_teams",
    "player_valuations",
    "players",
    "transfers",
]

# Bang nao khong muon tao/nap lai thi them vao day, vi du {"player_valuations"}
SKIP = set()


def q_ident(name: str) -> str:
    """Boc ten cot trong dau nhay kep, escape dau nhay kep ben trong."""
    return '"' + name.replace('"', '""') + '"'


def q_literal(text: str) -> str:
    """Boc chuoi trong dau nhay don cho SQL, escape dau nhay don."""
    return "'" + text.replace("'", "''") + "'"


def read_header(path: Path) -> list[str]:
    # utf-8-sig de bo qua BOM neu file co
    with open(path, encoding="utf-8-sig", newline="") as f:
        try:
            return next(csv.reader(f))
        except StopIteration:
            sys.exit(f"File rong, khong co dong tieu de: {path}")


def main() -> None:
    tables = [t for t in TABLES if t not in SKIP]

    missing = [t for t in tables if not (DATA_DIR / f"{t}.csv").is_file()]
    if missing:
        sys.exit(
            f"Khong tim thay file CSV trong {DATA_DIR}: "
            + ", ".join(f"{t}.csv" for t in missing)
        )

    create_lines = [
        "\\set ON_ERROR_STOP on",
        "CREATE SCHEMA IF NOT EXISTS raw;",
        "",
    ]
    load_lines = ["\\set ON_ERROR_STOP on", ""]
    count_selects = []

    for t in tables:
        csv_path = DATA_DIR / f"{t}.csv"
        cols = read_header(csv_path)
        ddl = ",\n  ".join(f"{q_ident(c)} TEXT" for c in cols)

        create_lines.append(f"DROP TABLE IF EXISTS raw.{t};")
        create_lines.append(f"CREATE TABLE raw.{t} (\n  {ddl}\n);")
        create_lines.append("")

        # \copy phai nam tren mot dong, duong dan dung dau / (as_posix)
        load_lines.append(f"\\echo Loading raw.{t} ...")
        load_lines.append(
            f"\\copy raw.{t} FROM {q_literal(csv_path.as_posix())} "
            f"WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')"
        )

        count_selects.append(
            f"SELECT {q_literal(t)} AS table_name, count(*) AS n FROM raw.{t}"
        )

    check_lines = [
        "\\set ON_ERROR_STOP on",
        "\n".join(
            s + ("\nUNION ALL" if i < len(count_selects) - 1 else "")
            for i, s in enumerate(count_selects)
        ),
        "ORDER BY table_name;",
        "",
    ]

    out_dir = DATA_DIR / "sql"
    out_dir.mkdir(exist_ok=True)
    files = {
        "01_create_tables.sql": "\n".join(create_lines),
        "02_load_raw.sql": "\n".join(load_lines) + "\n",
        "03_check_counts.sql": "\n".join(check_lines),
    }
    for name, content in files.items():
        (out_dir / name).write_text(content, encoding="utf-8", newline="\n")

    print(f"Da tao {len(files)} file trong {out_dir}:")
    for name in files:
        print("  -", name)
    print(f"So bang: {len(tables)}")


if __name__ == "__main__":
    main()