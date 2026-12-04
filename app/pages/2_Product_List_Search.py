"""
Assignment 2 - Bakery Shop Management System
Section 3.2 (Member 3): Product List, Search, Filter, Sort & Inline Update/Delete
  - Search : dbo.sp_SearchProductStock   (Section 2.3, Proc 1 - Member 3)
  - Update : dbo.sp_UpdateProduct        (Section 2.1 - Member 1)
  - Delete : dbo.sp_DeleteProduct        (Section 2.1 - Member 1)
"""

import datetime as dt

import pandas as pd
import streamlit as st

from db_connection import (
    exec_non_query_proc,
    exec_query_proc,
    extract_sql_error,
)
from ui_shared import render_connection_sidebar

UNIT_OPTIONS = ["Piece", "Loaf", "Box", "Cup", "Serving", "Pack"]
GROUP_OPTIONS = ["Bread", "Pastry", "Cake", "Beverage"]
SORT_OPTIONS = {
    "Product Name": "name",
    "List Price": "price",
    "Product Group": "group",
    "Batch Date": "date",
}
COL_WIDTHS = [1, 3, 0.9, 1.4, 1.4, 1.1, 1.5, 1.1, 0.9, 0.9, 0.7, 0.7]
COL_HEADS = ["ID", "Name", "Unit", "Group", "Price (VND)", "Batch", "Date", "Type", "Made", "Sold", "", ""]


def opt_index(options: list[str], value: str) -> tuple[list[str], int]:
    """Ensure a DB value outside preset options can still be selected."""
    opts = list(options)
    if value not in opts:
        opts.insert(0, value)
    return opts, opts.index(value)


def show_flash() -> None:
    """Show the result of the previous Edit/Delete (kept across st.rerun())."""
    if "flash_32" in st.session_state:
        kind, text = st.session_state.pop("flash_32")
        (st.success if kind == "ok" else st.error)(text)


