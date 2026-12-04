"""
Assignment 2 - Bakery Shop Management System
Section 3.1 (Member 2): Product Management UI (Insert / Update / Delete)
All DML operations strictly invoke Section 2.1 Stored Procedures:
  - dbo.sp_InsertProduct
  - dbo.sp_UpdateProduct
  - dbo.sp_DeleteProduct
"""

import pandas as pd
import pyodbc
import streamlit as st

from db_connection import exec_non_query_proc, extract_sql_error, fetch_dataframe
from ui_shared import render_connection_sidebar


UNIT_OPTIONS = ["Piece", "Loaf", "Box", "Cup", "Serving", "Pack"]
GROUP_OPTIONS = ["Bread", "Pastry", "Cake", "Beverage"]


def opt_index(options: list[str], value: str) -> tuple[list[str], int]:
    """Ensure a DB value outside preset options can still be selected."""
    opts = list(options)
    if value not in opts:
        opts.insert(0, value)
    return opts, opts.index(value)


def fetch_products(conn_cfg: dict) -> pd.DataFrame:
    """Load current PRODUCT rows for display and selection."""
    query = """
        SELECT
            p.Product_id,
            p.Name,
            p.Unit,
            p.Product_group,
            p.List_price,
            (SELECT COUNT(*) FROM dbo.DAILY_STOCK ds WHERE ds.Product_id = p.Product_id) AS StockBatchCount,
            (SELECT COUNT(*) FROM dbo.ORDER_ITEM oi  WHERE oi.Product_id = p.Product_id)  AS OrderLineCount
        FROM dbo.PRODUCT AS p
        ORDER BY p.Product_id ASC;
    """
    return fetch_dataframe(conn_cfg, query)


def suggest_next_product_id(df: pd.DataFrame) -> str:
    """Suggest next sequential PRDxxx code based on existing PRODUCT IDs."""
    max_num = 0
    if not df.empty:
        for pid in df["Product_id"].astype(str):
            if pid.startswith("PRD") and pid[3:].isdigit():
                max_num = max(max_num, int(pid[3:]))
    return f"PRD{max_num + 1:03d}"


def validate_client_inputs(
    product_id: str, name: str, list_price: float
) -> str | None:
    """Return a clear English error string if basic client validation fails."""
    if not product_id.strip():
        return "Product ID cannot be empty."
    if not name.strip() or len(name.strip()) > 120:
        return "Product Name must be between 1 and 120 characters."
    if list_price <= 0:
        return "List price must be greater than 0."
    return None


