library("httr")
library("jsonlite")

# 1. 設定關鍵字,頁數
keyword <- URLencode("筆電")
max_pages <- 50 # 頁數
all_products <- list()

# User-Agent (僞裝成瀏覽器)
headers <- add_headers(`User-Agent` = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/118.0.0.0 Safari/537.36",
                       `Accept-Language` = "zh-TW,zh;q=0.9,en-US;q=0.8,en;q=0.7")

# 2. 迴圈爬取
for(i in 1:max_pages){
  # 防呆
  message(paste("正在爬取第",i,"頁..."))
  # 發送請求
  url <- paste0("https://ecshweb.pchome.com.tw/search/v3.3/all/results?q=",
                keyword,"&page=",i,"&sort=rnk/dc")
  res <- GET(url, headers)
  
  ## 檢查狀態碼，200代表成功
  if(status_code(res)==200){
    data <- fromJSON(content(res, "text", encoding = "UTF-8"))
    
    # 檢查是否還有產品資料
    if(is.null(data$prods)||length(data$prods) == 0){
      message("已經沒有更多資料了，自動停止。")
      break
    }
    
    all_products[[i]] <- data$prods
    message(paste("成功抓取第",i,"頁"))
    
    # 禮貌爬蟲，隨機休息1~2秒
    Sys.sleep(runif(1,1.5,3))
  }else{
    warning(paste("第",i,"頁抓取失敗"))
    break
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



