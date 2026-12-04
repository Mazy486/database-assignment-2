"""
Assignment 2 - Bakery Shop Management System
Section 3.3 (Member 4): Statistics & Advanced Lookup
  - Tab 1: dbo.sp_RevenueByProductGroup   (Section 2.3, Proc 2 - Member 3)
  - Tab 2: dbo.fn_MaxBakeableQty          (Section 2.4, Function 1 - Member 4)
  - Tab 3: dbo.fn_ProductSellThroughRate  (Section 2.4, Function 2 - Member 4)
This page only READS data (procedure 2.3 + functions 2.4); it never modifies tables.
"""

import datetime as dt

import pandas as pd
import streamlit as st

from db_connection import (
    call_scalar_function,
    exec_query_proc,
    extract_sql_error,
    fetch_dataframe,
)
from ui_shared import render_connection_sidebar

STATUS_OPTIONS = {
    "Completed": "Completed",
    "New / Pending (New)": "New",
    "Cancelled": "Cancelled",
}

FUNC_ERRORS = {
    -1: "Product ID cannot be empty.",
    -2: "Product ID does not exist in PRODUCT.",
    -3: "No data to compute (product has no recipe, or no Fresh batches in the selected date range).",
    -4: "Invalid date range: both dates are required and From date must be ≤ To date.",
    -5: "Date range too long: maximum allowed is 366 days.",
}

DEFAULT_FROM = dt.date(2026, 11, 29)
DEFAULT_TO = dt.date(2026, 11, 30)


def func_error(code) -> str | None:
    """Return the English error message for a negative function code, else None."""
    if code is None:
        return "Function returned NULL (unknown error)."
    value = float(code)
    if value < 0:
        return FUNC_ERRORS.get(int(value), f"Unknown error code: {value}")
    return None


def classify_rate(rate: float) -> tuple[str, str]:
    """Business interpretation of a sell-through rate."""
    if rate >= 70:
        return "🟢 High demand", "Consider increasing Fresh batch output."
    if rate >= 40:
        return "🟡 Moderate", "Maintain current production and keep monitoring."
    return "🔴 Slow moving", "Consider reducing batch size to minimize surplus/waste."


def load_products(conn_cfg: dict) -> pd.DataFrame:
    """Product list for the select boxes (read-only, always fresh)."""
    return fetch_dataframe(
        conn_cfg,
        "SELECT Product_id, Name, Product_group FROM dbo.PRODUCT ORDER BY Product_id;",
    )


def product_picker(df_products: pd.DataFrame, key: str, bypass: bool) -> str:
    """Select a product from the list, or type an ID manually (to test validation)."""
    mode = "Select from list"
    if bypass:
        mode = st.radio(
            "Product ID input mode",
            ["Select from list", "Manual ID input"],
            horizontal=True,
            key=f"{key}_mode",
        )
    if mode == "Manual ID input":
        return st.text_input("Product ID", value="PRD999", key=f"{key}_manual")

    if df_products.empty:
        return ""

    labels = {
        f"{r.Product_id} — {r.Name} ({r.Product_group})": r.Product_id
        for r in df_products.itertuples()
    }
    chosen = st.selectbox("Product", list(labels), key=f"{key}_select")
    return labels[chosen]


def date_pair(key: str) -> tuple[dt.date, dt.date]:
    """Two separate date pickers (so From > To can be entered to test validation)."""
    c1, c2 = st.columns(2)
    d_from = c1.date_input("From Date", value=DEFAULT_FROM, format="DD/MM/YYYY", key=f"{key}_from")
    d_to = c2.date_input("To Date", value=DEFAULT_TO, format="DD/MM/YYYY", key=f"{key}_to")
    return d_from, d_to


