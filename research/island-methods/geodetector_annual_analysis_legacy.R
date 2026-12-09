# 地理探测器分析代码
# 作者：Claude
# 功能：对HAI和EQI进行地理探测器分析

# 加载必要的包
library(dplyr)
library(ggplot2)
library(gridExtra)
library(reshape2)
library(corrplot)
library(openxlsx)  # 用于输出Excel文件

# 设置工作目录和参数
data_path <- "data/LOCAL_PATH_01/"
output_path <- "data/LOCAL_PATH_02/"  # 结果保存路径
years <- 2000:2020
months <- sprintf("%02d", 1:10)  # 01到10

# 创建输出目录（如果不存在）
if (!dir.exists(output_path)) {
  dir.create(output_path, recursive = TRUE)
  cat("已创建输出目录:", output_path, "\n")
}

# 定义变量
y_vars <- c("HAI", "EQI")  # 因变量
x_vars <- c('FVC', 'Rain', 'Temp', 'LST', 'GDP1', 'GDP2', 'GDP3', 
            'Edu', 'Urban', 'Landuse', 'szx', 'gld')  # 自变量

# 地理探测器函数
geodetector <- function(y, x) {
  # 检查输入数据
  if (length(y) != length(x) || length(y) == 0) {
    return(list(q = NA, p_value = NA))
  }
  
  # 移除缺失值
  complete_cases <- complete.cases(y, x)
  y <- y[complete_cases]
  x <- x[complete_cases]
  
  if (length(y) < 10) {  # 数据量太少
    return(list(q = NA, p_value = NA))
  }
  
  # 计算总方差
  SST <- sum((y - mean(y))^2)
  
  # 按x的取值分组计算方差
  groups <- split(y, x)
  SSW <- sum(sapply(groups, function(group) {
    if (length(group) > 1) {
      sum((group - mean(group))^2)
    } else {
      0
    }
  }))
  
  # 计算q统计量
  q <- ifelse(SST > 0, 1 - SSW/SST, 0)
  
  # 计算F统计量和p值
  k <- length(unique(x))  # 组数
  n <- length(y)
  
  if (k > 1 && n > k) {
    MSB <- (SST - SSW) / (k - 1)
    MSW <- SSW / (n - k)
    f_stat <- ifelse(MSW > 0, MSB / MSW, 0)
    p_value <- ifelse(f_stat > 0, pf(f_stat, k-1, n-k, lower.tail = FALSE), 1)
  } else {
    p_value <- 1
  }
  
  return(list(q = q, p_value = p_value))
}

# 交互探测器函数
interaction_detector <- function(y, x1, x2) {
  # 单独的q值
  q1 <- geodetector(y, x1)$q
  q2 <- geodetector(y, x2)$q
  
  # 交互的q值
  interaction_var <- paste(x1, x2, sep = "_")
  unique_combinations <- unique(paste(x1, x2, sep = "_"))
  q_interaction <- geodetector(y, interaction_var)$q
  
  # 判断交互类型
  if (is.na(q1) || is.na(q2) || is.na(q_interaction)) {
    return(list(q_interaction = NA, interaction_type = "Unknown"))
  }
  
  if (q_interaction < min(q1, q2)) {
    interaction_type <- "Weaken, nonlinear"
  } else if (q_interaction > max(q1, q2) && q_interaction < q1 + q2) {
    interaction_type <- "Weaken, univariate"
  } else if (q_interaction > q1 + q2) {
    interaction_type <- "Enhance, nonlinear"
  } else {
    interaction_type <- "Enhance, bivariate"
  }
  
  return(list(q_interaction = q_interaction, interaction_type = interaction_type))
}

# 初始化结果存储
all_results <- data.frame()
interaction_results <- data.frame()
plot_data_list <- list()  # 存储所有图表的数据

# 主分析循环
cat("开始地理探测器分析...\n")

