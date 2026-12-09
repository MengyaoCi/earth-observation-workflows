# =========================
# 地理探测器（单因子 + 交互）单年分析脚本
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

if (!dir.exists(output_path)) {
  dir.create(output_path, recursive = TRUE)
  cat("已创建输出目录:", output_path, "\n")
}

# 变量设置
y_vars <- c("xiangxian0009.tif")
x_vars <- c('GDP10009avg_normalized.tif','GDP20009avg_normalized.tif','GDP30009avg_normalized.tif',
            'bkl0009avg_normalized.tif','cshl0009avg_normalized.tif','gld0009avg_normalized.tif',
            'js0009avg_normalized.tif','rhj0009avg_normalized.tif','szx0009avg_normalized.tif',
            'tdly0009avg_normalized.tif','zbhfl0009avg_normalized.tif')

# -------- 核心函数：单因子 geodetector（因子化 + 稀疏层处理）--------
geodetector <- function(y, x, min_per_level = 30) {
  # 去 NA
  cc <- complete.cases(y, x)
  y <- y[cc]; x <- x[cc]
  if (length(y) < 10) return(list(q = NA_real_, p_value = NA_real_))
  
  # 因子化
  x <- as.factor(x)
  
  # 合并/剔除样本过少的层
  tbl <- table(x)
  keep_lv <- names(tbl)[tbl >= min_per_level]
  x[!(x %in% keep_lv)] <- NA
  cc2 <- complete.cases(y, x)
  y <- y[cc2]; x <- droplevels(x[cc2])
  
  k <- nlevels(x); n <- length(y)
  if (n < 10 || k < 2) return(list(q = NA_real_, p_value = NA_real_))
  
  # 总方差与层内方差
  SST <- sum((y - mean(y))^2)
  SSW <- sum(tapply(y, x, function(g) sum((g - mean(g))^2)))
  q <- ifelse(SST > 0, 1 - SSW / SST, NA_real_)
  
  # F 与 p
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

# -------- 交互探测器（interaction() 联合分层 + 正确类型判定）--------
interaction_detector <- function(y, x1, x2, min_per_level = 30) {
  
  # 单变量 q1/q2（各自做一次稀疏层处理）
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
  
  # 联合分层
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
  
  # 交互类型判定
  # 非线性增强:       q12 > q1 + q2
  # 双因子增强:       max(q1,q2) < q12 && q12 <= q1 + q2
  # （可选）独立:     |q12 - (q1 + q2)| < eps
  # 单因子减弱:       q12 <= max(q1, q2)
  eps <- 1e-6
  if (q12 > (q1 + q2) + eps) {
    itype <- "Enhance, nonlinear"
  } else if (q12 > max(q1, q2) + eps && q12 <= (q1 + q2) + eps) {
    itype <- "Enhance, bivariate"
  } else if (abs(q12 - (q1 + q2)) <= eps) {
    itype <- "Independent (approx.)"
  } else { # q12 <= max(q1,q2)
    itype <- "Weaken, univariate"
  }
  
  list(q_interaction = q12, interaction_type = itype, q1 = q1, q2 = q2)
}

# ----------------- 结果容器 -----------------
all_results <- data.frame()
interaction_results <- data.frame()
plot_data_list <- list()

# ----------------- 主分析 -----------------
cat("开始地理探测器单年分析...\n")

# 稀疏层阈值，可按样本量调整
min_per_level <- 30

# 读取所有CSV文件并合并
cat("读取数据文件...\n")
csv_files <- list.files(data_path, pattern = "\\.csv$", full.names = TRUE)

if (length(csv_files) == 0) {
  stop("错误：在指定路径中未找到CSV文件")
}

# 合并所有CSV文件
combined_data <- data.frame()
for (file_path in csv_files) {
  cat("读取文件:", basename(file_path), "\n")
  file_data <- read.csv(file_path, stringsAsFactors = FALSE)
  combined_data <- rbind(combined_data, file_data)
}

if (nrow(combined_data) == 0) {
  stop("错误：没有读取到任何数据")
}

cat("合并后数据行数:", nrow(combined_data), "\n")
cat("数据列名:", paste(colnames(combined_data), collapse = ", "), "\n")

# 检查变量是否存在
missing_y <- y_vars[!y_vars %in% colnames(combined_data)]
missing_x <- x_vars[!x_vars %in% colnames(combined_data)]

if (length(missing_y) > 0) {
  cat("警告：因变量不存在:", paste(missing_y, collapse = ", "), "\n")
}
if (length(missing_x) > 0) {
  cat("警告：自变量不存在:", paste(missing_x, collapse = ", "), "\n")
}

# 只保留存在的变量
y_vars <- y_vars[y_vars %in% colnames(combined_data)]
x_vars <- x_vars[x_vars %in% colnames(combined_data)]

# 每个因变量
for (y_var in y_vars) {
  cat("分析因变量:", y_var, "\n")
  y_data <- combined_data[[y_var]]
  
  # ------- 单因子：所有自变量 -------
  single_q_vec <- list()
  for (x_var in x_vars) {
    cat("  - 分析自变量:", x_var, "\n")
    x_data <- combined_data[[x_var]]
    result <- geodetector(y_data, x_data, min_per_level = min_per_level)
    all_results <- rbind(all_results, data.frame(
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
  
  # ------- 交互：所有变量两两组合 -------
  cat("  - 进行交互分析...\n")
  single_q_df <- data.frame(
    X_Variable = names(single_q_vec),
    Q = unlist(single_q_vec),
    stringsAsFactors = FALSE
  ) %>% filter(!is.na(Q))
  
  if (nrow(single_q_df) >= 2) {
    # 使用所有有效的自变量进行交互分析
    valid_x_vars <- single_q_df$X_Variable
    
    if (length(valid_x_vars) >= 2) {
      interaction_count <- 0
      total_interactions <- choose(length(valid_x_vars), 2)
      
      for (i in 1:(length(valid_x_vars)-1)) {
        for (j in (i+1):length(valid_x_vars)) {
          interaction_count <- interaction_count + 1
          cat("    交互分析进度:", interaction_count, "/", total_interactions, "\n")
          
          x1_var <- valid_x_vars[i]
          x2_var <- valid_x_vars[j]
          
          x1_data <- combined_data[[x1_var]]
          x2_data <- combined_data[[x2_var]]
          inter_res <- interaction_detector(y_data, x1_data, x2_data,
                                            min_per_level = min_per_level)
          interaction_results <- rbind(interaction_results, data.frame(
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

# ----------------- 输出结果 CSV -----------------
write.csv(all_results, file.path(output_path, "geodetector_results.csv"), row.names = FALSE)
write.csv(interaction_results, file.path(output_path, "interaction_results.csv"), row.names = FALSE)
cat("结果已保存到CSV文件:", output_path, "\n")

# ----------------- 可视化 -----------------
cat("创建可视化图表...\n")

# 1) Q统计量柱状图
for (y_var in y_vars) {
  data_subset <- all_results %>%
    filter(Y_Variable == y_var, !is.na(Q_statistic))
  
  if (nrow(data_subset) > 0) {
    # 按Q值降序排列
    data_subset <- data_subset %>% arrange(desc(Q_statistic))
    
    plot_data_list[[paste0("barplot_", y_var)]] <- data_subset
    
    p <- ggplot(data_subset, aes(x = reorder(X_Variable, Q_statistic), y = Q_statistic)) +
      geom_col(aes(fill = Significance), alpha = 0.8) +
      scale_fill_manual(values = c("***" = "red", "**" = "orange", "*" = "yellow", "ns" = "grey")) +
      coord_flip() +
      theme_minimal() +
      labs(title = paste("地理探测器Q统计量 -", y_var),
           x = "自变量", y = "Q统计量", fill = "显著性") +
      theme(plot.title = element_text(hjust = 0.5))
    
    ggsave(file.path(output_path, paste0("barplot_", y_var, ".png")),
           p, width = 12, height = 8, dpi = 300)
  }
}

# 2) 交互类型分布图
if (nrow(interaction_results) > 0) {
  interaction_summary <- interaction_results %>%
    filter(!is.na(Q_interaction)) %>%
    group_by(Y_Variable, Interaction_Type) %>%
    summarise(Count = n(), .groups = 'drop')
  
  plot_data_list[["interaction_types"]] <- as.data.frame(interaction_summary)
  
  if (nrow(interaction_summary) > 0) {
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
}

# 3) Top 10 交互效应图
if (nrow(interaction_results) > 0) {
  top_interactions <- interaction_results %>%
    filter(!is.na(Q_interaction)) %>%
    arrange(desc(Q_interaction)) %>%
    head(10) %>%
    mutate(Interaction_Name = paste(X1_Variable, "×", X2_Variable, sep = "\n"))
  
  if (nrow(top_interactions) > 0) {
    plot_data_list[["top_interactions"]] <- top_interactions
    
    p_interact <- ggplot(top_interactions, aes(x = reorder(Interaction_Name, Q_interaction), 
                                               y = Q_interaction, fill = Interaction_Type)) +
      geom_col(alpha = 0.8) +
      coord_flip() +
      theme_minimal() +
      labs(title = "Top 10 变量交互效应",
           x = "变量交互", y = "交互Q统计量", fill = "交互类型") +
      theme(plot.title = element_text(hjust = 0.5))
    
    ggsave(file.path(output_path, "top_interactions.png"),
           p_interact, width = 12, height = 8, dpi = 300)
  }
}

# ----------------- 汇总与 Excel 导出 -----------------
cat("\n=== 分析结果汇总 ===\n")
cat("总记录数:", nrow(all_results), "\n")
cat("有效Q统计量数量:", sum(!is.na(all_results$Q_statistic)), "\n")
cat("显著性水平统计:\n")
print(table(all_results$Significance))

# 单因子结果汇总
single_summary <- all_results %>%
  filter(!is.na(Q_statistic)) %>%
  arrange(desc(Q_statistic))

cat("\n单因子探测结果排序:\n")
print(single_summary)

# 交互结果汇总
if (nrow(interaction_results) > 0) {
  interaction_summary_detailed <- interaction_results %>%
    filter(!is.na(Q_interaction)) %>%
    arrange(desc(Q_interaction))
  
  cat("\n交互探测结果前10名:\n")
  print(head(interaction_summary_detailed, 10))
  
  cat("\n交互类型统计:\n")
  print(table(interaction_results$Interaction_Type))
}

# 创建Excel文件
cat("\n创建Excel文件...\n")
wb <- createWorkbook()

# 添加工作表
addWorksheet(wb, "单因子结果")
writeData(wb, "单因子结果", all_results)

addWorksheet(wb, "交互结果")
writeData(wb, "交互结果", interaction_results)

addWorksheet(wb, "单因子汇总")
writeData(wb, "单因子汇总", single_summary)

if (nrow(interaction_results) > 0) {
  addWorksheet(wb, "交互汇总")
  writeData(wb, "交互汇总", interaction_summary_detailed)
}

# 添加可视化数据
for (sheet_name in names(plot_data_list)) {
  if (!is.null(plot_data_list[[sheet_name]]) && nrow(plot_data_list[[sheet_name]]) > 0) {
    safe_sheet_name <- substr(sheet_name, 1, 31)
    addWorksheet(wb, safe_sheet_name)
    writeData(wb, safe_sheet_name, plot_data_list[[sheet_name]])
  }
}

excel_file_path <- file.path(output_path, "geodetector_single_year_analysis.xlsx")
saveWorkbook(wb, excel_file_path, overwrite = TRUE)
cat("Excel文件已保存:", excel_file_path, "\n")

cat("\n所有图表已保存到:", output_path, "\n")
cat("单年地理探测器分析完成！\n")