# ----------------------------------------------------------------------------
# Tab 1: Procedure 2.3 #2 - revenue by product group
# ----------------------------------------------------------------------------
def tab_revenue(conn_cfg: dict, bypass: bool) -> None:
    st.subheader("Revenue by Product Group (`sp_RevenueByProductGroup`)")
    st.caption(
        "Joins PRODUCT – ORDER_ITEM – SALE_ORDER – DAILY_STOCK and aggregates by `Product_group`. "
        "Date range filters by batch date (`DAILY_STOCK.Stock_date`); "
        "revenue = sum of `Final_price` (before order-level discounts)."
    )

    with st.form("form_revenue"):
        use_date = st.checkbox("Filter by date range", value=True)
        d_from, d_to = date_pair("rev")
        c1, c2, c3 = st.columns(3)
        status_label = c1.selectbox("Order Status (WHERE)", list(STATUS_OPTIONS))
        min_revenue = c2.number_input(
            "Min Revenue (HAVING, VND)",
            min_value=-1_000_000.0 if bypass else 0.0,
            value=0.0,
            step=50_000.0,
        )
        min_orders = c3.number_input(
            "Min Orders (HAVING)",
            min_value=-10 if bypass else 0,
            value=1,
            step=1,
        )
        run = st.form_submit_button("▶️ Run Report", type="primary", use_container_width=True)

    if not run:
        st.info("Configure filters and click **Run Report**.")
        return

    if use_date and not bypass and d_from > d_to:
        st.error("Input validation error: From Date must be ≤ To Date.")
        return

    params = (
        d_from if use_date else None,
        d_to if use_date else None,
        STATUS_OPTIONS[status_label],
        float(min_revenue),
        int(min_orders),
    )
    try:
        df = exec_query_proc(conn_cfg, "sp_RevenueByProductGroup", params)
    except Exception as exc:
        st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
        return

    if df.empty:
        st.warning("No product groups match the selected WHERE / HAVING criteria.")
        return

    for col in ["Total_revenue", "Avg_line_revenue"]:
        df[col] = df[col].astype(float)
    df["Total_orders"] = df["Total_orders"].astype(int)
    df["Total_qty_sold"] = df["Total_qty_sold"].astype(int)

    m1, m2, m3 = st.columns(3)
    m1.metric("Total Revenue", f"{df['Total_revenue'].sum():,.0f} VND")
    m2.metric("Matching Groups", len(df))
    m3.metric("Total Units Sold", f"{df['Total_qty_sold'].sum():,}")

    left, right = st.columns([1.3, 1])
    with left:
        st.dataframe(
            df.rename(
                columns={
                    "Product_group": "Product Group",
                    "Total_orders": "Orders",
                    "Total_qty_sold": "Units Sold",
                    "Total_revenue": "Revenue (VND)",
                    "Avg_line_revenue": "Avg / Line (VND)",
                }
            ),
            hide_index=True,
            use_container_width=True,
            column_config={
                "Revenue (VND)": st.column_config.NumberColumn(format="%,.0f"),
                "Avg / Line (VND)": st.column_config.NumberColumn(format="%,.0f"),
            },
        )
    with right:
        st.bar_chart(df.set_index("Product_group")["Total_revenue"])


# ----------------------------------------------------------------------------
# Tab 2: Function 2.4 #1 - maximum bakeable quantity
# ----------------------------------------------------------------------------
RECIPE_DETAIL_SQL = """
    SELECT r.Ingredient_id,
           i.Name,
           i.Base_unit,
           i.Total_qty,
           r.Qty_per_unit,
           CAST(FLOOR(i.Total_qty / r.Qty_per_unit) AS INT) AS Units_possible
    FROM dbo.RECIPE_ITEM AS r
    JOIN dbo.INGREDIENT  AS i ON i.Ingredient_id = r.Ingredient_id
    WHERE r.Product_id = ?
    ORDER BY Units_possible, r.Ingredient_id;
"""


