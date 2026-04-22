library("DBI")
library("RSQLite")

df_clean <- readRDS("pchome_cleaned_data.rds")

# 建立並連線至資料庫檔案
## 會在專案資料夾中產生一個 "pchome_laptops.db" 檔案
con <- dbConnect(SQLite(), "pchome_laptops.db")

# 將資料寫入資料庫
## 建立一個名爲 'laptop_table' 的資料表
## row.names = FALSE 爲了不把R的row number存進去
dbWriteTable(con, "laptop_table", df_clean,
             overwrite = TRUE, row.names = FALSE)

# 使用完畢，記得關閉連線（養成好習慣，避免檔案被鎖定）
dbDisconnect(con)

