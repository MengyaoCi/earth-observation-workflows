# =========================
# 地理探测器（单因子 + 交互）完整脚本（修正版）
# =========================

# 加载包
library(dplyr)
library(ggplot2)
library(gridExtra)
library(reshape2)
library(corrplot)
library(openxlsx)

# 路径与参数
data_path   <- "data/LOCAL_PATH_01/"
output_path <- "data/LOCAL_PATH_02/"
years  <- 2000:2020
months <- sprintf("%02d", 1:10)  # 01..10

if (!dir.exists(output_path)) {
  dir.create(output_path, recursive = TRUE)
  cat("已创建输出目录:", output_path, "\n")
}

# 变量设置
y_vars <- c('HAI', 'EQI')
x_vars <- c('FVC','Rain','LST','GDP1','GDP2','GDP3','Edu','Urban','Landuse','szx','gld')

# -------- 核心函数：单因子 geodetector --------
geodetector <- function(y, x, min_per_level = 30) {
  cc <- complete.cases(y, x)
  y <- y[cc]; x <- x[cc]
  if (length(y) < 10) return(list(q = NA_real_, p_value = NA_real_))
  
  x <- as.factor(x)
  tbl <- table(x)
  keep_lv <- names(tbl)[tbl >= min_per_level]
  x[!(x %in% keep_lv)] <- NA
  cc2 <- complete.cases(y, x)
  y <- y[cc2]; x <- droplevels(x[cc2])
  
  k <- nlevels(x); n <- length(y)
  if (n < 10 || k < 2) return(list(q = NA_real_, p_value = NA_real_))
  
  SST <- sum((y - mean(y))^2)
  SSW <- sum(tapply(y, x, function(g) sum((g - mean(g))^2)))
  q <- ifelse(SST > 0, 1 - SSW / SST, NA_real_)
  
  MSB <- (SST - SSW) / (k - 1)
  MSW <- SSW / (n - k)
  if (is.finite(MSB) && is.finite(MSW) && MSW > 0) {
    f_stat <- MSB / MSW
    p_value <- pf(f_stat, k - 1, n - k, lower.tail = FALSE)
  } else {
    p_value <- NA_real_
  }
  
  list(q = q, p_value = p_value)
}

# -------- 交互探测器 --------
interaction_detector <- function(y, x1, x2, min_per_level = 30) {
  prep <- function(y, x) {
    cc <- complete.cases(y, x)
    y1 <- y[cc]; x1 <- as.factor(x[cc])
    tbl <- table(x1)
    keep <- names(tbl)[tbl >= min_per_level]
    x1[!(x1 %in% keep)] <- NA
    cc2 <- complete.cases(y1, x1)
    list(y = y1[cc2], x = droplevels(x1[cc2]))
  }
  
  p1 <- prep(y, x1); p2 <- prep(y, x2)
  q1 <- geodetector(p1$y, p1$x, min_per_level)$q
  q2 <- geodetector(p2$y, p2$x, min_per_level)$q
  
  cc12 <- complete.cases(y, x1, x2)
  y12  <- y[cc12]
  x12  <- interaction(as.factor(x1[cc12]), as.factor(x2[cc12]), drop = TRUE)
  tbl12 <- table(x12)
  keep12 <- names(tbl12)[tbl12 >= min_per_level]
  x12[!(x12 %in% keep12)] <- NA
  cc12b <- complete.cases(y12, x12)
  y12 <- y12[cc12b]; x12 <- droplevels(x12[cc12b])
  
  q12 <- geodetector(y12, x12, min_per_level)$q
  
  if (any(is.na(c(q1, q2, q12)))) {
    return(list(q_interaction = NA_real_, interaction_type = "Unknown",
                q1 = q1, q2 = q2))
  }
  
  eps <- 1e-6
  if (q12 > (q1 + q2) + eps) {
    itype <- "Enhance, nonlinear"
  } else if (q12 > max(q1, q2) + eps && q12 <= (q1 + q2) + eps) {
    itype <- "Enhance, bivariate"
  } else if (abs(q12 - (q1 + q2)) <= eps) {
    itype <- "Independent (approx.)"
  } else {
    itype <- "Weaken, univariate"
  }
  
  list(q_interaction = q12, interaction_type = itype, q1 = q1, q2 = q2)
}

# ----------------- 结果容器 -----------------
all_results <- data.frame()
interaction_results <- data.frame()
plot_data_list <- list()

# ----------------- 主循环 -----------------
cat("开始地理探测器分析...\n")

K_top <- 8
min_per_level <- 30

