"""
Assignment 2 - Bakery Shop Management System
Section 3.2 (TV3): Product List, Search, Filter, Sort & Inline Update/Delete
  - Search : dbo.sp_SearchProductStock   (Section 2.3, Proc 1 - TV3)
  - Update : dbo.sp_UpdateProduct        (Section 2.1 - TV1)
  - Delete : dbo.sp_DeleteProduct        (Section 2.1 - TV1)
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

UNIT_OPTIONS = ["Cái", "Ổ", "Hộp", "Ly", "Phần", "Gói"]
GROUP_OPTIONS = ["Bánh mì", "Bánh ngọt", "Bánh kem", "Thức uống"]
SORT_OPTIONS = {
    "Tên sản phẩm": "name",
    "Giá bán": "price",
    "Nhóm sản phẩm": "group",
    "Ngày làm bánh": "date",
}
COL_WIDTHS = [1, 3, 0.9, 1.4, 1.4, 1.1, 1.5, 1.1, 0.9, 0.9, 0.7, 0.7]
COL_HEADS = ["Mã SP", "Tên", "ĐV", "Nhóm", "Giá (đ)", "Mã mẻ", "Ngày", "Loại", "Làm", "Bán", "", ""]


def opt_index(options: list[str], value: str) -> tuple[list[str], int]:
    """Make sure a DB value that is not in the preset options can still be selected."""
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
        page_title="Danh sách & Tìm kiếm (Mục 3.2)",
        page_icon="🔍",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    st.title("🔍 Danh sách, Tìm kiếm & Sửa/Xóa trực tiếp (Mục 3.2 - TV3)")
    st.caption(
        "Tìm kiếm qua `sp_SearchProductStock` (Mục 2.3). Nút ✏️ / 🗑️ trên từng dòng gọi "
        "`sp_UpdateProduct` / `sp_DeleteProduct` (Mục 2.1)."
    )

    # ------------------------------------------------------------------
    # Filters -> parameters of sp_SearchProductStock
    # ------------------------------------------------------------------
    with st.expander("Bộ lọc & Sắp xếp (tham số của `sp_SearchProductStock`)", expanded=True):
        c1, c2, c3, c4 = st.columns([2, 1.5, 1.5, 1])
        keyword = c1.text_input("Từ khóa tên sản phẩm", placeholder="VD: Bánh mì")
        group_label = c2.selectbox("Nhóm sản phẩm", ["Tất cả"] + GROUP_OPTIONS)
        sort_label = c3.selectbox("Sắp xếp theo", list(SORT_OPTIONS))
        desc = c4.checkbox("Giảm dần")

        c5, c6, c7 = st.columns([1, 1, 2])
        min_price = c5.number_input("Giá từ (đ)", min_value=0.0, value=0.0, step=1000.0)
        max_price = c6.number_input("Giá đến (đ, 0 = không giới hạn)", min_value=0.0, value=0.0, step=1000.0)
        use_date = c7.checkbox("Lọc theo ngày làm bánh (DAILY_STOCK)")
        date_range = st.date_input(
            "Khoảng ngày",
            value=(dt.date(2026, 11, 29), dt.date(2026, 11, 30)),
            disabled=not use_date,
        )
        bypass = st.checkbox(
            "🧪 Cho phép nhập sai (test lỗi trực tiếp từ SP, ví dụ giá từ > giá đến)", value=False
        )

    from_date = to_date = None
    if use_date and isinstance(date_range, (tuple, list)) and len(date_range) == 2:
        from_date, to_date = date_range

    # Light client check (the procedure validates again and throws 50031-50034)
    if not bypass and max_price and min_price > max_price:
        st.error("Giá từ phải ≤ giá đến.")
        st.stop()

    # Order MUST match the parameter order of dbo.sp_SearchProductStock
    params = (
        keyword.strip() or None,
        None if group_label == "Tất cả" else group_label,
        float(min_price) if min_price else None,
        float(max_price) if max_price else None,
        from_date,
        to_date,
        SORT_OPTIONS[sort_label],
        1 if desc else 0,
    )

    try:
        df = exec_query_proc(conn_cfg, "sp_SearchProductStock", params)
    except Exception as exc:
        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
        st.stop()

    show_flash()

    if df.empty:
        st.info("Không có sản phẩm phù hợp với bộ lọc.")
        return

    st.caption(f"{len(df)} dòng kết quả — {df['Product_id'].nunique()} sản phẩm")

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
                st.subheader(f"✏️ Sửa sản phẩm `{editing}` (`sp_UpdateProduct`)")
                with st.form("inline_edit_form"):
                    name = st.text_input("Tên sản phẩm", value=row["Name"])
                    e1, e2, e3 = st.columns(3)
                    units, u_idx = opt_index(UNIT_OPTIONS, row["Unit"])
                    groups, g_idx = opt_index(GROUP_OPTIONS, row["Product_group"])
                    unit = e1.selectbox("Đơn vị tính", units, index=u_idx)
                    pgroup = e2.selectbox("Nhóm sản phẩm", groups, index=g_idx)
                    price = e3.number_input(
                        "Giá niêm yết (VNĐ)",
                        min_value=-100000.0 if bypass else 1000.0,
                        max_value=10_000_000.0,
                        value=float(row["List_price"]),
                        step=1000.0,
                    )
                    b1, b2 = st.columns(2)
                    save = b1.form_submit_button("✅ Lưu", type="primary", use_container_width=True)
                    cancel = b2.form_submit_button("Hủy", use_container_width=True)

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
                        st.session_state["flash_32"] = ("ok", f"Đã cập nhật sản phẩm {editing} qua `sp_UpdateProduct`.")
                        st.session_state.pop("editing_32")
                        st.rerun()
                    except Exception as exc:
                        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")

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

        if cols[10].button("✏️", key=f"edit_{i}", help="Sửa sản phẩm"):
            st.session_state["editing_32"] = pid
            st.rerun()

        if pending == (i, pid):
            if cols[11].button("✔️", key=f"yes_{i}", help="Xác nhận xóa"):
                st.session_state.pop("confirm_delete_32")
                try:
                    exec_non_query_proc(conn_cfg, "sp_DeleteProduct", (pid,))
                    st.session_state["flash_32"] = ("ok", f"Đã xóa sản phẩm {pid} qua `sp_DeleteProduct`.")
                except Exception as exc:
                    st.session_state["flash_32"] = ("err", f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
                st.rerun()
        elif cols[11].button("🗑️", key=f"del_{i}", help="Xóa sản phẩm"):
            st.session_state["confirm_delete_32"] = (i, pid)
            st.rerun()

    if pending:
        st.warning(f"Bấm ✔️ ở dòng `{pending[1]}` để xác nhận xóa (hoặc bấm 🗑️ ở dòng khác để đổi lựa chọn).")


if __name__ == "__main__":
    main()