"""
Assignment 2 - Bakery Shop Management System
Section 3.3 (TV4): Statistics & Advanced Lookup
  - Tab 1: dbo.sp_RevenueByProductGroup   (Section 2.3, Proc 2 - TV3)
  - Tab 2: dbo.fn_MaxBakeableQty          (Section 2.4, Function 1 - TV4)
  - Tab 3: dbo.fn_ProductSellThroughRate  (Section 2.4, Function 2 - TV4)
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
    "Hoàn thành (Completed)": "Completed",
    "Mới / đang chờ (New)": "New",
    "Đã hủy (Cancelled)": "Cancelled",
}

FUNC_ERRORS = {
    -1: "Mã sản phẩm không được để trống.",
    -2: "Mã sản phẩm không tồn tại trong bảng PRODUCT.",
    -3: "Không có dữ liệu để tính (sản phẩm chưa có công thức, hoặc không có mẻ Fresh nào trong khoảng ngày đã chọn).",
    -4: "Khoảng ngày không hợp lệ: phải nhập đủ 2 ngày và Từ ngày ≤ Đến ngày.",
    -5: "Khoảng ngày quá dài: tối đa 366 ngày.",
}

DEFAULT_FROM = dt.date(2026, 11, 29)
DEFAULT_TO = dt.date(2026, 11, 30)


def func_error(code) -> str | None:
    """Return the Vietnamese message for a negative function code, else None."""
    if code is None:
        return "Hàm trả về NULL (không xác định)."
    value = float(code)
    if value < 0:
        return FUNC_ERRORS.get(int(value), f"Mã lỗi không xác định: {value}")
    return None


def classify_rate(rate: float) -> tuple[str, str]:
    """Business interpretation of a sell-through rate."""
    if rate >= 70:
        return "🟢 Bán tốt", "Có thể tăng sản lượng mẻ Fresh."
    if rate >= 40:
        return "🟡 Trung bình", "Giữ nguyên sản lượng, theo dõi thêm."
    return "🔴 Bán chậm", "Nên giảm sản lượng để hạn chế bánh dư / hủy."


@st.cache_data(ttl=30, show_spinner=False)
def load_products(conn_cfg_items: tuple) -> pd.DataFrame:
    """Product list for the select boxes (read-only)."""
    return fetch_dataframe(
        dict(conn_cfg_items),
        "SELECT Product_id, Name, Product_group FROM dbo.PRODUCT ORDER BY Product_id;",
    )


def product_picker(df_products: pd.DataFrame, key: str, bypass: bool) -> str:
    """Select a product from the list, or type an ID by hand (to test validation)."""
    mode = "Chọn từ danh sách"
    if bypass:
        mode = st.radio(
            "Cách nhập mã sản phẩm",
            ["Chọn từ danh sách", "Nhập mã tay"],
            horizontal=True,
            key=f"{key}_mode",
        )
    if mode == "Nhập mã tay":
        return st.text_input("Mã sản phẩm", value="PRD999", key=f"{key}_manual")

    labels = {
        f"{r.Product_id} — {r.Name} ({r.Product_group})": r.Product_id
        for r in df_products.itertuples()
    }
    chosen = st.selectbox("Sản phẩm", list(labels), key=f"{key}_select")
    return labels[chosen]


def date_pair(key: str) -> tuple[dt.date | None, dt.date | None]:
    """Two separate date pickers (so From > To can be entered to test validation)."""
    c1, c2 = st.columns(2)
    d_from = c1.date_input("Từ ngày", value=DEFAULT_FROM, format="DD/MM/YYYY", key=f"{key}_from")
    d_to = c2.date_input("Đến ngày", value=DEFAULT_TO, format="DD/MM/YYYY", key=f"{key}_to")
    return d_from, d_to


# ----------------------------------------------------------------------------
# Tab 1: Procedure 2.3 #2 - revenue by product group
# ----------------------------------------------------------------------------
def tab_revenue(conn_cfg: dict, bypass: bool) -> None:
    st.subheader("Doanh thu theo nhóm sản phẩm (`sp_RevenueByProductGroup`)")
    st.caption(
        "JOIN PRODUCT – ORDER_ITEM – SALE_ORDER – DAILY_STOCK, gom nhóm theo `Product_group`. "
        "Khoảng ngày lọc theo ngày của mẻ bánh (`DAILY_STOCK.Stock_date`); "
        "doanh thu = tổng `Final_price` (trước giảm giá cấp đơn)."
    )

    with st.form("form_revenue"):
        use_date = st.checkbox("Lọc theo khoảng ngày", value=True)
        d_from, d_to = date_pair("rev")
        c1, c2, c3 = st.columns(3)
        status_label = c1.selectbox("Trạng thái đơn (WHERE)", list(STATUS_OPTIONS))
        min_revenue = c2.number_input(
            "Doanh thu tối thiểu (HAVING, đ)",
            min_value=-1_000_000.0 if bypass else 0.0,
            value=0.0,
            step=50_000.0,
        )
        min_orders = c3.number_input(
            "Số đơn tối thiểu (HAVING)",
            min_value=-10 if bypass else 0,
            value=1,
            step=1,
        )
        run = st.form_submit_button("▶️ Thống kê", type="primary", use_container_width=True)

    if not run:
        st.info("Chọn điều kiện lọc rồi bấm **Thống kê**.")
        return

    if use_date and not bypass and d_from > d_to:
        st.error("Lỗi dữ liệu đầu vào: Từ ngày phải ≤ Đến ngày.")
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
        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
        return

    if df.empty:
        st.warning("Không có nhóm sản phẩm nào thỏa điều kiện lọc (WHERE / HAVING).")
        return

    for col in ["Total_revenue", "Avg_line_revenue"]:
        df[col] = df[col].astype(float)
    df["Total_orders"] = df["Total_orders"].astype(int)
    df["Total_qty_sold"] = df["Total_qty_sold"].astype(int)

    m1, m2, m3 = st.columns(3)
    m1.metric("Tổng doanh thu", f"{df['Total_revenue'].sum():,.0f} đ")
    m2.metric("Số nhóm thỏa điều kiện", len(df))
    m3.metric("Tổng số lượng bán", f"{df['Total_qty_sold'].sum():,}")

    left, right = st.columns([1.3, 1])
    with left:
        st.dataframe(
            df.rename(
                columns={
                    "Product_group": "Nhóm sản phẩm",
                    "Total_orders": "Số đơn",
                    "Total_qty_sold": "SL bán",
                    "Total_revenue": "Doanh thu (đ)",
                    "Avg_line_revenue": "TB / dòng đơn (đ)",
                }
            ),
            hide_index=True,
            use_container_width=True,
            column_config={
                "Doanh thu (đ)": st.column_config.NumberColumn(format="%,.0f"),
                "TB / dòng đơn (đ)": st.column_config.NumberColumn(format="%,.0f"),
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
    st.subheader("Số bánh tối đa có thể nướng từ tồn kho (`fn_MaxBakeableQty`)")
    st.caption(
        "Hàm duyệt công thức (`RECIPE_ITEM`) bằng CURSOR, với mỗi nguyên liệu tính "
        "⌊Tồn kho / Định mức⌋ và lấy giá trị nhỏ nhất. Dùng để kiểm tra trước khi ghi nhận "
        "mẻ Fresh, tránh bị Trigger 1 từ chối vì thiếu nguyên liệu."
    )

    product_id = product_picker(df_products, "fn1", bypass)
    planned = st.number_input("Số lượng dự định nướng", min_value=1, value=20, step=1)
    run = st.button("▶️ Kiểm tra", type="primary", use_container_width=True, key="run_fn1")

    if run:
        if not bypass and not product_id.strip():
            st.error("Lỗi dữ liệu đầu vào: Mã sản phẩm không được để trống.")
        else:
            try:
                result = call_scalar_function(conn_cfg, "fn_MaxBakeableQty", (product_id.strip(),))
            except Exception as exc:
                st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
                result = None
            else:
                err = func_error(result)
                if err:
                    st.error(f"❌ `fn_MaxBakeableQty` trả về {int(result)}: {err}")
                else:
                    max_qty = int(result)
                    c1, c2 = st.columns(2)
                    c1.metric("Tối đa có thể nướng", f"{max_qty:,}")
                    c2.metric("Dự định nướng", f"{int(planned):,}")
                    if max_qty == 0:
                        st.error("Không thể nướng: có nguyên liệu đã hết hàng.")
                    elif planned <= max_qty:
                        st.success(
                            f"✅ Đủ nguyên liệu để nướng {int(planned):,} cái "
                            f"(còn có thể nướng thêm {max_qty - int(planned):,} cái nữa)."
                        )
                    else:
                        st.warning(
                            f"⚠️ Không đủ nguyên liệu: dự định {int(planned):,} cái nhưng chỉ nướng được "
                            f"tối đa {max_qty:,} cái (thiếu nguyên liệu cho {int(planned) - max_qty:,} cái). "
                            "Nếu ghi nhận mẻ này, Trigger 1 sẽ từ chối."
                        )

                    detail = fetch_dataframe(conn_cfg, RECIPE_DETAIL_SQL, (product_id.strip(),))
                    if not detail.empty:
                        detail["Need_for_plan"] = detail["Qty_per_unit"].astype(float) * int(planned)
                        detail["Enough"] = detail["Total_qty"].astype(float) >= detail["Need_for_plan"]
                        st.markdown(
                            f"**Chi tiết công thức** — nguyên liệu giới hạn: "
                            f"`{detail.iloc[0]['Ingredient_id']} - {detail.iloc[0]['Name']}`"
                        )
                        st.dataframe(
                            detail.rename(
                                columns={
                                    "Ingredient_id": "Mã NL",
                                    "Name": "Nguyên liệu",
                                    "Base_unit": "ĐV",
                                    "Total_qty": "Tồn kho",
                                    "Qty_per_unit": "Định mức / cái",
                                    "Units_possible": "Đủ cho (cái)",
                                    "Need_for_plan": "Cần cho dự định",
                                    "Enough": "Đủ?",
                                }
                            ),
                            hide_index=True,
                            use_container_width=True,
                        )

    with st.expander("📋 Xem cho tất cả sản phẩm"):
        try:
            df_all = fetch_dataframe(
                conn_cfg,
                "SELECT Product_id, Name, dbo.fn_MaxBakeableQty(Product_id) AS Result "
                "FROM dbo.PRODUCT ORDER BY Product_id;",
            )
        except Exception as exc:
            st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
            return
        df_all["Tối đa có thể nướng"] = df_all["Result"].apply(
            lambda v: "Không có công thức" if int(v) == -3 else f"{int(v):,}"
        )
        st.dataframe(
            df_all[["Product_id", "Name", "Tối đa có thể nướng"]].rename(
                columns={"Product_id": "Mã SP", "Name": "Tên sản phẩm"}
            ),
            hide_index=True,
            use_container_width=True,
        )


# ----------------------------------------------------------------------------
# Tab 3: Function 2.4 #2 - sell-through rate
# ----------------------------------------------------------------------------
def tab_sell_through(conn_cfg: dict, df_products: pd.DataFrame, bypass: bool) -> None:
    st.subheader("Tỷ lệ bán hết của sản phẩm (`fn_ProductSellThroughRate`)")
    st.caption(
        "Hàm duyệt các mẻ `DAILY_STOCK` trong khoảng ngày bằng CURSOR: "
        "tỷ lệ = (đã bán + đang giữ cho khách đặt) / số làm ra của các mẻ **Fresh**. "
        "Mẻ Surplus là bánh dư chuyển từ hôm trước nên không cộng lại vào số làm ra."
    )

    product_id = product_picker(df_products, "fn2", bypass)
    d_from, d_to = date_pair("fn2")
    run = st.button("▶️ Tính tỷ lệ", type="primary", use_container_width=True, key="run_fn2")

    if run:
        client_err = None
        if not bypass:
            if not product_id.strip():
                client_err = "Mã sản phẩm không được để trống."
            elif d_from > d_to:
                client_err = "Từ ngày phải ≤ Đến ngày."
            elif (d_to - d_from).days > 366:
                client_err = "Khoảng ngày tối đa 366 ngày."
        if client_err:
            st.error(f"Lỗi dữ liệu đầu vào: {client_err}")
        else:
            try:
                result = call_scalar_function(
                    conn_cfg, "fn_ProductSellThroughRate", (product_id.strip(), d_from, d_to)
                )
            except Exception as exc:
                st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
            else:
                err = func_error(result)
                if err:
                    st.error(f"❌ `fn_ProductSellThroughRate` trả về {int(result)}: {err}")
                else:
                    rate = float(result)
                    label, advice = classify_rate(rate)
                    c1, c2 = st.columns([1, 2])
                    c1.metric("Tỷ lệ bán hết", f"{rate:.2f} %")
                    c2.markdown(f"### {label}\n{advice}")
                    st.progress(min(rate, 100.0) / 100.0)

    with st.expander("📋 Xếp hạng tất cả sản phẩm trong cùng khoảng ngày"):
        rk_from, rk_to = date_pair("rank")
        if rk_from > rk_to:
            st.error("Từ ngày phải ≤ Đến ngày.")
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
            st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
            return
        df_rank["Rate"] = df_rank["Rate"].astype(float)
        no_data = df_rank[df_rank["Rate"] < 0]
        df_rank = df_rank[df_rank["Rate"] >= 0].sort_values("Rate", ascending=False)
        df_rank["Đánh giá"] = df_rank["Rate"].apply(lambda r: classify_rate(r)[0])
        st.dataframe(
            df_rank.rename(
                columns={
                    "Product_id": "Mã SP",
                    "Name": "Tên sản phẩm",
                    "Product_group": "Nhóm",
                    "Rate": "Tỷ lệ bán hết (%)",
                }
            ),
            hide_index=True,
            use_container_width=True,
            column_config={
                "Tỷ lệ bán hết (%)": st.column_config.ProgressColumn(
                    format="%.2f %%", min_value=0, max_value=100
                ),
            },
        )
        if not no_data.empty:
            st.caption(
                "Không có mẻ Fresh trong khoảng ngày: " + ", ".join(no_data["Product_id"].tolist())
            )


def main() -> None:
    st.set_page_config(
        page_title="Thống kê & Hàm Cursor (Mục 3.3)",
        page_icon="📈",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    with st.sidebar:
        st.divider()
        bypass = st.checkbox(
            "🧪 Bỏ qua kiểm tra ở UI (test validate trực tiếp trong SQL Server)",
            value=False,
            help="Cho phép nhập mã sản phẩm tay, ngày ngược, ngưỡng âm... để chứng minh "
            "thủ tục / hàm tự kiểm tra tham số đầu vào.",
        )

    st.title("📈 Thống kê & Tra cứu nâng cao (Mục 3.3 - TV4)")
    st.caption(
        "Gọi thủ tục thống kê `sp_RevenueByProductGroup` (Mục 2.3) và 2 hàm dùng CURSOR "
        "`fn_MaxBakeableQty`, `fn_ProductSellThroughRate` (Mục 2.4)."
    )

    try:
        df_products = load_products(tuple(sorted(conn_cfg.items())))
    except Exception as exc:
        st.error(f"Lỗi tải danh sách sản phẩm: {extract_sql_error(exc)}")
        return

    t1, t2, t3 = st.tabs(
        [
            "📊 Doanh thu theo nhóm ",
            "🧁 Số bánh tối đa ",
            "📦 Tỷ lệ bán hết ",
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