for (year in years) {
  cat(paste("处理年份:", year, "\n"))
  year_data <- data.frame()
  
  for (month in months) {
    file_name <- paste0("zhoushan_", year, month, ".csv")
    file_path <- file.path(data_path, file_name)
    if (file.exists(file_path)) {
      month_data <- read.csv(file_path, stringsAsFactors = FALSE)
      month_data$year  <- year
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
  
  for (y_var in y_vars) {
    if (!y_var %in% colnames(year_data)) {
      cat(paste("警告: 变量", y_var, "不存在于", year, "年数据中\n"))
      next
    }
    y_data <- year_data[[y_var]]
    
    single_q_vec <- list()
    for (x_var in x_vars) {
      if (!x_var %in% colnames(year_data)) {
        cat(paste("警告: 变量", x_var, "不存在于", year, "年数据中\n"))
        next
      }
      x_data <- year_data[[x_var]]
      result <- geodetector(y_data, x_data, min_per_level = min_per_level)
      all_results <- rbind(all_results, data.frame(
        Year = year,
        Y_Variable = y_var,
        X_Variable = x_var,
        Q_statistic = result$q,
        P_value = result$p_value,
        Significance = ifelse(is.na(result$p_value), "Unknown",
                              ifelse(result$p_value < 0.001, "***",
                                     ifelse(result$p_value < 0.01,  "**",
                                            ifelse(result$p_value < 0.05, "*", "ns"))))
      ))
      single_q_vec[[x_var]] <- result$q
    }
    
    single_q_df <- data.frame(
      X_Variable = names(single_q_vec),
      Q = unlist(single_q_vec),
      stringsAsFactors = FALSE
    ) %>% filter(!is.na(Q))
    
    if (nrow(single_q_df) >= 2) {
      top_x_vars <- single_q_df$X_Variable
      if (length(top_x_vars) >= 2) {
        for (i in 1:(length(top_x_vars)-1)) {
          for (j in (i+1):length(top_x_vars)) {
            x1_var <- top_x_vars[i]
            x2_var <- top_x_vars[j]
            if (x1_var %in% colnames(year_data) && x2_var %in% colnames(year_data)) {
              x1_data <- year_data[[x1_var]]
              x2_data <- year_data[[x2_var]]
              inter_res <- interaction_detector(y_data, x1_data, x2_data,
                                                min_per_level = min_per_level)
              interaction_results <- rbind(interaction_results, data.frame(
                Year = year,
                Y_Variable = y_var,
                X1_Variable = x1_var,
                X2_Variable = x2_var,
                Q_interaction = inter_res$q_interaction,
                Interaction_Type = inter_res$interaction_type,
                Q_X1 = inter_res$q1,
                Q_X2 = inter_res$q2
              ))
            }
          }
        }
      }
    }
  }
}

# ----------------- 输出结果 CSV -----------------
write.csv(all_results, file.path(output_path, "geodetector_results.csv"), row.names = FALSE)
write.csv(interaction_results, file.path(output_path, "interaction_results.csv"), row.names = FALSE)
cat("结果已保存到CSV文件:", output_path, "\n")

# ----------------- 可视化 -----------------
cat("创建可视化图表...\n")

# 1) 热力图
create_heatmap <- function(y_variable) {
  data_subset <- all_results %>%
    filter(.data$Y_Variable == .env$y_variable, !is.na(Q_statistic))
  if (nrow(data_subset) == 0) return(list(plot = NULL, data = NULL))
  
  heatmap_data <- data_subset %>%
    select(Year, X_Variable, Q_statistic) %>%
    dcast(X_Variable ~ Year, value.var = "Q_statistic")
  
  plot_data_list[[paste0("heatmap_", y_variable)]] <<- heatmap_data
  
  rownames(heatmap_data) <- heatmap_data$X_Variable
  heatmap_data$X_Variable <- NULL
  heatmap_matrix <- as.matrix(heatmap_data)
  
  melted_data <- melt(heatmap_matrix)
  colnames(melted_data) <- c("X_Variable", "Year", "Q_statistic")
  
  p <- ggplot(melted_data, aes(x = Year, y = X_Variable, fill = Q_statistic)) +
    geom_tile() +
    scale_fill_gradient2(low = "blue", mid = "white", high = "red",
                         midpoint = 0.5, na.value = "grey90", name = "Q统计量") +
    theme_minimal() +
    labs(title = paste("地理探测器Q统计量热力图 -", y_variable),
         x = "年份", y = "自变量") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1),
          plot.title  = element_text(hjust = 0.5))
  list(plot = p, data = heatmap_data)
}

# 2) 时间序列
create_timeseries <- function(y_variable) {
  data_subset <- all_results %>%
    filter(.data$Y_Variable == .env$y_variable, !is.na(Q_statistic))
  if (nrow(data_subset) == 0) return(list(plot = NULL, data = NULL))
  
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
  list(plot = p, data = timeseries_data)
}

