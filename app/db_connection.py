"""Shared MS SQL Server connection helpers for BakeryShopDB (Assignment 2)."""

import os
import re
import pyodbc


PREFERRED_DRIVERS = [
    "ODBC Driver 18 for SQL Server",
    "ODBC Driver 17 for SQL Server",
    "SQL Server",
]


def detect_odbc_driver() -> str:
    """Return the newest installed SQL Server ODBC driver on the machine."""
    installed = set(pyodbc.drivers())
    for drv in PREFERRED_DRIVERS:
        if drv in installed:
            return drv
    raise RuntimeError(
        "Không tìm thấy ODBC Driver cho SQL Server. "
        "Vui lòng cài Microsoft ODBC Driver 18 for SQL Server."
    )


def build_connection_string(
    server: str | None = None,
    database: str | None = None,
    use_windows_auth: bool = True,
    username: str | None = None,
    password: str | None = None,
) -> str:
    r"""Build a pyodbc connection string with sensible defaults for .\SQLEXPRESS."""
    driver = detect_odbc_driver()
    srv = server or os.getenv("BAKERY_DB_SERVER", r".\SQLEXPRESS")
    db = database or os.getenv("BAKERY_DB_NAME", "BakeryShopDB")

    parts = [
        f"DRIVER={{{driver}}}",
        f"SERVER={srv}",
        f"DATABASE={db}",
        "Encrypt=yes",
        "TrustServerCertificate=yes",
    ]
    if use_windows_auth:
        parts.append("Trusted_Connection=yes")
    else:
        parts.append(f"UID={username or ''}")
        parts.append(f"PWD={password or ''}")
    return ";".join(parts) + ";"


def get_connection(
    server: str | None = None,
    database: str | None = None,
    use_windows_auth: bool = True,
    username: str | None = None,
    password: str | None = None,
) -> pyodbc.Connection:
    """Open and return a live pyodbc connection to BakeryShopDB."""
    conn_str = build_connection_string(
        server=server,
        database=database,
        use_windows_auth=use_windows_auth,
        username=username,
        password=password,
    )
    return pyodbc.connect(conn_str, autocommit=False, timeout=5)


def extract_sql_error(exc: Exception) -> str:
    """Extract a clean, user-friendly SQL Server THROW/constraint error message."""
    raw = str(exc)
    # pyodbc formats SQL Server errors as: ('42000', '[42000] [Microsoft]...[SQL Server]<MSG> (50001) (SQLExecDirectW)')
    match = re.search(r"\[SQL Server\](.+?)\s*\(\d+\)\s*\(SQL", raw, re.S)
    if match:
        return match.group(1).strip()
    match_alt = re.search(r"\[SQL Server\](.+)", raw, re.S)
    if match_alt:
        return match_alt.group(1).strip()
    return raw.strip()
