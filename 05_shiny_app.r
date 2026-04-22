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
  sidebarLayout(
    sidebarPanel(
      # 下拉選單：選擇品牌
      selectInput("select_brand", "選擇品牌：",
                  choices = c("全部", brand_list$brand)),
      # 數字輸入：設定最高預算
      numericInput("max_price", "預算上限：", value = 30000, min = 5000, step = 1000),
      # 關鍵字搜尋
      textInput("search_text", "關鍵字搜尋（如 i7, 16G）：", ""),
      
      hr(),
      helpText("資料來源：PChome 爬蟲數據")
      ),
    
    mainPanel(
      # 顯示統計圖表
      plotOutput("price_plot"),
      # 顯示資料表格
      tableOutput("laptop_table")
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
  
  # 3. 渲染統計圖表
  output$price_plot <- renderPlot({
    df <- filtered_data()
    
    # 如果沒有資料，顯示提示文字
    if(nrow(df)==0){return(ggplot() + annotate("text", x=1, y=1,label="查無符合條件的筆電") + theme_void())}
    
    ggplot(df, aes(x = brand, y = price, fill = brand)) +
      geom_boxplot() +
      theme_minimal() +
      labs(title = "各品牌價格分布 (盒鬚圖)", x = "品牌", y = "價格")
    })
  
  # 4. 渲染資料表格
  output$laptop_table <- renderTable({
    head(filtered_data(), 10) # 只顯示前 10 筆
    })
  
  # 5. 當 Shiny 關閉時，自動關閉資料庫連線
  onStop(function() {
    dbDisconnect(con)
    })
}

# 啓動 shiny app
shinyApp(ui = ui,server = server)