for (year in years) {
  cat(paste("处理年份:", year, "\n"))
  
  # 读取当年所有月份数据
  year_data <- data.frame()
  
  for (month in months) {
    file_name <- paste0("zhoushan_", year, month, ".csv")
    file_path <- file.path(data_path, file_name)
    
    if (file.exists(file_path)) {
      month_data <- read.csv(file_path, stringsAsFactors = FALSE)
      month_data$year <- year
      month_data$month <- as.numeric(month)
      year_data <- rbind(year_data, month_data)
    } else {
      cat(paste("警告: 文件不存在 -", file_path, "\n"))
    }
  }
  
  if (nrow(year_data) == 0) {
    cat(paste("跳过年份", year, ": 无数据\n"))
    next
  }
  
  # 对每个因变量进行分析
  for (y_var in y_vars) {
    if (!y_var %in% colnames(year_data)) {
      cat(paste("警告: 变量", y_var, "不存在于", year, "年数据中\n"))
      next
    }
    
    y_data <- year_data[[y_var]]
    
    # 因子探测
    for (x_var in x_vars) {
      if (!x_var %in% colnames(year_data)) {
        cat(paste("警告: 变量", x_var, "不存在于", year, "年数据中\n"))
        next
      }
      
      x_data <- year_data[[x_var]]
      result <- geodetector(y_data, x_data)
      
      # 存储结果
      all_results <- rbind(all_results, data.frame(
        Year = year,
        Y_Variable = y_var,
        X_Variable = x_var,
        Q_statistic = result$q,
        P_value = result$p_value,
        Significance = ifelse(is.na(result$p_value), "Unknown", 
                              ifelse(result$p_value < 0.001, "***",
                                     ifelse(result$p_value < 0.01, "**",
                                            ifelse(result$p_value < 0.05, "*", "ns"))))
      ))
    }
    
    # 交互探测（选择前6个自变量进行交互分析以避免计算量过大）
    top_x_vars <- x_vars[1:6]
    for (i in 1:(length(top_x_vars)-1)) {
      for (j in (i+1):length(top_x_vars)) {
        x1_var <- top_x_vars[i]
        x2_var <- top_x_vars[j]
        
        if (x1_var %in% colnames(year_data) && x2_var %in% colnames(year_data)) {
          x1_data <- year_data[[x1_var]]
          x2_data <- year_data[[x2_var]]
          
          interaction_result <- interaction_detector(y_data, x1_data, x2_data)
          
          interaction_results <- rbind(interaction_results, data.frame(
            Year = year,
            Y_Variable = y_var,
            X1_Variable = x1_var,
            X2_Variable = x2_var,
            Q_interaction = interaction_result$q_interaction,
            Interaction_Type = interaction_result$interaction_type
          ))
        }
      }
    }
  }
}

# 输出结果到CSV
write.csv(all_results, file.path(output_path, "geodetector_results.csv"), row.names = FALSE)
write.csv(interaction_results, file.path(output_path, "interaction_results.csv"), row.names = FALSE)

cat("结果已保存到CSV文件:", output_path, "\n")

# 创建可视化图表
cat("创建可视化图表...\n")

# 1. Q统计量热力图
create_heatmap <- function(y_variable) {
  data_subset <- all_results[all_results$Y_Variable == y_variable & !is.na(all_results$Q_statistic), ]
  
  if (nrow(data_subset) == 0) {
    return(list(plot = NULL, data = NULL))
  }
  
  # 创建矩阵
  heatmap_data <- data_subset %>%
    select(Year, X_Variable, Q_statistic) %>%
    dcast(X_Variable ~ Year, value.var = "Q_statistic")
  
  # 保存热力图数据
  plot_data_list[[paste0("heatmap_", y_variable)]] <<- heatmap_data
  
  rownames(heatmap_data) <- heatmap_data$X_Variable
  heatmap_data$X_Variable <- NULL
  heatmap_matrix <- as.matrix(heatmap_data)
  
  # 创建热力图
  melted_data <- melt(heatmap_matrix)
  colnames(melted_data) <- c("X_Variable", "Year", "Q_statistic")
  
  p <- ggplot(melted_data, aes(x = Year, y = X_Variable, fill = Q_statistic)) +
    geom_tile() +
    scale_fill_gradient2(low = "blue", mid = "white", high = "red", 
                         midpoint = 0.5, na.value = "grey90",
                         name = "Q统计量") +
    theme_minimal() +
    labs(title = paste("地理探测器Q统计量热力图 -", y_variable),
         x = "年份", y = "自变量") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1),
          plot.title = element_text(hjust = 0.5))
  
  return(list(plot = p, data = heatmap_data))
}

# 2. 时间序列图
create_timeseries <- function(y_variable) {
  data_subset <- all_results[all_results$Y_Variable == y_variable & !is.na(all_results$Q_statistic), ]
  
  if (nrow(data_subset) == 0) {
    return(list(plot = NULL, data = NULL))
  }
  
  # 保存时间序列数据
  timeseries_data <- data_subset %>%
    select(Year, X_Variable, Q_statistic) %>%
    arrange(X_Variable, Year)
  
  plot_data_list[[paste0("timeseries_", y_variable)]] <<- timeseries_data
  
  p <- ggplot(data_subset, aes(x = Year, y = Q_statistic, color = X_Variable)) +
    geom_line(size = 1) +
    geom_point(size = 2) +
    theme_minimal() +
    labs(title = paste("Q统计量时间变化趋势 -", y_variable),
         x = "年份", y = "Q统计量", color = "自变量") +
    theme(plot.title = element_text(hjust = 0.5),
          legend.position = "bottom") +
    guides(color = guide_legend(nrow = 2))
  
  return(list(plot = p, data = timeseries_data))
}

