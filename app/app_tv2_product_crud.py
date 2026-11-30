"""
Assignment 2 - Bakery Shop Management System
Section 3.1 (TV2): Product Management UI (Insert / Update / Delete)
All DML operations strictly invoke Section 2.1 Stored Procedures:
  - dbo.sp_InsertProduct
  - dbo.sp_UpdateProduct
  - dbo.sp_DeleteProduct
"""

import pandas as pd
import pyodbc
import streamlit as st

from db_connection import extract_sql_error, get_connection


UNIT_OPTIONS = ["Cái", "Ổ", "Hộp", "Ly", "Phần", "Gói"]
GROUP_OPTIONS = ["Bánh mì", "Bánh ngọt", "Bánh kem", "Thức uống"]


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
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(query)
        cols = [desc[0] for desc in cur.description]
        rows = [tuple(r) for r in cur.fetchall()]
    return pd.DataFrame(rows, columns=cols)


def suggest_next_product_id(df: pd.DataFrame) -> str:
    """Suggest next sequential PRDxxx code based on existing PRODUCT IDs."""
    max_num = 0
    if not df.empty:
        for pid in df["Product_id"].astype(str):
            if pid.startswith("PRD") and pid[3:].isdigit():
                max_num = max(max_num, int(pid[3:]))
    return f"PRD{max_num + 1:03d}"


def call_insert_product(
    conn_cfg: dict,
    product_id: str,
    name: str,
    unit: str,
    product_group: str,
    list_price: float,
) -> None:
    """Invoke sp_InsertProduct via pyodbc."""
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(
            "EXEC dbo.sp_InsertProduct ?, ?, ?, ?, ?",
            (product_id, name, unit, product_group, list_price),
        )
        conn.commit()


def call_update_product(
    conn_cfg: dict,
    product_id: str,
    name: str,
    unit: str,
    product_group: str,
    list_price: float,
) -> None:
    """Invoke sp_UpdateProduct via pyodbc."""
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute(
            "EXEC dbo.sp_UpdateProduct ?, ?, ?, ?, ?",
            (product_id, name, unit, product_group, list_price),
        )
        conn.commit()


def call_delete_product(conn_cfg: dict, product_id: str) -> None:
    """Invoke sp_DeleteProduct via pyodbc."""
    with get_connection(**conn_cfg) as conn:
        cur = conn.cursor()
        cur.execute("EXEC dbo.sp_DeleteProduct ?", (product_id,))
        conn.commit()


def validate_client_inputs(
    product_id: str, name: str, list_price: float
) -> str | None:
    """Return a clear Vietnamese error string if basic client validation fails."""
    if not product_id.strip():
        return "Mã sản phẩm không được để trống."
    if len(name.strip()) < 3 or len(name.strip()) > 120:
        return "Tên sản phẩm phải dài từ 3 đến 120 ký tự."
    if list_price <= 0 or list_price > 5_000_000:
        return "Giá bán niêm yết phải > 0 và ≤ 5.000.000 VNĐ."
    return None