def tab_max_bakeable(conn_cfg: dict, df_products: pd.DataFrame, bypass: bool) -> None:
    st.subheader("Maximum Bakeable Quantity (`fn_MaxBakeableQty`)")
    st.caption(
        "Iterates over `RECIPE_ITEM` using a CURSOR, computes ⌊Stock / Qty_per_unit⌋ for each ingredient, "
        "and returns the bottleneck minimum. Helps verify capacity before recording a Fresh batch so Trigger 1 does not reject it."
    )

    product_id = product_picker(df_products, "fn1", bypass)
    planned = st.number_input("Planned Bake Quantity", min_value=1, value=20, step=1)
    run = st.button("▶️ Check Capacity", type="primary", use_container_width=True, key="run_fn1")

    if run:
        if not bypass and not product_id.strip():
            st.error("Input validation error: Product ID cannot be empty.")
        else:
            try:
                result = call_scalar_function(conn_cfg, "fn_MaxBakeableQty", (product_id.strip(),))
            except Exception as exc:
                st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
            else:
                err = func_error(result)
                if err:
                    st.error(f"❌ `fn_MaxBakeableQty` returned {int(result)}: {err}")
                else:
                    max_qty = int(result)
                    c1, c2 = st.columns(2)
                    c1.metric("Max Bakeable", f"{max_qty:,}")
                    c2.metric("Planned Quantity", f"{int(planned):,}")
                    if max_qty == 0:
                        st.error("Cannot bake: at least one required ingredient is out of stock.")
                    elif planned <= max_qty:
                        st.success(
                            f"✅ Sufficient ingredients for {int(planned):,} unit(s) "
                            f"(capacity remaining for {max_qty - int(planned):,} more)."
                        )
                    else:
                        st.warning(
                            f"⚠️ Insufficient ingredients: planned {int(planned):,} unit(s), "
                            f"maximum possible is {max_qty:,} (short for {int(planned) - max_qty:,} unit(s)). "
                            "Trigger 1 will reject this batch."
                        )

                    detail = fetch_dataframe(conn_cfg, RECIPE_DETAIL_SQL, (product_id.strip(),))
                    if not detail.empty:
                        detail["Need_for_plan"] = detail["Qty_per_unit"].astype(float) * int(planned)
                        detail["Enough"] = detail["Total_qty"].astype(float) >= detail["Need_for_plan"]
                        st.markdown(
                            f"**Recipe Breakdown** — bottleneck ingredient: "
                            f"`{detail.iloc[0]['Ingredient_id']} - {detail.iloc[0]['Name']}`"
                        )
                        st.dataframe(
                            detail.rename(
                                columns={
                                    "Ingredient_id": "Ingredient ID",
                                    "Name": "Ingredient",
                                    "Base_unit": "Unit",
                                    "Total_qty": "In Stock",
                                    "Qty_per_unit": "Qty / Unit",
                                    "Units_possible": "Max Units",
                                    "Need_for_plan": "Needed for Plan",
                                    "Enough": "Enough?",
                                }
                            ),
                            hide_index=True,
                            use_container_width=True,
                        )

    with st.expander("📋 View for all products"):
        try:
            df_all = fetch_dataframe(
                conn_cfg,
                "SELECT Product_id, Name, dbo.fn_MaxBakeableQty(Product_id) AS Result "
                "FROM dbo.PRODUCT ORDER BY Product_id;",
            )
        except Exception as exc:
            st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
            return
        df_all["Max Bakeable"] = df_all["Result"].apply(
            lambda v: "No recipe" if int(v) == -3 else f"{int(v):,}"
        )
        st.dataframe(
            df_all[["Product_id", "Name", "Max Bakeable"]].rename(
                columns={"Product_id": "Product ID", "Name": "Product Name"}
            ),
            hide_index=True,
            use_container_width=True,
        )