def main() -> None:
    st.set_page_config(
        page_title="Product Management (Section 3.1)",
        page_icon="🥐",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    with st.sidebar:
        st.divider()
        bypass_client_check = st.checkbox(
            "🧪 Bypass UI validation (test SQL Server SP errors directly)",
            value=False,
            help="Enable this during demo to prove Stored Procedures in SQL Server validate inputs and throw detailed errors.",
        )

    st.title("🥐 Product Catalog Management (Section 3.1 - Member 2)")
    st.caption(
        "Connected directly to MS SQL Server (`BakeryShopDB`) via Stored Procedures "
        "`sp_InsertProduct`, `sp_UpdateProduct`, `sp_DeleteProduct`."
    )

    try:
        df_products = fetch_products(conn_cfg)
        st.sidebar.info(f"Currently {len(df_products)} products in `PRODUCT`")
    except Exception as exc:
        st.error(f"Failed to load products: {extract_sql_error(exc)}")
        return

    col_left, col_right = st.columns([1.05, 1.25], gap="large")

    with col_left:
        tab_add, tab_edit, tab_del = st.tabs(
            ["➕ Insert", "✏️ Update", "🗑️ Delete"]
        )

        # ------------------------------------------------------------------
        # TAB 1: INSERT PRODUCT (sp_InsertProduct)
        # ------------------------------------------------------------------
        with tab_add:
            st.subheader("Insert New Product (`sp_InsertProduct`)")
            suggested_id = suggest_next_product_id(df_products)
            with st.form("form_insert_product", clear_on_submit=False):
                new_id = st.text_input("Product ID (Product_id)", value=suggested_id)
                new_name = st.text_input(
                    "Product Name", placeholder="e.g., Vanilla Cream Puff"
                )
                c1, c2 = st.columns(2)
                with c1:
                    new_unit = st.selectbox("Unit", UNIT_OPTIONS)
                with c2:
                    new_group = st.selectbox("Product Group", GROUP_OPTIONS)
                min_val = -100000.0 if bypass_client_check else 0.01
                new_price = st.number_input(
                    "List Price (VND)",
                    min_value=min_val,
                    max_value=10_000_000.0,
                    value=35000.0,
                    step=1000.0,
                    format="%.2f",
                )
                submitted_add = st.form_submit_button(
                    "💾 Insert Product", type="primary", use_container_width=True
                )

            if submitted_add:
                client_err = (
                    None
                    if bypass_client_check
                    else validate_client_inputs(new_id, new_name, new_price)
                )
                if client_err:
                    st.error(f"Input validation error: {client_err}")
                else:
                    try:
                        exec_non_query_proc(
                            conn_cfg,
                            "sp_InsertProduct",
                            (
                                new_id.strip(),
                                new_name.strip(),
                                new_unit,
                                new_group,
                                float(new_price),
                            ),
                        )
                        st.success(
                            f"Inserted product **{new_id.strip()} - {new_name.strip()}** via `sp_InsertProduct`!"
                        )
                        st.rerun()
                    except (pyodbc.Error, Exception) as exc:
                        st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")

        # ------------------------------------------------------------------
        # TAB 2: UPDATE PRODUCT (sp_UpdateProduct)
        # ------------------------------------------------------------------
        with tab_edit:
            st.subheader("Update Product (`sp_UpdateProduct`)")
            if df_products.empty:
                st.info("No products found in PRODUCT.")
            else:
                options_edit = {
                    f"{row['Product_id']} — {row['Name']}": row
                    for _, row in df_products.iterrows()
                }
                selected_label = st.selectbox(
                    "Select product to update",
                    list(options_edit.keys()),
                    key="edit_select",
                )
                sel = options_edit[selected_label]

                with st.form("form_update_product"):
                    st.text_input(
                        "Product ID", value=sel["Product_id"], disabled=True
                    )
                    upd_name = st.text_input("Product Name", value=sel["Name"])
                    c1, c2 = st.columns(2)
                    with c1:
                        units, unit_idx = opt_index(UNIT_OPTIONS, sel["Unit"])
                        upd_unit = st.selectbox(
                            "Unit", units, index=unit_idx
                        )
                    with c2:
                        groups, grp_idx = opt_index(GROUP_OPTIONS, sel["Product_group"])
                        upd_group = st.selectbox(
                            "Product Group", groups, index=grp_idx
                        )
                    min_upd_val = -100000.0 if bypass_client_check else 0.01
                    upd_price = st.number_input(
                        "List Price (VND)",
                        min_value=min_upd_val,
                        max_value=10_000_000.0,
                        value=float(sel["List_price"]),
                        step=1000.0,
                        format="%.2f",
                    )
                    submitted_upd = st.form_submit_button(
                        "✅ Save Changes", type="primary", use_container_width=True
                    )

                if submitted_upd:
                    client_err = (
                        None
                        if bypass_client_check
                        else validate_client_inputs(
                            sel["Product_id"], upd_name, upd_price
                        )
                    )
                    if client_err:
                        st.error(f"Input validation error: {client_err}")
                    else:
                        try:
                            exec_non_query_proc(
                                conn_cfg,
                                "sp_UpdateProduct",
                                (
                                    sel["Product_id"],
                                    upd_name.strip(),
                                    upd_unit,
                                    upd_group,
                                    float(upd_price),
                                ),
                            )
                            st.success(
                                f"Updated product **{sel['Product_id']}** via `sp_UpdateProduct`!"
                            )
                            st.rerun()
                        except (pyodbc.Error, Exception) as exc:
                            st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")

        # ------------------------------------------------------------------
        # TAB 3: DELETE PRODUCT (sp_DeleteProduct)
        # ------------------------------------------------------------------
        with tab_del:
            st.subheader("Delete Product (`sp_DeleteProduct`)")
            st.caption(
                "Business rule: Deletion is allowed ONLY when the product has no baking history (`DAILY_STOCK`) "
                "and no sales line items (`ORDER_ITEM`)."
            )
            if df_products.empty:
                st.info("No products available to delete.")
            else:
                options_del = {
                    f"{row['Product_id']} — {row['Name']} (Batches: {row['StockBatchCount']}, Order lines: {row['OrderLineCount']})": row
                    for _, row in df_products.iterrows()
                }
                del_label = st.selectbox(
                    "Select product to delete",
                    list(options_del.keys()),
                    key="delete_select",
                )
                del_row = options_del[del_label]

                if del_row["StockBatchCount"] > 0 or del_row["OrderLineCount"] > 0:
                    st.warning(
                        "⚠️ This product is referenced in `DAILY_STOCK` or `ORDER_ITEM`. "
                        "You can still click Delete to verify `sp_DeleteProduct` rejects it with a database error."
                    )

                confirm_del = st.checkbox(
                    f"I confirm deleting product `{del_row['Product_id']} - {del_row['Name']}`"
                )
                if st.button(
                    "🗑️ Delete Product",
                    type="secondary",
                    disabled=not confirm_del,
                    use_container_width=True,
                ):
                    try:
                        exec_non_query_proc(
                            conn_cfg, "sp_DeleteProduct", (del_row["Product_id"],)
                        )
                        st.success(
                            f"Deleted product **{del_row['Product_id']} - {del_row['Name']}** via `sp_DeleteProduct`!"
                        )
                        st.rerun()
                    except (pyodbc.Error, Exception) as exc:
                        st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")

    with col_right:
        st.subheader("📋 Current Product List (`dbo.PRODUCT`)")
        display_df = df_products.rename(
            columns={
                "Product_id": "Product ID",
                "Name": "Product Name",
                "Unit": "Unit",
                "Product_group": "Group",
                "List_price": "List Price (VND)",
                "StockBatchCount": "Stock Batches",
                "OrderLineCount": "Order Lines",
            }
        )
        st.dataframe(
            display_df,
            use_container_width=True,
            hide_index=True,
            column_config={
                "List Price (VND)": st.column_config.NumberColumn(format="%,.0f VND"),
            },
        )


if __name__ == "__main__":
    main()
