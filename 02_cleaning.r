df <- readRDS("pchome_raw_data.rds")

# 轉換名稱為大寫，方便比對
name_upper <- toupper(df$name)

# 提取品牌名稱
# 加入常見系列名稱
brands <-"ASUS|ACER|HP|LENOVO|MSI|APPLE|DELL|GIGABYTE|VIVOBOOK|ZENBOOK|ROG|TUF|MACBOOK|THINKPAD|IDEAPAD|LEGION|SWIFT|NITRO|PREDATOR|ASPIRE|SURFACE|MODERN|INSPIRON|EXPERTBOOK|THINKBOOK|OMNIBOOK|EXTENSA|AL15|AL17|FUJITSU|RAZER|CHROMA|CORE X"
# 提取匹配到的字串
matches <- regexpr(brands, name_upper)
all_brands <- rep("Other",nrow(df)) # 先預設全部都是 Other
# 針對有匹配到的進行替換
all_brands[matches != -1] <- regmatches(name_upper, matches)

# 將系列名稱統一歸類回母品牌
all_brands[all_brands %in% c("VIVOBOOK", "ZENBOOK", "ROG", "TUF", "EXPERTBOOK")] <- "ASUS"
all_brands[all_brands %in% c("MACBOOK")] <- "APPLE"
all_brands[all_brands %in% c("THINKPAD", "IDEAPAD", "LEGION", "THINKBOOK")] <- "LENOVO"
all_brands[all_brands %in% c("SWIFT", "NITRO", "PREDATOR", "ASPIRE", "EXTENSA", "AL15", "AL17")] <- "ACER"
all_brands[all_brands %in% c("SURFACE")] <- "MICROSOFT"
all_brands[all_brands %in% c("MODERN")] <- "MSI"
all_brands[all_brands %in% c("INSPIRON")] <- "DELL"
all_brands[all_brands %in% c("OMNIBOOK")] <- "HP"
all_brands[all_brands %in% c("RAZER", "CHROMA", "CORE X")] <- "RAZER"
all_brands[all_brands %in% c("FUJITSU")] <- "FUJITSU"

# 特殊的名稱
all_brands[grepl("DC14|DC15|255 G10|超品系列|250RT|255R|15-FC|17-CN|14-EP|ESSENTIAL",name_upper)] <- "HP"
all_brands[grepl("SFM14|AM16|A317|EX215|EX014", name_upper)] <- "ACER"
all_brands[grepl("X1404|X1405|X1500|X1502|X1504|X1505|X1605|X1704|S3407|M1605|V3607|E410KA", name_upper)] <- "ASUS"
all_brands[grepl("V14 GEN5", name_upper)] <- "LENOVO"
all_brands[grepl("D2RMG", name_upper)] <- "DYNABOOK"

# 清理後的資料
df_clean <- data.frame(id = df$Id,
                       name = df$name,
                       brand = all_brands,
                       price = as.numeric(df$price),
                       author = df$author,
                       url = df$picS,
                       stringsAsFactors = FALSE)  # 確保字串不會被自動轉成 Factor
  
# 檢查結果
print("各品牌抓取數量統計：")
print(table(df_clean$brand))
print("價格統計資訊：")
print(summary(df_clean$price))

# 儲存清洗後資料 
saveRDS(df_clean, "pchome_cleaned_data.rds")
message("資料清洗完成 (使用 Base R)，已儲存為pchome_cleaned_data.rds")

