# Bakery Shop Management System — Database Assignment 2

Hệ thống quản lý tiệm bánh ngọt (**BakeryShopDB**) sử dụng **MS SQL Server** và giao diện **Python + Streamlit (`pyodbc`)**.

---

## 1. Cấu trúc thư mục

```text
database-assignment-2/
├── sql/
│   ├── schema_database.sql                       # DDL tạo DB BakeryShopDB & 20 bảng
│   ├── 02_insert_sample_data_part1_tv2.sql       # Dữ liệu mẫu 10 bảng đầu (TV2)
│   ├── 02_sp_product_crud_contract_tv1_draft.sql # Bản khung SP 2.1 CRUD PRODUCT (chờ TV1 rà soát/thay thế)
│   ├── 03_triggers_tv2.sql                       # 2 bộ Triggers (Mục 2.2 - TV2)
│   └── 03_test_triggers_tv2.sql                  # Script kiểm thử tự động 2 Triggers (TV2)
├── app/
│   ├── db_connection.py                          # Module kết nối MS SQL Server qua pyodbc
│   └── app_tv2_product_crud.py                   # Giao diện Thêm/Sửa/Xóa PRODUCT (Mục 3.1 - TV2)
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

Chạy lần lượt bằng **SSMS** hoặc **`sqlcmd`**:

```powershell
# 1. Tạo database BakeryShopDB và 20 bảng
sqlcmd -S ".\SQLEXPRESS" -C -b -i sql/schema_database.sql

# 2. Nạp dữ liệu mẫu nửa đầu (10 bảng đầu - TV2)
sqlcmd -S ".\SQLEXPRESS" -C -b -i sql/02_insert_sample_data_part1_tv2.sql

# 3. Tạo Stored Procedures CRUD PRODUCT (bản khung hợp đồng Mục 2.1)
sqlcmd -S ".\SQLEXPRESS" -C -b -i sql/02_sp_product_crud_contract_tv1_draft.sql

# 4. Cài đặt 2 bộ Triggers (Mục 2.2 - TV2)
sqlcmd -S ".\SQLEXPRESS" -C -b -i sql/03_triggers_tv2.sql

# 5. (Tùy chọn) Chạy test Triggers (tự dọn dữ liệu TEST_* sau khi chạy)
sqlcmd -S ".\SQLEXPRESS" -C -b -i sql/03_test_triggers_tv2.sql
```

> **Lưu ý cho thành viên nạp dữ liệu mẫu 10 bảng nửa sau:**  
> Trigger `dbo.trg_DailyStock_IngredientConsumption` kiểm tra tồn kho nguyên liệu khi thêm mẻ bánh `Stock_type = 'Fresh'`. Vì vậy cần chạy `INSERT INTO RECIPE_ITEM` **trước** `INSERT INTO DAILY_STOCK`.

---

## 4. Chạy ứng dụng Streamlit (Mục 3.1)

```bash
streamlit run app/app_tv2_product_crud.py
```

Có thể cấu hình server/database mặc định qua biến môi trường hoặc trực tiếp trên sidebar của ứng dụng:

- `BAKERY_DB_SERVER` (mặc định: `.\SQLEXPRESS`)
- `BAKERY_DB_NAME` (mặc định: `BakeryShopDB`)

---

## 5. Quy ước nhánh Git cho nhóm

- `main`: Chứa cấu trúc nền tảng & `sql/schema_database.sql` chung.
- `feat/tv2-data-triggers-ui`: Phần triển khai của TV2 (dữ liệu mẫu nửa đầu, Triggers 2.2, UI 3.1).
- Các thành viên khác tạo nhánh riêng từ `main` (ví dụ `feat/tv1-sp-crud`, `feat/tv3-data-queries-ui`, `feat/tv4-functions-analytics`) và tạo Pull Request vào `main` sau khi kiểm thử chéo.
