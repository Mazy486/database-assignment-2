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
    st.subheader("🧭 Application Screens Overview")
    c1, c2, c3 = st.columns(3)
    with c1:
        st.markdown(
            """
            **1. Product CRUD Management**
            - Insert / Update / Delete rows in `PRODUCT`.
            - Directly invokes `sp_InsertProduct`, `sp_UpdateProduct`, `sp_DeleteProduct`.
            """
        )
    with c2:
        st.markdown(
            """
            **2. Product List & Search**
            - Search, filter (`WHERE`), and sort via `sp_SearchProductStock`.
            - Inline Update / Delete on each row via Stored Procedures.
            """
        )
    with c3:
        st.markdown(
            """
            **3. Statistics & Cursor Functions**
            - Displays revenue summary from `sp_RevenueByProductGroup` (`WHERE`/`GROUP BY`/`HAVING`).
            - Invokes scalar `CURSOR` Functions (`fn_MaxBakeableQty`, `fn_ProductSellThroughRate`).
            """
        )


if __name__ == "__main__":
    main()
