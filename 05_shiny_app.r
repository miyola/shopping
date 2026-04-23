library("shiny")
library("ggplot2")
library("DBI")
library("RSQLite")
# 固定不變
## 抓取品牌清單
con <- dbConnect(RSQLite::SQLite(), "pchome_laptops.db")
brand_list <- dbGetQuery(con, "SELECT DISTINCT brand FROM laptop_table ORDER BY brand ASC")
dbDisconnect(con)

# UI 使用者界面
ui <- fluidPage(
  titlePanel("PChome 筆電比價儀表板"),
  br(),
  
  # 下拉選單與統計指標並排1：2
  fluidRow(
    # 左側：下拉選單(寬度4)
    column(4,
      wellPanel(
        # 下拉選單：選擇品牌
        selectInput("select_brand", "選擇品牌：",
                    choices = c("全部", brand_list$brand)),
        # 數字輸入：設定最高預算
        numericInput("max_price", "預算上限：", value = 30000, min = 5000, step = 1000),
        # 關鍵字搜尋
        textInput("search_text", "關鍵字搜尋（如 i7, 16G）：", ""),
        hr(),
        helpText("資料來源：PChome 爬蟲數據")
      )
    ),
    
    # 右側：四格指標（寬度8，內部2*2排版）
    column(8,
           fluidRow(
             column(6, wellPanel(style = "background: #f8f9fa; border-top: 5px solid #007bff;", h5("樣本數 n"), h3(textOutput("count_box")))),
             column(6, wellPanel(style = "background: #f8f9fa; border-top: 5px solid #28a745;", h5("平均價格"), h3(textOutput("avg_box"))))
             ),
           fluidRow(
             column(6, wellPanel(style = "background: #f8f9fa; border-top: 5px solid #ffc107;", h5("中位數"), h3(textOutput("median_box")))),
             column(6, wellPanel(style = "background: #f8f9fa; border-top: 5px solid #dc3545;", h5("標準差"), h3(textOutput("sd_box"))))
             )
           )
  ),
  fluidRow(
    column(12,
           tabsetPanel(
             # 顯示統計圖表
             tabPanel("價格分佈（Boxplot）", br(), plotOutput("box_plot", height = "500px")),
             tabPanel("分面直方圖（Faceted Histogram）", br(), plotOutput("facet_hist", height = "500px")),
             # 顯示資料表格
             tabPanel("描述性統計表與原始數據",
                      br(),
                      h4("各品牌描述性統計摘要"),
                      tableOutput("stat_summary_table"),
                      hr(),
                      h4("詳細原始數據 (僅顯示前10筆)"),
                      tableOutput("laptop_table")
             )
           )
           )
  )
)
# Server 後端邏輯
server <- function(input, output){
  # 1. 與資料庫建立連線
  ## 發現檔案已存在，就不會重創
  con <- dbConnect(RSQLite::SQLite(), "pchome_laptops.db")
  
  # 2. reactive data，當input改變時，會自動更新
  filtered_data <- reactive({
    query <- "SELECT brand, name, price FROM laptop_table WHERE price <= ?"
    params <- list(input$max_price)
    
    # 如果不是選「全部」，則增加品牌篩選條件
    if(input$select_brand != "全部"){
      query <- paste(query, "AND brand = ?")
      params <- c(params, input$select_brand)
    }
    
    # 如果有寫關鍵字，則增加關鍵字篩選
    if(input$search_text != ""){
      query <- paste(query,"AND name LIKE ?")
      params <- c(params, paste0("%", input$search_text, "%"))
    }
    
    dbGetQuery(con, query, params = params)
  })
  # 3. 渲染敘述統計
  output$count_box <- renderText({paste0(nrow(filtered_data()), " 筆")})
  output$avg_box <- renderText({
    df <- filtered_data()
    if(nrow(df) == 0) return("N/A")
    paste0("$", format(round(mean(df$price), 0), big.mark = ","))
  })
  output$median_box <- renderText({
    df <- filtered_data()
    if(nrow(df) == 0) return("N/A")
    paste0("$", format(round(median(df$price), 0), big.mark = ","))
  })
  output$sd_box <- renderText({
    df <- filtered_data()
    if(nrow(df) == 0) return("N/A")
    paste0("$", format(round(sd(df$price), 0), big.mark = ","))
  })
  # 4. 渲染統計圖表
  output$box_plot <- renderPlot({
    df <- filtered_data()
    # 如果沒有資料，顯示提示文字
    if(nrow(df)==0){return(ggplot() + annotate("text", x=1, y=1,label="查無符合條件的筆電") + theme_void())}
    
    ggplot(df, aes(x = brand, y = price, fill = brand)) +
      geom_boxplot(outlier.shape =  1, alpha = 0.8) +
      theme_minimal() +
      scale_y_continuous(labels = scales::comma) +
      labs(title = "各品牌價格分佈圖 (Boxplot)", x = "品牌", y = "價格 (TWD)", color = "品牌")
    })
  
  output$facet_hist <- renderPlot({
    df <- filtered_data()
    # 如果沒有資料，顯示提示文字
    if(nrow(df)==0){return(ggplot() + annotate("text", x=1, y=1,label="查無符合條件的筆電") + theme_void())}
    
    ggplot(df, aes(x = price, fill = brand)) +
      geom_histogram(bins = 30, color = "white") +
      facet_wrap(~brand, scales = "free_y") +
      theme_minimal() +
      scale_x_continuous(labels = scales::comma) +
      theme(legend.position = "none") +
      labs(title = "品牌價格頻率直方圖", x = "價格", y = "次數 (Count)")
  })
  # 5. 渲染資料表格
  output$stat_summary_table <- renderTable({
    df <- filtered_data()
    # 如果沒有資料，顯示提示文字
    if(nrow(df)==0){return(ggplot() + annotate("text", x=1, y=1,label="查無符合條件的筆電") + theme_void())}
    # 依照品牌切分資料
    df_split <- split(df$price, df$brand)
    # 對每一組套用統計函數
    stats_list <- lapply(df_split, function(x){
      c(
        n = length(x),
        Min = min(x),
        Q1 = as.numeric(quantile(x, 0.25)),
        Median = median(x),
        Q3 = as.numeric(quantile(x, 0.75)),
        Max = max(x),
        SD = sd(x)
      )
    })
    # 合併結果
    result <- do.call(rbind, stats_list)
    result_df <- data.frame(品牌 = rownames(result), result)
    return(result_df)
  }, digits = 0)
  
  output$laptop_table <- renderTable({
    head(filtered_data(), 10) # 只顯示前 10 筆
    })
  
  # 6. 當 Shiny 關閉時，自動關閉資料庫連線
  onStop(function() {
    dbDisconnect(con)
    })
}

# 啓動 shiny app
shinyApp(ui = ui,server = server)

