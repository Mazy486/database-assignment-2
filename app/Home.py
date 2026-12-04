"""
Assignment 2 - Bakery Shop Management System
Unified Multi-page Streamlit Entrypoint (Home & Live DB Status)
"""

import streamlit as st

from db_connection import extract_sql_error, fetch_dataframe
from ui_shared import render_connection_sidebar


def main() -> None:
    st.set_page_config(
        page_title="Bakery Shop Management System - Assignment 2",
        page_icon="🥐",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    st.title("🥐 Bakery Shop Management System")
    st.caption(
        "Bakery management application (Assignment 2 — MS SQL Server `BakeryShopDB`). "
        "Select a module from the navigation sidebar on the left."
    )

    try:
        server_info = fetch_dataframe(
            conn_cfg,
            "SELECT @@SERVERNAME AS ServerName, DB_NAME() AS DatabaseName;",
        )
        counts_df = fetch_dataframe(
            conn_cfg,
            """
            SELECT 'EMPLOYEE' AS TableName, COUNT(*) AS TotalRows FROM dbo.EMPLOYEE
            UNION ALL SELECT 'SUPPLIER',       COUNT(*) FROM dbo.SUPPLIER
            UNION ALL SELECT 'INGREDIENT',     COUNT(*) FROM dbo.INGREDIENT
            UNION ALL SELECT 'PRODUCT',        COUNT(*) FROM dbo.PRODUCT
            UNION ALL SELECT 'RECIPE_ITEM',    COUNT(*) FROM dbo.RECIPE_ITEM
            UNION ALL SELECT 'DAILY_STOCK',    COUNT(*) FROM dbo.DAILY_STOCK
            UNION ALL SELECT 'SALE_ORDER',     COUNT(*) FROM dbo.SALE_ORDER
            UNION ALL SELECT 'ORDER_ITEM',     COUNT(*) FROM dbo.ORDER_ITEM;
            """,
        )

        srv_name = server_info.iloc[0]["ServerName"]
        db_name = server_info.iloc[0]["DatabaseName"]
        st.success(f"Connected directly to SQL Server `{srv_name}` — Database `{db_name}`.")

        st.subheader("📊 Current Table Row Counts in `BakeryShopDB`")
        cols = st.columns(4)
        for idx, row in counts_df.iterrows():
            with cols[idx % 4]:
                st.metric(label=row["TableName"], value=int(row["TotalRows"]))
    except Exception as exc:
        st.error(f"Unable to query database metadata: {extract_sql_error(exc)}")

    st.divider()
    st.subheader("🧭 Application Screens Overview (Part 3)")
    c1, c2, c3 = st.columns(3)
    with c1:
        st.markdown(
            """
            **1. Product CRUD Management (Section 3.1 — Member 2)**
            - Insert / Update / Delete rows in `PRODUCT`.
            - Directly invokes `sp_InsertProduct`, `sp_UpdateProduct`, `sp_DeleteProduct` (Section 2.1 by Member 1).
            """
        )
    with c2:
        st.markdown(
            """
            **2. Product List & Search (Section 3.2 — Member 3)**
            - Search, filter (`WHERE`), and sort via Stored Procedure (Section 2.3).
            - Inline Update / Delete on each row via Section 2.1 SPs.
            """
        )
    with c3:
        st.markdown(
            """
            **3. Statistics & Cursor Functions (Section 3.3 — Member 4)**
            - Displays revenue summary from the second Section 2.3 Stored Procedure (`WHERE`/`GROUP BY`/`HAVING`).
            - Invokes scalar `CURSOR` Functions (Section 2.4).
            """
        )


if __name__ == "__main__":
    main()
