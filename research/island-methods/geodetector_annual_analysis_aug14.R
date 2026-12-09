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
months <- c("a", "b")   # ✅ a/b 文件命名

if (!dir.exists(output_path)) {
  dir.create(output_path, recursive = TRUE)
  cat("已创建输出目录:", output_path, "\n")
}

# 变量设置
y_vars <- c("HAI", "EQI")
x_vars <- c('FVC','Rain','LST','GDP1','GDP2','GDP3','Edu','Urban','Landuse','szx','gld')

# -------- 核心函数：单因子 geodetector --------
geodetector <- function(y, x, min_per_level = 10) {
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
interaction_detector <- function(y, x1, x2, min_per_level = 10) {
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
min_per_level <- 10   # ✅ 调低，避免被过滤完

for (year in years) {
  cat(paste("处理年份:", year, "\n"))
  
  year_data <- data.frame()
  for (month in months) {
    file_name <- paste0("zhoushan_", year, month, ".csv")  # ✅ a/b 命名
    file_path <- file.path(data_path, file_name)
    if (file.exists(file_path)) {
      month_data <- read.csv(file_path, stringsAsFactors = FALSE)
      month_data$year  <- year
      month_data$month <- month
      year_data <- rbind(year_data, month_data)
      cat("✅ 成功读取:", file_name, " 行数:", nrow(month_data), "\n")
    } else {
      cat("⚠️ 文件不存在:", file_path, "\n")
    }
  }
  if (nrow(year_data) == 0) {
    cat(paste("跳过年份", year, ": 无数据\n"))
    next
  }
  
  
  # 每个因变量
  for (y_var in y_vars) {
    if (!y_var %in% colnames(year_data)) {
      cat(paste("⚠️ 警告: 变量", y_var, "不存在于", year, "年数据中\n"))
      next
    }
    y_data <- year_data[[y_var]]
    
    single_q_vec <- list()
    for (x_var in x_vars) {
      if (!x_var %in% colnames(year_data)) {
        cat(paste("⚠️ 警告: 变量", x_var, "不存在于", year, "年数据中\n"))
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

# ----------------- 输出结果 -----------------
write.csv(all_results, file.path(output_path, "geodetector_results.csv"), row.names = FALSE)
write.csv(interaction_results, file.path(output_path, "interaction_results.csv"), row.names = FALSE)
cat("结果已保存到CSV文件:", output_path, "\n")
