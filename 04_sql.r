library("DBI")
library("RSQLite")

# 與資料庫建立連線
## 發現檔案已存在，就不會重創
con <- dbConnect(RSQLite::SQLite(), "pchome_laptops.db")

# 練習sql

# 練習1
## 找出所有品牌中，數量最多的前 3 名，並顯示其品牌名稱與數量。
p1 <- dbGetQuery(con,
"SELECT brand, COUNT(*)
FROM laptop_table
GROUP BY brand
ORDER BY COUNT(*) DESC
LIMIT 3")

# 練習2
## 找出品牌為 'ASUS'，且價格低於總體中位數的所有筆電名稱。
p2 <- dbGetQuery(con,
"SELECT *
FROM laptop_table
WHERE brand = 'ASUS' 
AND price < (SELECT MEDIAN(price) FROM laptop_table)
")

# 練習3
## 計算 ASUS 與 ACER 這兩大品牌的「平均價格」。
p3 <- dbGetQuery(con,
"SELECT brand, AVG(price)
FROM laptop_table
WHERE brand IN ('ASUS', 'ACER')
GROUP BY brand
")

# 練習4
## 標題中搜尋包含「16GB」記憶體的筆電，並計算它們的平均價格。
p4 <- dbGetQuery(con,
"SELECT AVG(price)
FROM laptop_table
WHERE name LIKE '%16GB%' OR name LIKE '%16G%'
")

# 練習5
## 根據價格區間，請寫一個 SQL 將筆電分為：
## 1. 'Entry': 價格 < 15,000
## 2. 'Standard': 價格 15,000 ~ 22,000
## 3. 'Premium': 價格 > 22,000
## 請統計這三個等級分別有多少台筆電。
p5 <- dbGetQuery(con,
"
SELECT category, COUNT(category)
FROM(SELECT price, 
    CASE WHEN price < 15000 THEN 'Entry'
    WHEN price > 22000 THEN 'Premium'
    ELSE 'Standard' END AS category
    FROM laptop_table) AS r1
GROUP BY category
")

# 使用完畢，記得關閉連線（養成好習慣，避免檔案被鎖定）
dbDisconnect(con)