def main() -> None:
    st.set_page_config(
        page_title="Bakery Shop - Quản lý Sản phẩm (Mục 3.1)",
        page_icon="🥐",
        layout="wide",
    )

    st.title("🥐 Quản lý Danh mục Sản phẩm (Mục 3.1 - TV2)")
    st.caption(
        "Kết nối trực tiếp MS SQL Server (`BakeryShopDB`) và gọi Stored Procedures "
        "`sp_InsertProduct`, `sp_UpdateProduct`, `sp_DeleteProduct`."
    )

    # Sidebar: Database connection & demo mode settings
    with st.sidebar:
        st.header("🔌 Kết nối CSDL")
        server = st.text_input("SQL Server", value=r".\SQLEXPRESS")
        database = st.text_input("Database", value="BakeryShopDB")
        auth_mode = st.radio(
            "Xác thực", ["Windows Authentication", "SQL Server Login (sa)"]
        )
        username = None
        password = None
        use_win_auth = auth_mode == "Windows Authentication"
        if not use_win_auth:
            username = st.text_input("Username", value="sa")
            password = st.text_input("Password", type="password", value="Bakery@2026")

        st.divider()
        bypass_client_check = st.checkbox(
            "🧪 Bỏ qua kiểm tra ở UI (test lỗi trực tiếp từ SP trong SQL Server)",
            value=False,
            help="Bật tùy chọn này khi demo vấn đáp để chứng minh Stored Procedure ở SQL Server tự bắt lỗi và ném THROW.",
        )

    conn_cfg = {
        "server": server,
        "database": database,
        "use_windows_auth": use_win_auth,
        "username": username,
        "password": password,
    }

    # Load product catalog
    try:
        df_products = fetch_products(conn_cfg)
        st.sidebar.success(f"Đã kết nối! ({len(df_products)} sản phẩm)")
    except Exception as exc:
        st.sidebar.error("Không thể kết nối CSDL")
        st.error(f"Lỗi kết nối tới SQL Server: {extract_sql_error(exc)}")
        return

    col_left, col_right = st.columns([1.05, 1.25], gap="large")

    with col_left:
        tab_add, tab_edit, tab_del = st.tabs(
            ["➕ Thêm mới", "✏️ Cập nhật", "🗑️ Xóa sản phẩm"]
        )

        # ------------------------------------------------------------------
        # TAB 1: INSERT PRODUCT (sp_InsertProduct)
        # ------------------------------------------------------------------
        with tab_add:
            st.subheader("Thêm sản phẩm mới (`sp_InsertProduct`)")
            suggested_id = suggest_next_product_id(df_products)
            with st.form("form_insert_product", clear_on_submit=False):
                new_id = st.text_input("Mã sản phẩm (Product_id)", value=suggested_id)
                new_name = st.text_input(
                    "Tên bánh / thức uống", placeholder="VD: Bánh su kem vani"
                )
                c1, c2 = st.columns(2)
                with c1:
                    new_unit = st.selectbox("Đơn vị tính", UNIT_OPTIONS)
                with c2:
                    new_group = st.selectbox("Nhóm sản phẩm", GROUP_OPTIONS)
                min_val = -100000.0 if bypass_client_check else 1000.0
                new_price = st.number_input(
                    "Giá niêm yết (VNĐ)",
                    min_value=min_val,
                    max_value=10_000_000.0,
                    value=35000.0,
                    step=1000.0,
                    format="%.2f",
                )
                submitted_add = st.form_submit_button(
                    "💾 Thêm sản phẩm", type="primary", use_container_width=True
                )

            if submitted_add:
                client_err = (
                    None
                    if bypass_client_check
                    else validate_client_inputs(new_id, new_name, new_price)
                )
                if client_err:
                    st.error(f"Lỗi dữ liệu đầu vào: {client_err}")
                else:
                    try:
                        call_insert_product(
                            conn_cfg,
                            new_id.strip(),
                            new_name.strip(),
                            new_unit,
                            new_group,
                            float(new_price),
                        )
                        st.success(
                            f"Đã thêm thành công sản phẩm **{new_id.strip()} - {new_name.strip()}** qua `sp_InsertProduct`!"
                        )
                        st.rerun()
                    except (pyodbc.Error, Exception) as exc:
                        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")

        # ------------------------------------------------------------------
        # TAB 2: UPDATE PRODUCT (sp_UpdateProduct)
        # ------------------------------------------------------------------
        with tab_edit:
            st.subheader("Cập nhật sản phẩm (`sp_UpdateProduct`)")
            if df_products.empty:
                st.info("Chưa có sản phẩm nào trong bảng PRODUCT.")
            else:
                options_edit = {
                    f"{row['Product_id']} — {row['Name']}": row
                    for _, row in df_products.iterrows()
                }
                selected_label = st.selectbox(
                    "Chọn sản phẩm cần sửa",
                    list(options_edit.keys()),
                    key="edit_select",
                )
                sel = options_edit[selected_label]

                with st.form("form_update_product"):
                    st.text_input(
                        "Mã sản phẩm", value=sel["Product_id"], disabled=True
                    )
                    upd_name = st.text_input("Tên sản phẩm", value=sel["Name"])
                    c1, c2 = st.columns(2)
                    with c1:
                        unit_idx = (
                            UNIT_OPTIONS.index(sel["Unit"])
                            if sel["Unit"] in UNIT_OPTIONS
                            else 0
                        )
                        upd_unit = st.selectbox(
                            "Đơn vị tính", UNIT_OPTIONS, index=unit_idx
                        )
                    with c2:
                        grp_idx = (
                            GROUP_OPTIONS.index(sel["Product_group"])
                            if sel["Product_group"] in GROUP_OPTIONS
                            else 0
                        )
                        upd_group = st.selectbox(
                            "Nhóm sản phẩm", GROUP_OPTIONS, index=grp_idx
                        )
                    min_upd_val = -100000.0 if bypass_client_check else 1000.0
                    upd_price = st.number_input(
                        "Giá niêm yết (VNĐ)",
                        min_value=min_upd_val,
                        max_value=10_000_000.0,
                        value=float(sel["List_price"]),
                        step=1000.0,
                        format="%.2f",
                    )
                    submitted_upd = st.form_submit_button(
                        "✅ Lưu cập nhật", type="primary", use_container_width=True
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
                        st.error(f"Lỗi dữ liệu đầu vào: {client_err}")
                    else:
                        try:
                            call_update_product(
                                conn_cfg,
                                sel["Product_id"],
                                upd_name.strip(),
                                upd_unit,
                                upd_group,
                                float(upd_price),
                            )
                            st.success(
                                f"Đã cập nhật thành công sản phẩm **{sel['Product_id']}** qua `sp_UpdateProduct`!"
                            )
                            st.rerun()
                        except (pyodbc.Error, Exception) as exc:
                            st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")

        # ------------------------------------------------------------------
        # TAB 3: DELETE PRODUCT (sp_DeleteProduct)
        # ------------------------------------------------------------------
        with tab_del:
            st.subheader("Xóa sản phẩm (`sp_DeleteProduct`)")
            st.caption(
                "Quy tắc nghiệp vụ: Chỉ cho phép xóa khi sản phẩm chưa có lịch sử mẻ nướng (`DAILY_STOCK`) "
                "và chưa phát sinh dòng đơn hàng (`ORDER_ITEM`)."
            )
            if df_products.empty:
                st.info("Chưa có sản phẩm nào để xóa.")
            else:
                options_del = {
                    f"{row['Product_id']} — {row['Name']} (Mẻ nướng: {row['StockBatchCount']}, Đơn: {row['OrderLineCount']})": row
                    for _, row in df_products.iterrows()
                }
                del_label = st.selectbox(
                    "Chọn sản phẩm cần xóa",
                    list(options_del.keys()),
                    key="delete_select",
                )
                del_row = options_del[del_label]

                if del_row["StockBatchCount"] > 0 or del_row["OrderLineCount"] > 0:
                    st.warning(
                        "⚠️ Sản phẩm này đã có dữ liệu phát sinh trong `DAILY_STOCK` hoặc `ORDER_ITEM`. "
                        "Bạn vẫn có thể nhấn Xóa để kiểm tra `sp_DeleteProduct` từ chối và báo lỗi từ CSDL."
                    )

                confirm_del = st.checkbox(
                    f"Tôi xác nhận muốn xóa sản phẩm `{del_row['Product_id']} - {del_row['Name']}`"
                )
                if st.button(
                    "🗑️ Xóa sản phẩm",
                    type="secondary",
                    disabled=not confirm_del,
                    use_container_width=True,
                ):
                    try:
                        call_delete_product(conn_cfg, del_row["Product_id"])
                        st.success(
                            f"Đã xóa sản phẩm **{del_row['Product_id']} - {del_row['Name']}** qua `sp_DeleteProduct`!"
                        )
                        st.rerun()
                    except (pyodbc.Error, Exception) as exc:
                        st.error(f"❌ Lỗi từ SQL Server: {extract_sql_error(exc)}")

    with col_right:
        st.subheader("📋 Danh sách sản phẩm hiện tại (`dbo.PRODUCT`)")
        display_df = df_products.rename(
            columns={
                "Product_id": "Mã SP",
                "Name": "Tên sản phẩm",
                "Unit": "Đơn vị",
                "Product_group": "Nhóm",
                "List_price": "Giá bán (VNĐ)",
                "StockBatchCount": "Số mẻ nướng",
                "OrderLineCount": "Số dòng đơn",
            }
        )
        st.dataframe(
            display_df,
            use_container_width=True,
            hide_index=True,
            column_config={
                "Giá bán (VNĐ)": st.column_config.NumberColumn(format="%,.0f đ"),
            },
        )


if __name__ == "__main__":
    main()
