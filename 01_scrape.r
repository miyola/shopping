library("httr")
library("jsonlite")

# 1. 設定關鍵字,頁數
keyword <- URLencode("筆電")
pages <- 1:5 # 先抓1-5頁
all_products <- list()

# 2. 迴圈爬取
for(i in pages){
  # 防呆
  message(paste("正在爬取第",i,"頁..."))
  # 發送請求
  url <- paste0("https://ecshweb.pchome.com.tw/search/v3.3/all/results?q=",
                keyword,"&page=",i,"&sort=rnk/dc")
  res <- GET(url)
  
  ## 檢查狀態碼，200代表成功
  if(status_code(res)==200){
    data <- fromJSON(content(res, "text", encoding = "UTF-8"))
    all_products[[i]] <- data$prods
    
    # 禮貌爬蟲，隨機休息1~2秒
    Sys.sleep(runif(1,1,2))
  }else{
    warning(paste("第",i,"頁抓取失敗"))
  }
}

# 產品清單
#colnames(data$prods)
#head(data$prods[,c("name","price")])

# 3. 合併所有分頁的資料
library("dplyr")
final_df <- bind_rows(all_products)

# 4. 檢查結果
print(paste("總共抓取了",nrow(final_df),"筆筆電資料"))

# 儲存檔案
saveRDS(final_df, "pchome_raw_data.rds")
# 防呆
message("原始資料已儲存！現在可以關閉爬蟲腳本。")



