"""
Assignment 2 - Bakery Shop Management System
Section 3.2 (TV3): Product List, Search, Filter, Sort & Inline Update/Delete
Template scaffold ready for TV3 to plug in Section 2.3 query procedure(s)
while invoking TV1's sp_UpdateProduct and sp_DeleteProduct for modifications.
"""

import streamlit as st

from db_connection import (
    exec_non_query_proc,
    exec_query_proc,
    extract_sql_error,
    fetch_dataframe,
)
from ui_shared import render_connection_sidebar


def main() -> None:
    st.set_page_config(
        page_title="Danh sách & Tìm kiếm (Mục 3.2)",
        page_icon="🔍",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    st.title("🔍 Danh sách, Tìm kiếm & Sửa/Xóa trực tiếp (Mục 3.2 - TV3)")
    st.info(
        "📌 **Khung tích hợp cho TV3:** Sau khi hoàn thiện Stored Procedure truy vấn ở **Mục 2.3**, "
        "TV3 thay câu truy vấn mẫu bên dưới bằng `exec_query_proc(conn_cfg, '<ten_proc_2_3>', (...))` "
        "và giữ nguyên phần gọi `sp_UpdateProduct` / `sp_DeleteProduct` cho thao tác Sửa/Xóa."
    )

    with st.expander("Bộ lọc & Sắp xếp (tham số truyền vào Proc 2.3)", expanded=True):
        c1, c2, c3 = st.columns(3)
        with c1:
            keyword = st.text_input("Từ khóa tên sản phẩm", placeholder="VD: Bánh")
        with c2:
            product_group = st.selectbox(
                "Nhóm sản phẩm",
                ["Tất cả", "Bánh mì", "Bánh ngọt", "Bánh kem", "Thức uống"],
            )
        with c3:
            sort_by = st.selectbox(
                "Sắp xếp theo",
                ["Mã SP (tăng dần)", "Giá bán (tăng dần)", "Giá bán (giảm dần)"],
            )

    # Preview fallback query until TV3 connects Section 2.3 procedure via exec_query_proc()
    order_clause = {
        "Mã SP (tăng dần)": "p.Product_id ASC",
        "Giá bán (tăng dần)": "p.List_price ASC",
        "Giá bán (giảm dần)": "p.List_price DESC",
    }[sort_by]

    try:
        df = fetch_dataframe(
            conn_cfg,
            f"""
            SELECT
                p.Product_id,
                p.Name,
                p.Unit,
                p.Product_group,
                p.List_price
            FROM dbo.PRODUCT AS p
            WHERE (? = N'' OR p.Name LIKE N'%' + ? + N'%')
              AND (? = N'Tất cả' OR p.Product_group = ?)
            ORDER BY {order_clause};
            """,
            (keyword.strip(), keyword.strip(), product_group, product_group),
        )
    except Exception as exc:
        st.error(f"Lỗi truy vấn dữ liệu: {extract_sql_error(exc)}")
        return

    st.dataframe(df, use_container_width=True, hide_index=True)

    # Keep reference to exec_query_proc for TV3 convenience
    _ = exec_query_proc

    if not df.empty:
        st.subheader("⚡ Thao tác nhanh trên dòng đã chọn (gọi SP Mục 2.1 của TV1)")
        selected_id = st.selectbox("Chọn Mã SP", df["Product_id"].tolist())
        row = df[df["Product_id"] == selected_id].iloc[0]

        c_edit, c_del = st.columns([2, 1])
        with c_edit:
            with st.form("inline_edit_form"):
                new_price = st.number_input(
                    "Cập nhật nhanh Giá bán (VNĐ)",
                    min_value=0.0,
                    value=float(row["List_price"]),
                    step=1000.0,
                )
                if st.form_submit_button("✏️ Cập nhật qua `sp_UpdateProduct`"):
                    try:
                        exec_non_query_proc(
                            conn_cfg,
                            "sp_UpdateProduct",
                            (
                                row["Product_id"],
                                row["Name"],
                                row["Unit"],
                                row["Product_group"],
                                float(new_price),
                            ),
                        )
                        st.success(f"Đã cập nhật giá `{row['Product_id']}`!")
                        st.rerun()
                    except Exception as exc:
                        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")
        with c_del:
            st.write("")
            st.write("")
            if st.button("🗑️ Xóa qua `sp_DeleteProduct`", use_container_width=True):
                try:
                    exec_non_query_proc(
                        conn_cfg, "sp_DeleteProduct", (row["Product_id"],)
                    )
                    st.success(f"Đã xóa `{row['Product_id']}`!")
                    st.rerun()
                except Exception as exc:
                    st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")


if __name__ == "__main__":
    main()
