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
        "Ứng dụng quản lý tiệm bánh ngọt (Assignment 2 — MS SQL Server `BakeryShopDB`). "
        "Chọn chức năng ở thanh điều hướng bên trái."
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
        st.success(f"Kết nối trực tiếp thành công tới SQL Server `{srv_name}` — Database `{db_name}`.")

        st.subheader("📊 Tình trạng dữ liệu hiện tại trong `BakeryShopDB`")
        cols = st.columns(4)
        for idx, row in counts_df.iterrows():
            with cols[idx % 4]:
                st.metric(label=row["TableName"], value=int(row["TotalRows"]))
    except Exception as exc:
        st.error(f"Không thể truy vấn thông tin CSDL: {extract_sql_error(exc)}")

    st.divider()
    st.subheader("🧭 Cấu trúc các màn hình (Phần 3)")
    c1, c2, c3 = st.columns(3)
    with c1:
        st.markdown(
            """
            **1. Quản lý Sản phẩm CRUD (Mục 3.1 — TV2)**
            - Thêm / Sửa / Xóa bảng `PRODUCT`.
            - Gọi trực tiếp `sp_InsertProduct`, `sp_UpdateProduct`, `sp_DeleteProduct` (Mục 2.1 của TV1).
            """
        )
    with c2:
        st.markdown(
            """
            **2. Danh sách & Tìm kiếm (Mục 3.2 — TV3)**
            - Tra cứu, lọc (`WHERE`/`HAVING`), sắp xếp qua Stored Procedure (Mục 2.3).
            - Cập nhật / Xóa trực tiếp trên danh sách qua SP 2.1.
            """
        )
    with c3:
        st.markdown(
            """
            **3. Thống kê & Hàm Cursor (Mục 3.3 — TV4)**
            - Hiển thị kết quả Procedure thống kê thứ 2 (Mục 2.3).
            - Gọi Function dùng `CURSOR` (Mục 2.4).
            """
        )


if __name__ == "__main__":
    main()
