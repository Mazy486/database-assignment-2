"""
Assignment 2 - Bakery Shop Management System
Section 3.3 (TV4): Advanced Analytics Procedure (2.3 #2) & Cursor Function (2.4)
Template scaffold ready for TV4 to wire stored procedure and scalar function calls.
"""

import streamlit as st

from db_connection import (
    call_scalar_function,
    exec_query_proc,
    extract_sql_error,
)
from ui_shared import render_connection_sidebar


def main() -> None:
    st.set_page_config(
        page_title="Thống kê & Hàm Cursor (Mục 3.3)",
        page_icon="📈",
        layout="wide",
    )

    conn_cfg = render_connection_sidebar()

    st.title("📈 Thống kê & Tra cứu nâng cao (Mục 3.3 - TV4)")
    st.info(
        "📌 **Khung tích hợp cho TV4:** Dùng `exec_query_proc(conn_cfg, '<proc_2_3_so_2>', (...))` "
        "cho phần 1 và `call_scalar_function(conn_cfg, '<func_2_4>', (...))` cho phần 2."
    )

    tab_proc, tab_func = st.tabs(
        ["📊 Thủ tục thống kê (Mục 2.3 #2)", "🧮 Hàm dùng Cursor (Mục 2.4)"]
    )

    with tab_proc:
        st.subheader("Gọi Stored Procedure tổng hợp (`GROUP BY` / `HAVING`)")
        proc_name = st.text_input(
            "Tên Stored Procedure (Mục 2.3 #2)",
            placeholder="VD: sp_ReportProductRevenue",
        )
        min_threshold = st.number_input("Ngưỡng lọc HAVING (tùy chọn)", min_value=0.0, value=0.0)
        if st.button("▶️ Chạy Procedure thống kê", disabled=not proc_name.strip()):
            try:
                df_res = exec_query_proc(conn_cfg, proc_name.strip(), (min_threshold,))
                st.dataframe(df_res, use_container_width=True, hide_index=True)
            except Exception as exc:
                st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")

    with tab_func:
        st.subheader("Gọi Function dùng `CURSOR` (Mục 2.4)")
        func_name = st.text_input(
            "Tên Function (Mục 2.4)",
            placeholder="VD: fn_MaxBakeableQuantity",
        )
        input_id = st.text_input("Tham số đầu vào (VD: Mã SP / Mã NV)", value="PRD001")
        if st.button("▶️ Gọi Function", disabled=not func_name.strip()):
            try:
                result = call_scalar_function(
                    conn_cfg, func_name.strip(), (input_id.strip(),)
                )
                st.metric(label=f"Kết quả `dbo.{func_name.strip()}`", value=str(result))
            except Exception as exc:
                st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")


if __name__ == "__main__":
    main()