# ----------------------------------------------------------------------------
# Tab 3: Function 2.4 #2 - sell-through rate
# ----------------------------------------------------------------------------
def tab_sell_through(conn_cfg: dict, df_products: pd.DataFrame, bypass: bool) -> None:
    st.subheader("Product Sell-Through Rate (`fn_ProductSellThroughRate`)")
    st.caption(
        "Iterates over `DAILY_STOCK` batches within a date range using a CURSOR: "
        "rate = (Qty_sold + Qty_held) / Qty_made of **Fresh** batches. "
        "Surplus batches carry over prior stock so their Qty_made is not double-counted."
    )

    product_id = product_picker(df_products, "fn2", bypass)
    d_from, d_to = date_pair("fn2")
    run = st.button("▶️ Calculate Rate", type="primary", use_container_width=True, key="run_fn2")

    if run:
        client_err = None
        if not bypass:
            if not product_id.strip():
                client_err = "Product ID cannot be empty."
            elif d_from > d_to:
                client_err = "From Date must be ≤ To Date."
            elif (d_to - d_from).days > 366:
                client_err = "Date range cannot exceed 366 days."
        if client_err:
            st.error(f"Input validation error: {client_err}")
        else:
            try:
                result = call_scalar_function(
                    conn_cfg, "fn_ProductSellThroughRate", (product_id.strip(), d_from, d_to)
                )
            except Exception as exc:
                st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
            else:
                err = func_error(result)
                if err:
                    st.error(f"❌ `fn_ProductSellThroughRate` returned {int(result)}: {err}")
                else:
                    rate = float(result)
                    label, advice = classify_rate(rate)
                    c1, c2 = st.columns([1, 2])
                    c1.metric("Sell-Through Rate", f"{rate:.2f} %")
                    c2.markdown(f"### {label}\n{advice}")
                    st.progress(min(rate, 100.0) / 100.0)

    with st.expander("📋 Rank all products in the same date range"):
        rk_from, rk_to = date_pair("rank")
        if rk_from > rk_to:
            st.error("From Date must be ≤ To Date.")
            return
        if (rk_to - rk_from).days > 366:
            st.error("Date range cannot exceed 366 days.")
            return
        try:
            df_rank = fetch_dataframe(
                conn_cfg,
                "SELECT Product_id, Name, Product_group, "
                "dbo.fn_ProductSellThroughRate(Product_id, ?, ?) AS Rate "
                "FROM dbo.PRODUCT;",
                (rk_from, rk_to),
            )
        except Exception as exc:
            st.error(f"❌ SQL Server error: {extract_sql_error(exc)}")
            return
        df_rank["Rate"] = df_rank["Rate"].astype(float)
        no_data = df_rank[df_rank["Rate"] == -3]
        df_rank = df_rank[df_rank["Rate"] >= 0].sort_values("Rate", ascending=False)
        df_rank["Assessment"] = df_rank["Rate"].apply(lambda r: classify_rate(r)[0])
        st.dataframe(
            df_rank.rename(
                columns={
                    "Product_id": "Product ID",
                    "Name": "Product Name",
                    "Product_group": "Group",
                    "Rate": "Sell-Through Rate (%)",
                }
            ),
            hide_index=True,
            use_container_width=True,
            column_config={
                "Sell-Through Rate (%)": st.column_config.ProgressColumn(
                    format="%.2f %%", min_value=0, max_value=100
                ),
            },
        )
        if not no_data.empty:
            st.caption(
                "No Fresh batches in this date range: " + ", ".join(no_data["Product_id"].tolist())
            )


def main() -> None:
    st.set_page_config(
        page_title="Statistics & Cursor Functions (Section 3.3)",
        page_icon="📈",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    with st.sidebar:
        st.divider()
        bypass = st.checkbox(
            "🧪 Bypass UI validation (test SQL Server checks directly)",
            value=False,
            help="Allows manual Product IDs, reversed dates, or negative thresholds to verify SQL Server parameter validation.",
        )

    st.title("📈 Statistics & Advanced Lookup (Section 3.3 - Member 4)")
    st.caption(
        "Invokes revenue procedure `sp_RevenueByProductGroup` (Section 2.3) and two CURSOR functions "
        "`fn_MaxBakeableQty`, `fn_ProductSellThroughRate` (Section 2.4)."
    )

    try:
        df_products = load_products(conn_cfg)
    except Exception as exc:
        st.error(f"Failed to load product list: {extract_sql_error(exc)}")
        return

    t1, t2, t3 = st.tabs(
        [
            "📊 Revenue by Group",
            "🧁 Max Bakeable Qty",
            "📦 Sell-Through Rate",
        ]
    )
    with t1:
        tab_revenue(conn_cfg, bypass)
    with t2:
        tab_max_bakeable(conn_cfg, df_products, bypass)
    with t3:
        tab_sell_through(conn_cfg, df_products, bypass)


if __name__ == "__main__":
    main()
