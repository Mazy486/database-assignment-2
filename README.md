# Bakery Shop Management System — Database Assignment 2

A bakery shop management system (**BakeryShopDB**) built with **MS SQL Server** and a **Python + Streamlit (`pyodbc`)** multi-page web application.

---

## 1. Project Structure

```text
database-assignment-2/
├── sql/
│   ├── schema_database.sql                  # DDL creating BakeryShopDB & 20 tables (Part 1.1)
│   ├── 02_insert_sample_data_part1_tv2.sql  # Sample data for first 10 tables (Part 1.2 - Member 2)
│   ├── 02_insert_sample_data_part2_tv3.sql  # Sample data for last 10 tables (Part 1.2 - Member 3)
│   ├── procedures_product.sql               # 3 CRUD Stored Procedures for PRODUCT (Section 2.1 - Member 1)
│   ├── 03_triggers_tv2.sql                  # 2 Trigger sets (Section 2.2 - Member 2)
│   ├── 04_procedures_query_tv3.sql          # 2 Query Stored Procedures (Section 2.3 - Member 3)
│   ├── 05_functions_tv4.sql                 # 2 Scalar Functions using CURSOR (Section 2.4 - Member 4)
│   └── 06_test_all_members.sql              # Comprehensive PASS/FAIL test suite for all 4 members
├── app/
│   ├── Home.py                              # Home dashboard & live DB status
│   ├── db_connection.py                     # MS SQL Server connection & SP/Function helpers
│   ├── ui_shared.py                         # Shared connection sidebar persisted across pages
│   └── pages/
│       ├── 1_Product_CRUD.py                # Insert/Update/Delete PRODUCT UI (Section 3.1 - Member 2)
│       ├── 2_Product_List_Search.py         # Product list, search & inline CRUD UI (Section 3.2 - Member 3)
│       └── 3_Statistics_Functions.py        # Revenue statistics & CURSOR functions UI (Section 3.3 - Member 4)
├── requirements.txt
├── .gitignore
└── README.md
```

---

## 2. Prerequisites

- **MS SQL Server 2019 / 2022** (default instance `localhost` or `.\SQLEXPRESS` / Docker SQL Server)
- **Microsoft ODBC Driver 18 for SQL Server** (or ODBC Driver 17)
- **Python 3.10+**

Install Python dependencies:

```bash
pip install -r requirements.txt
```

---

## 3. SQL Execution Order

Run the SQL scripts sequentially in **SSMS** or via **`sqlcmd`** (replace `"localhost"` with `".\SQLEXPRESS"` if using SQL Express; pass `-f 65001` for UTF-8):

```powershell
# 1. Create BakeryShopDB and all 20 tables
sqlcmd -S "localhost" -C -b -f 65001 -i sql/schema_database.sql

# 2. Seed sample data for the first 10 tables (Member 2)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/02_insert_sample_data_part1_tv2.sql

# 3. Create PRODUCT CRUD Stored Procedures (Section 2.1 - Member 1)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/procedures_product.sql

# 4. Install the 2 Trigger sets (Section 2.2 - Member 2)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/03_triggers_tv2.sql

# 5. Seed sample data for the last 10 tables (Member 3)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/02_insert_sample_data_part2_tv3.sql

# 6. Create the 2 Query Stored Procedures (Section 2.3 - Member 3)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/04_procedures_query_tv3.sql

# 7. Create the 2 Scalar Functions using CURSOR (Section 2.4 - Member 4)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/05_functions_tv4.sql

# 8. (Optional) Run the comprehensive PASS/FAIL test suite for all 4 members (auto-cleans TEST_* data)
sqlcmd -S "localhost" -C -b -f 65001 -i sql/06_test_all_members.sql
```

> **Note on seeding order:**  
> Trigger `dbo.trg_DailyStock_IngredientConsumption` validates and deducts ingredient inventory whenever a `Fresh` batch is inserted into `DAILY_STOCK`. Therefore, `RECIPE_ITEM` must be populated before `DAILY_STOCK` (already handled in `02_insert_sample_data_part2_tv3.sql`).

---

## 4. Running the Streamlit Multi-page App (Part 3)

```bash
streamlit run app/Home.py
```

Default connection settings can be configured via environment variables or directly in the shared sidebar (which persists across all pages):

- `BAKERY_DB_SERVER` (default: `localhost`)
- `BAKERY_DB_NAME` (default: `BakeryShopDB`)
