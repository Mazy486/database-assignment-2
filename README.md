# Bakery Shop Management System — Database Assignment 2

Hệ thống quản lý tiệm bánh ngọt (**BakeryShopDB**) sử dụng **MS SQL Server** và giao diện **Python + Streamlit (`pyodbc`)**.

---

## 1. Cấu trúc thư mục

```text
database-assignment-2/
├── sql/
│   ├── schema_database.sql                       # DDL tạo DB BakeryShopDB & 20 bảng
│   ├── 02_insert_sample_data_part1_tv2.sql       # Dữ liệu mẫu 10 bảng đầu (TV2)
│   ├── 02_insert_sample_data_part2_tv3.sql       # Dữ liệu mẫu 10 bảng sau (TV3)
│   ├── 02_sp_product_crud_contract_tv1_draft.sql # Bản khung tham chiếu ban đầu (TV2)
│   ├── procedures_product.sql                    # 3 Stored Procedures CRUD PRODUCT (Mục 2.1 - TV1)
│   ├── 03_triggers_tv2.sql                       # 2 bộ Triggers (Mục 2.2 - TV2)
│   ├── 03_test_triggers_tv2.sql                  # Script kiểm thử tự động 2 Triggers (TV2)
│   ├── 04_procedures_query_tv3.sql               # 2 Stored Procedures truy vấn (Mục 2.3 - TV3)
│   └── 05_functions_tv4.sql                      # 2 Functions dùng Cursor (Mục 2.4 - TV4)
├── app/
│   ├── Home.py                                   # Trang chủ & Dashboard kiểm tra kết nối DB
│   ├── db_connection.py                          # Module kết nối MS SQL Server & helper gọi SP/Function
│   ├── ui_shared.py                              # Sidebar cấu hình kết nối dùng chung qua các trang
│   └── pages/
│       ├── 1_San_Pham_CRUD.py                    # Giao diện Thêm/Sửa/Xóa PRODUCT (Mục 3.1 - TV2)
│       ├── 2_Danh_Sach_Tim_Kiem.py               # Khung giao diện Danh sách & Tìm kiếm (Mục 3.2 - TV3)
│       └── 3_Thong_Ke_Ham.py                     # Khung giao diện Thống kê & Hàm Cursor (Mục 3.3 - TV4)
├── requirements.txt
├── .gitignore
└── README.md
```

---

## 2. Yêu cầu môi trường

- **MS SQL Server 2019 / 2022** (ví dụ `.\SQLEXPRESS` hoặc LocalDB / Docker SQL Server)
- **Microsoft ODBC Driver 18 for SQL Server** (hoặc ODBC Driver 17)
- **Python 3.10+**

Cài đặt thư viện Python:

```bash
pip install -r requirements.txt
```

---

## 3. Thứ tự chạy SQL Scripts

Chạy lần lượt bằng **SSMS** hoặc **`sqlcmd`** (thay `"localhost"` bằng `".\SQLEXPRESS"` nếu máy dùng bản Express; luôn dùng `-f 65001` để tránh lỗi font tiếng Việt):

```powershell
chcp 65001

# 1. Tạo database BakeryShopDB và 20 bảng
sqlcmd -S "localhost" -C -b -f 65001 -i sql/schema_database.sql

# 2. Nạp dữ liệu mẫu nửa đầu (10 bảng đầu - TV2)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/02_insert_sample_data_part1_tv2.sql

# 3. Tạo Stored Procedures CRUD PRODUCT (Mục 2.1 - TV1)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/procedures_product.sql

# 4. Cài đặt 2 bộ Triggers (Mục 2.2 - TV2)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/03_triggers_tv2.sql

# 5. (Tùy chọn) Chạy test Triggers (tự dọn dữ liệu TEST_* sau khi chạy)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/03_test_triggers_tv2.sql

# 6. Nạp dữ liệu mẫu nửa sau (10 bảng sau - TV3)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/02_insert_sample_data_part2_tv3.sql

# 7. Tạo 2 Stored Procedures truy vấn (Mục 2.3 - TV3)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/04_procedures_query_tv3.sql

# 8. Tạo 2 Functions dùng Cursor (Mục 2.4 - TV4)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/05_functions_tv4.sql
```

> **Lưu ý cho thành viên nạp dữ liệu mẫu 10 bảng nửa sau:**  
> Trigger `dbo.trg_DailyStock_IngredientConsumption` kiểm tra tồn kho nguyên liệu khi thêm mẻ bánh `Stock_type = 'Fresh'`. Vì vậy cần chạy `INSERT INTO RECIPE_ITEM` **trước** `INSERT INTO DAILY_STOCK`.

---

## 4. Chạy ứng dụng Streamlit Multi-page (Phần 3)

```bash
streamlit run app/Home.py
```

Có thể cấu hình server/database mặc định qua biến môi trường hoặc trực tiếp trên sidebar của ứng dụng:

- `BAKERY_DB_SERVER` (mặc định: `localhost`)
- `BAKERY_DB_NAME` (mặc định: `BakeryShopDB`)

---

## 5. Quy ước nhánh Git cho nhóm

- `main`: Chứa cấu trúc nền tảng & `sql/schema_database.sql` chung.
- `feat/tv2-data-triggers-ui`: Phần triển khai của TV2 (dữ liệu mẫu nửa đầu, Triggers 2.2, UI 3.1).
- Các thành viên khác tạo nhánh riêng từ `main` (ví dụ `feat/tv1-sp-crud`, `feat/tv3-data-queries-ui`, `feat/tv4-functions-analytics`) và tạo Pull Request vào `main` sau khi kiểm thử chéo.