def main() -> None:
    st.set_page_config(
        page_title="Product List & Search (Section 3.2)",
        page_icon="🔍",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    st.title("🔍 Product List, Search & Inline Edit/Delete (Section 3.2 - Member 3)")
    st.caption(
        "Queries via `sp_SearchProductStock` (Section 2.3). Row buttons ✏️ / 🗑️ invoke "
        "`sp_UpdateProduct` / `sp_DeleteProduct` (Section 2.1)."
    )

    # ------------------------------------------------------------------
    # Filters -> parameters of sp_SearchProductStock
    # ------------------------------------------------------------------
    with st.expander("Filters & Sorting (parameters of `sp_SearchProductStock`)", expanded=True):
        c1, c2, c3, c4 = st.columns([2, 1.5, 1.5, 1])
        keyword = c1.text_input("Product Name Keyword", placeholder="e.g., Baguette")
        group_label = c2.selectbox("Product Group", ["All"] + GROUP_OPTIONS)
        sort_label = c3.selectbox("Sort By", list(SORT_OPTIONS))
        desc = c4.checkbox("Descending")

        c5, c6, c7 = st.columns([1, 1, 2])
        bypass = st.checkbox(
            "🧪 Bypass UI checks (test SP validation directly, e.g. Min > Max or negative price)",
            value=False,
        )
        min_price = c5.number_input(
            "Min Price (VND)",
            min_value=-100000.0 if bypass else 0.0,
            value=0.0,
            step=1000.0,
        )
        max_price = c6.number_input(
            "Max Price (VND, 0 = no limit)",
            min_value=0.0,
            value=0.0,
            step=1000.0,
        )
        use_date = c7.checkbox("Filter by Batch Date (DAILY_STOCK)")
        date_range = st.date_input(
            "Date Range",
            value=(dt.date(2026, 11, 29), dt.date(2026, 11, 30)),
            disabled=not use_date,
        )

    from_date = to_date = None
    if use_date:
        if isinstance(date_range, (tuple, list)):
            if len(date_range) == 2:
                from_date, to_date = date_range
            elif len(date_range) == 1:
                from_date = to_date = date_range[0]
        elif isinstance(date_range, dt.date):
            from_date = to_date = date_range

    # Light client check (the procedure validates again and throws 50031-50034)
    if not bypass and max_price and min_price > max_price:
        st.error("Min Price must be ≤ Max Price.")
        st.stop()

    # Order MUST match the parameter order of dbo.sp_SearchProductStock
    params = (
        keyword.strip() or None,
        None if group_label == "All" else group_label,
        float(min_price) if min_price != 0.0 else None,
        float(max_price) if max_price != 0.0 else None,
        from_date,
        to_date,
        SORT_OPTIONS[sort_label],
        1 if desc else 0,
    )

    try:
        df = exec_query_proc(conn_cfg, "sp_SearchProductStock", params)
    except Exception as exc:
        st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
        st.stop()

    show_flash()

    if df.empty:
        st.info("No products match the selected filters.")
        return

    st.caption(f"{len(df)} result row(s) — {df['Product_id'].nunique()} distinct product(s)")

    # ------------------------------------------------------------------
    # Edit form (opens when a row's ✏️ is pressed)
    # ------------------------------------------------------------------
    editing = st.session_state.get("editing_32")
    if editing:
        match = df[df["Product_id"] == editing]
        if match.empty:
            st.session_state.pop("editing_32")
        else:
            row = match.iloc[0]
            with st.container(border=True):
                st.subheader(f"✏️ Edit Product `{editing}` (`sp_UpdateProduct`)")
                with st.form(f"inline_edit_form_{editing}"):
                    name = st.text_input("Product Name", value=row["Name"], key=f"edit_name_{editing}")
                    e1, e2, e3 = st.columns(3)
                    units, u_idx = opt_index(UNIT_OPTIONS, row["Unit"])
                    groups, g_idx = opt_index(GROUP_OPTIONS, row["Product_group"])
                    unit = e1.selectbox("Unit", units, index=u_idx, key=f"edit_unit_{editing}")
                    pgroup = e2.selectbox("Product Group", groups, index=g_idx, key=f"edit_group_{editing}")
                    price = e3.number_input(
                        "List Price (VND)",
                        min_value=-100000.0 if bypass else 0.01,
                        max_value=10_000_000.0,
                        value=float(row["List_price"]),
                        step=1000.0,
                        key=f"edit_price_{editing}",
                    )
                    b1, b2 = st.columns(2)
                    save = b1.form_submit_button("✅ Save", type="primary", use_container_width=True)
                    cancel = b2.form_submit_button("Cancel", use_container_width=True)

                if cancel:
                    st.session_state.pop("editing_32")
                    st.rerun()
                if save:
                    try:
                        exec_non_query_proc(
                            conn_cfg,
                            "sp_UpdateProduct",
                            (editing, name.strip(), unit, pgroup, float(price)),
                        )
                        st.session_state["flash_32"] = ("ok", f"Updated product {editing} via `sp_UpdateProduct`.")
                        st.session_state.pop("editing_32")
                        st.rerun()
                    except Exception as exc:
                        st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")

    # ------------------------------------------------------------------
    # Result grid with ✏️ / 🗑️ on every row
    # ------------------------------------------------------------------
    for col, head in zip(st.columns(COL_WIDTHS), COL_HEADS):
        col.markdown(f"**{head}**")

    pending = st.session_state.get("confirm_delete_32")
    for i, r in df.iterrows():
        pid = r["Product_id"]
        cols = st.columns(COL_WIDTHS)
        cols[0].write(pid)
        cols[1].write(r["Name"])
        cols[2].write(r["Unit"])
        cols[3].write(r["Product_group"])
        cols[4].write(f"{float(r['List_price']):,.0f}")
        has_batch = pd.notna(r["Stock_id"])
        cols[5].write(r["Stock_id"] if has_batch else "—")
        cols[6].write(str(r["Stock_date"])[:10] if has_batch else "—")
        cols[7].write(r["Stock_type"] if has_batch else "—")
        cols[8].write(int(r["Qty_made"]) if has_batch else "—")
        cols[9].write(int(r["Qty_sold"]) if has_batch else "—")

        if cols[10].button("✏️", key=f"edit_{i}", help="Edit product"):
            st.session_state["editing_32"] = pid
            st.rerun()

        if pending == (i, pid):
            if cols[11].button("✔️", key=f"yes_{i}", help="Confirm delete"):
                st.session_state.pop("confirm_delete_32")
                try:
                    exec_non_query_proc(conn_cfg, "sp_DeleteProduct", (pid,))
                    st.session_state["flash_32"] = ("ok", f"Deleted product {pid} via `sp_DeleteProduct`.")
                except Exception as exc:
                    st.session_state["flash_32"] = ("err", f"❌ SQL Server error: {extract_sql_error(exc)}")
                st.rerun()
        elif cols[11].button("🗑️", key=f"del_{i}", help="Delete product"):
            st.session_state["confirm_delete_32"] = (i, pid)
            st.rerun()

    if pending:
        st.warning(f"Click ✔️ on row `{pending[1]}` to confirm deletion (or click 🗑️ on another row to switch).")


if __name__ == "__main__":
    main()
