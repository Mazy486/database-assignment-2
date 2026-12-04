"""Shared Streamlit UI helpers (persistent DB connection sidebar across pages)."""

import os
from typing import Any

import streamlit as st

from db_connection import extract_sql_error, get_connection


def render_connection_sidebar() -> dict[str, Any]:
    """Render shared SQL Server connection inputs persisted across page switches."""
    if "conn_state" not in st.session_state:
        st.session_state["conn_state"] = {
            "server": os.getenv("BAKERY_DB_SERVER", "localhost"),
            "database": os.getenv("BAKERY_DB_NAME", "BakeryShopDB"),
            "auth_mode": "Windows Authentication",
            "username": "sa",
            "password": "",
        }
    state = st.session_state["conn_state"]

    with st.sidebar:
        st.header("🔌 Database Connection")
        state["server"] = st.text_input(
            "SQL Server",
            value=state["server"],
            help="Use 'localhost' for the Default Instance (MSSQLSERVER) or '.\\SQLEXPRESS' for SQL Express.",
        )
        state["database"] = st.text_input("Database", value=state["database"])
        auth_options = ["Windows Authentication", "SQL Server Login (sa)"]
        state["auth_mode"] = st.radio(
            "Authentication",
            auth_options,
            index=auth_options.index(state["auth_mode"]),
        )
        use_win_auth = state["auth_mode"] == "Windows Authentication"
        if not use_win_auth:
            state["username"] = st.text_input("Username", value=state["username"])
            state["password"] = st.text_input(
                "Password", type="password", value=state["password"]
            )

    conn_cfg: dict[str, Any] = {
        "server": state["server"],
        "database": state["database"],
        "use_windows_auth": use_win_auth,
        "username": None if use_win_auth else state["username"],
        "password": None if use_win_auth else state["password"],
    }

    try:
        with get_connection(**conn_cfg) as conn:
            conn.cursor().execute("SELECT 1")
        st.sidebar.success(f"Connected to `{conn_cfg['database']}`")
    except Exception as exc:
        st.sidebar.error("Failed to connect to SQL Server")
        st.error(f"SQL Server connection error: {extract_sql_error(exc)}")
        st.stop()

    return conn_cfg
