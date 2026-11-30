"""Shared MS SQL Server connection helpers for BakeryShopDB (Assignment 2)."""

import os
import re
from typing import Any

import pandas as pd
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
    """Build a pyodbc connection string for MS SQL Server."""
    driver = detect_odbc_driver()
    srv = server or os.getenv("BAKERY_DB_SERVER", "localhost")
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
    match = re.search(r"\[SQL Server\](.+?)\s*\(\d+\)\s*\(SQL", raw, re.S)
    if match:
        return match.group(1).strip()
    match_alt = re.search(r"\[SQL Server\](.+)", raw, re.S)
    if match_alt:
        return match_alt.group(1).strip()
    return raw.strip()


def _normalize_proc_name(proc_name: str) -> str:
    """Ensure a stored procedure/function name is schema-qualified safely."""
    clean = proc_name.strip()
    if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)?", clean):
        raise ValueError(f"Tên đối tượng SQL không hợp lệ: {proc_name}")
    return clean if "." in clean else f"dbo.{clean}"


def _build_exec_sql(proc_name: str, params: tuple[Any, ...]) -> str:
    """Build parameterized EXEC statement for a stored procedure."""
    qualified = _normalize_proc_name(proc_name)
    if not params:
        return f"EXEC {qualified}"
    placeholders = ", ".join(["?"] * len(params))
    return f"EXEC {qualified} {placeholders}"


def fetch_dataframe(
    conn_cfg: dict[str, Any],
    query: str,
    params: tuple[Any, ...] = (),
) -> pd.DataFrame:
    """Execute a SELECT query and return the result as a pandas DataFrame."""
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(query, params)
        if cur.description is None:
            return pd.DataFrame()
        cols = [desc[0] for desc in cur.description]
        rows = [tuple(r) for r in cur.fetchall()]
    return pd.DataFrame(rows, columns=cols)


def exec_non_query_proc(
    conn_cfg: dict[str, Any],
    proc_name: str,
    params: tuple[Any, ...] = (),
) -> None:
    """Execute an INSERT/UPDATE/DELETE stored procedure and commit."""
    sql = _build_exec_sql(proc_name, params)
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(sql, params)
        conn.commit()


def exec_query_proc(
    conn_cfg: dict[str, Any],
    proc_name: str,
    params: tuple[Any, ...] = (),
) -> pd.DataFrame:
    """Execute a query stored procedure (Section 2.3) and return a DataFrame."""
    sql = _build_exec_sql(proc_name, params)
    return fetch_dataframe(conn_cfg, sql, params)


def call_scalar_function(
    conn_cfg: dict[str, Any],
    func_name: str,
    params: tuple[Any, ...] = (),
) -> Any:
    """Execute a SQL scalar function (Section 2.4) and return its scalar value."""
    qualified = _normalize_proc_name(func_name)
    placeholders = ", ".join(["?"] * len(params))
    sql = f"SELECT {qualified}({placeholders}) AS Result"
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(sql, params)
        row = cur.fetchone()
    return row[0] if row else None