# 3) 平均 Q 值柱状图
create_barplot <- function(y_variable) {
  data_subset <- all_results %>%
    filter(.data$Y_Variable == .env$y_variable, !is.na(Q_statistic))
  if (nrow(data_subset) == 0) return(list(plot = NULL, data = NULL))
  
  avg_q <- data_subset %>%
    group_by(X_Variable) %>%
    summarise(Mean_Q = mean(Q_statistic, na.rm = TRUE),
              SE_Q   = sd(Q_statistic, na.rm = TRUE) / sqrt(n()),
              SD_Q   = sd(Q_statistic, na.rm = TRUE),
              Count  = n(), .groups = 'drop') %>%
    arrange(desc(Mean_Q))
  
  plot_data_list[[paste0("barplot_", y_variable)]] <<- as.data.frame(avg_q)
  
  p <- ggplot(avg_q, aes(x = reorder(X_Variable, Mean_Q), y = Mean_Q)) +
    geom_col(fill = "steelblue", alpha = 0.7) +
    geom_errorbar(aes(ymin = Mean_Q - SE_Q, ymax = Mean_Q + SE_Q), width = 0.2) +
    coord_flip() +
    theme_minimal() +
    labs(title = paste("平均Q统计量排序 -", y_variable),
         x = "自变量", y = "平均Q统计量") +
    theme(plot.title = element_text(hjust = 0.5))
  list(plot = p, data = avg_q)
}

# 生成图并保存
plots_list <- list()
for (y_var in y_vars) {
  res1 <- create_heatmap(y_var)
  if (!is.null(res1$plot)) {
    plots_list[[paste0("heatmap_", y_var)]] <- res1$plot
    ggsave(file.path(output_path, paste0("heatmap_", y_var, ".png")),
           res1$plot, width = 12, height = 8, dpi = 300)
  }
  res2 <- create_timeseries(y_var)
  if (!is.null(res2$plot)) {
    plots_list[[paste0("timeseries_", y_var)]] <- res2$plot
    ggsave(file.path(output_path, paste0("timeseries_", y_var, ".png")),
           res2$plot, width = 12, height = 8, dpi = 300)
  }
  res3 <- create_barplot(y_var)
  if (!is.null(res3$plot)) {
    plots_list[[paste0("barplot_", y_var)]] <- res3$plot
    ggsave(file.path(output_path, paste0("barplot_", y_var, ".png")),
           res3$plot, width = 10, height = 8, dpi = 300)
  }
}

# 4) 交互类型分布图
if (nrow(interaction_results) > 0) {
  interaction_summary <- interaction_results %>%
    filter(!is.na(Q_interaction)) %>%
    group_by(Y_Variable, Interaction_Type) %>%
    summarise(Count = n(), .groups = 'drop')
  
  plot_data_list[["interaction_types"]] <- as.data.frame(interaction_summary)
  
  interaction_plot <- ggplot(interaction_summary, aes(x = Interaction_Type, y = Count, fill = Y_Variable)) +
    geom_col(position = "dodge") +
    theme_minimal() +
    labs(title = "变量交互类型分布",
         x = "交互类型", y = "数量", fill = "因变量") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1),
          plot.title  = element_text(hjust = 0.5))
  
  ggsave(file.path(output_path, "interaction_types.png"),
         interaction_plot, width = 12, height = 8, dpi = 300)
}

# ----------------- 汇总与 Excel 导出 -----------------
cat("\n=== 分析结果汇总 ===\n")
cat("总记录数:", nrow(all_results), "\n")
cat("有效Q统计量数量:", sum(!is.na(all_results$Q_statistic)), "\n")
cat("显著性水平统计:\n")
print(table(all_results$Significance))

avg_results <- all_results %>%
  filter(!is.na(Q_statistic)) %>%
  group_by(Y_Variable, X_Variable) %>%
  summarise(Mean_Q = mean(Q_statistic),
            SD_Q = sd(Q_statistic),
            Significant_Count = sum(P_value < 0.05, na.rm = TRUE),
            Total_Count = n(), .groups = 'drop') %>%
  arrange(Y_Variable, desc(Mean_Q))
print(avg_results)

cat("\n创建Excel文件...\n")
wb <- createWorkbook()
addWorksheet(wb, "geodetector_results"); writeData(wb, "geodetector_results", all_results)
addWorksheet(wb, "interaction_results"); writeData(wb, "interaction_results", interaction_results)
addWorksheet(wb, "summary_statistics");  writeData(wb, "summary_statistics",  avg_results)

for (sheet_name in names(plot_data_list)) {
  if (!is.null(plot_data_list[[sheet_name]]) && nrow(plot_data_list[[sheet_name]]) > 0) {
    safe_sheet_name <- substr(sheet_name, 1, 31)
    addWorksheet(wb, safe_sheet_name)
    writeData(wb, safe_sheet_name, plot_data_list[[sheet_name]])
  }
}
excel_file_path <- file.path(output_path, "geodetector_analysis_complete.xlsx")
saveWorkbook(wb, excel_file_path, overwrite = TRUE)
cat("Excel文件已保存:", excel_file_path, "\n")

cat("\n所有图表已保存到:", output_path, "\n")
cat("分析完成！\n")