# 3. 平均Q值柱状图
create_barplot <- function(y_variable) {
  data_subset <- all_results[all_results$Y_Variable == y_variable & !is.na(all_results$Q_statistic), ]
  
  if (nrow(data_subset) == 0) {
    return(list(plot = NULL, data = NULL))
  }
  
  avg_q <- data_subset %>%
    group_by(X_Variable) %>%
    summarise(Mean_Q = mean(Q_statistic, na.rm = TRUE),
              SE_Q = sd(Q_statistic, na.rm = TRUE) / sqrt(n()),
              SD_Q = sd(Q_statistic, na.rm = TRUE),
              Count = n()) %>%
    arrange(desc(Mean_Q))
  
  # 保存柱状图数据
  plot_data_list[[paste0("barplot_", y_variable)]] <<- as.data.frame(avg_q)
  
  p <- ggplot(avg_q, aes(x = reorder(X_Variable, Mean_Q), y = Mean_Q)) +
    geom_col(fill = "steelblue", alpha = 0.7) +
    geom_errorbar(aes(ymin = Mean_Q - SE_Q, ymax = Mean_Q + SE_Q), 
                  width = 0.2) +
    coord_flip() +
    theme_minimal() +
    labs(title = paste("平均Q统计量排序 -", y_variable),
         x = "自变量", y = "平均Q统计量") +
    theme(plot.title = element_text(hjust = 0.5))
  
  return(list(plot = p, data = avg_q))
}

# 生成所有图表
plots_list <- list()

for (y_var in y_vars) {
  # 热力图
  heatmap_result <- create_heatmap(y_var)
  if (!is.null(heatmap_result$plot)) {
    plots_list[[paste0("heatmap_", y_var)]] <- heatmap_result$plot
    ggsave(file.path(output_path, paste0("heatmap_", y_var, ".png")), 
           heatmap_result$plot, width = 12, height = 8, dpi = 300)
  }
  
  # 时间序列图
  timeseries_result <- create_timeseries(y_var)
  if (!is.null(timeseries_result$plot)) {
    plots_list[[paste0("timeseries_", y_var)]] <- timeseries_result$plot
    ggsave(file.path(output_path, paste0("timeseries_", y_var, ".png")), 
           timeseries_result$plot, width = 12, height = 8, dpi = 300)
  }
  
  # 柱状图
  barplot_result <- create_barplot(y_var)
  if (!is.null(barplot_result$plot)) {
    plots_list[[paste0("barplot_", y_var)]] <- barplot_result$plot
    ggsave(file.path(output_path, paste0("barplot_", y_var, ".png")), 
           barplot_result$plot, width = 10, height = 8, dpi = 300)
  }
}

# 4. 交互探测结果可视化
if (nrow(interaction_results) > 0) {
  # 交互类型统计
  interaction_summary <- interaction_results %>%
    filter(!is.na(Q_interaction)) %>%
    group_by(Y_Variable, Interaction_Type) %>%
    summarise(Count = n(), .groups = 'drop')
  
  # 保存交互类型数据
  plot_data_list[["interaction_types"]] <- as.data.frame(interaction_summary)
  
  interaction_plot <- ggplot(interaction_summary, aes(x = Interaction_Type, y = Count, fill = Y_Variable)) +
    geom_col(position = "dodge") +
    theme_minimal() +
    labs(title = "变量交互类型分布",
         x = "交互类型", y = "数量", fill = "因变量") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1),
          plot.title = element_text(hjust = 0.5))
  
  ggsave(file.path(output_path, "interaction_types.png"), 
         interaction_plot, width = 12, height = 8, dpi = 300)
}

# 输出汇总统计
cat("\n=== 分析结果汇总 ===\n")
cat("总共分析的数据点:", nrow(all_results), "\n")
cat("有效Q统计量数量:", sum(!is.na(all_results$Q_statistic)), "\n")
cat("显著性水平统计:\n")
print(table(all_results$Significance))

# 按因变量输出平均Q值
cat("\n各自变量平均Q统计量:\n")
avg_results <- all_results %>%
  filter(!is.na(Q_statistic)) %>%
  group_by(Y_Variable, X_Variable) %>%
  summarise(Mean_Q = mean(Q_statistic), 
            SD_Q = sd(Q_statistic),
            Significant_Count = sum(P_value < 0.05, na.rm = TRUE),
            Total_Count = n(), .groups = 'drop') %>%
  arrange(Y_Variable, desc(Mean_Q))

print(avg_results)

# 创建包含所有图表数据的Excel文件
cat("\n创建Excel文件，包含所有图表数据...\n")

# 创建工作簿
wb <- createWorkbook()

# 添加主要结果数据
addWorksheet(wb, "geodetector_results")
writeData(wb, "geodetector_results", all_results)

addWorksheet(wb, "interaction_results")
writeData(wb, "interaction_results", interaction_results)

# 添加汇总统计数据
addWorksheet(wb, "summary_statistics")
writeData(wb, "summary_statistics", avg_results)

# 添加所有图表的数据
for (sheet_name in names(plot_data_list)) {
  if (!is.null(plot_data_list[[sheet_name]]) && nrow(plot_data_list[[sheet_name]]) > 0) {
    # 限制工作表名称长度（Excel限制31个字符）
    safe_sheet_name <- substr(sheet_name, 1, 31)
    addWorksheet(wb, safe_sheet_name)
    writeData(wb, safe_sheet_name, plot_data_list[[sheet_name]])
  }
}

# 保存Excel文件
excel_file_path <- file.path(output_path, "geodetector_analysis_complete.xlsx")
saveWorkbook(wb, excel_file_path, overwrite = TRUE)

cat("Excel文件已保存:", excel_file_path, "\n")

cat("\n所有图表已保存到:", output_path, "\n")
cat("分析完成！\n")
