# =========================
# 地理探测器（单因子 + 双因子）- CSV版（统一样本 + 可检测削弱型）
# =========================

library(dplyr)
library(openxlsx)

# Historical research script, NOT the recommended interaction-analysis implementation.
# See docs/ISLAND_ANALYSIS.md for sample-filtering and inference limitations.
# Public packaging: private paths replaced by an environment variable; analysis unchanged.
# -------- 路径与参数 --------
data_path <- Sys.getenv("ISLAND_INPUT_DIR")
if (!nzchar(data_path) || !dir.exists(data_path)) stop("Set ISLAND_INPUT_DIR to a CSV directory")


output_path <- file.path(data_path, "results_weaken_fix")
if (!dir.exists(output_path)) dir.create(output_path, recursive = TRUE)

# y_col  <- "xiangxian0009_tif"
# x_cols <- c(
#   "GDP10009avg_normalized_tif",
#   "GDP20009avg_normalized_tif",
#   "GDP30009avg_normalized_tif",
#   "area0009avg_normalized_tif",
#   "bkl0009avg_normalized_tif",
#   "cshl0009avg_normalized_tif",
#   "gld10009avg_normalized_tif",
#   "gld20009avg_normalized_tif",
#   "js0009avg_normalized_tif",
#   "rhj0009avg_normalized_tif",
#   "szx0009avg_normalized_tif",
#   "tdly0009avg_normalized_tif",
#   "zbhfl0009avg_normalized_tif"
# )
# 变量设定
y_col  <- "xiangxian0920_tif"
x_cols <- c(
  "GDP11020avg_normalized_tif",
  "GDP21020avg_normalized_tif",
  "GDP31020avg_normalized_tif",
  "area1020avg_normalized_tif",
  "bkl1020avg_normalized_tif",
  "cshl1020avg_normalized_tif",
  "gld11020avg_normalized_tif",
  "gld21020avg_normalized_tif",
  "js1020avg_normalized_tif",
  "rhj1020avg_normalized_tif",
  "szx1020avg_normalized_tif",
  "tdly1020avg_normalized_tif",
  "zbhfl1020avg_normalized_tif"
)
min_per_level <- 30   # 每类最小样本数

# -------- 显著性星号函数 --------
sig_code <- function(p) {
  ifelse(is.na(p), "Unknown",
         ifelse(p < 0.001, "***",
                ifelse(p < 0.01,  "**",
                       ifelse(p < 0.05, "*", "ns"))))
}

# -------- 单因子地理探测器 --------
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
  list(q = q, p_value = p_value, n_samples = n)
}

# -------- 双因子交互探测器（优化版）--------
interaction_detector <- function(y, x1, x2, min_per_level = 30) {
  # 统一样本集
  cc_all <- complete.cases(y, x1, x2)
  y_clean <- y[cc_all]
  x1_clean <- x1[cc_all]
  x2_clean <- x2[cc_all]
  
  if (length(y_clean) < 10) {
    return(list(q_interaction = NA_real_, p_value = NA_real_,
                interaction_type = "Insufficient data", 
                q1 = NA_real_, q2 = NA_real_, n_samples = 0))
  }
  
  # 单因子 q
  gd1 <- geodetector(y_clean, x1_clean, min_per_level)
  gd2 <- geodetector(y_clean, x2_clean, min_per_level)
  q1 <- gd1$q; q2 <- gd2$q
  
  # 交互项
  x12 <- interaction(as.factor(x1_clean), as.factor(x2_clean), drop = TRUE)
  tbl12 <- table(x12)
  keep12 <- names(tbl12)[tbl12 >= min_per_level]
  x12[!(x12 %in% keep12)] <- NA
  cc12 <- complete.cases(y_clean, x12)
  y12 <- y_clean[cc12]; x12 <- droplevels(x12[cc12])
  
  gd12 <- geodetector(y12, x12, min_per_level)
  q12 <- gd12$q; p12 <- gd12$p_value
  
  # ---------- 改进版交互类型判断 ----------
  if (any(is.na(c(q1, q2, q12)))) {
    itype <- "Unknown"
  } else {
    eps <- 1e-3   # 放宽阈值，提高Weaken检测率
    if (q12 + eps < min(q1, q2)) {
      itype <- "Weaken, nonlinear"
    } else if (q12 + eps < max(q1, q2)) {
      itype <- "Weaken, univariate"
    } else if (abs(q12 - max(q1, q2)) <= eps) {
      itype <- "Independent"
    } else if (q12 > max(q1, q2) + eps && q12 <= (q1 + q2) + eps) {
      itype <- "Enhance, bivariate"
    } else if (q12 > (q1 + q2) + eps) {
      itype <- "Enhance, nonlinear"
    } else {
      itype <- "Independent"
    }
  }
  
  list(q_interaction = q12, p_value = p12, interaction_type = itype,
       q1 = q1, q2 = q2, n_samples = length(y_clean))
}

# ---------------- 合并所有CSV ----------------
island_files <- list.files(data_path, pattern = "\\.csv$", full.names = TRUE)
cat("发现文件数：", length(island_files), "\n")

all_data_list <- lapply(island_files, function(fp) {
  df <- tryCatch(read.csv(fp, stringsAsFactors = FALSE, check.names = FALSE),
                 error = function(e) NULL)
  if (!is.null(df)) df$Source <- basename(fp)
  df
})
merged_data <- bind_rows(all_data_list)
cat("合并完成，总行数：", nrow(merged_data), "\n")

# 检查列
if (!y_col %in% names(merged_data)) stop("缺少 Y 列：", y_col)
x_avail <- x_cols[x_cols %in% names(merged_data)]
if (length(x_avail) == 0) stop("没有可用 X 列")

y <- merged_data[[y_col]]

# ---------------- 运行地理探测器 ----------------
all_rows <- list()

# 单因子
for (xv in x_avail) {
  gd <- geodetector(y, merged_data[[xv]], min_per_level)
  all_rows[[length(all_rows) + 1]] <- data.frame(
    Type = "single", Y = y_col, X = xv,
    Q = gd$q, P_value = gd$p_value, 
    Significance = sig_code(gd$p_value),
    Interaction_Type = NA_character_, 
    N_Samples = gd$n_samples, stringsAsFactors = FALSE
  )
}

# 双因子
if (length(x_avail) >= 2) {
  combs <- combn(x_avail, 2, simplify = FALSE)
  for (k in seq_along(combs)) {
    x1n <- combs[[k]][1]; x2n <- combs[[k]][2]
    res <- interaction_detector(y, merged_data[[x1n]], merged_data[[x2n]], min_per_level)
    all_rows[[length(all_rows) + 1]] <- data.frame(
      Type = "double", Y = y_col, X = paste0(x1n, " * ", x2n),
      Q = res$q_interaction, P_value = res$p_value,
      Significance = sig_code(res$p_value),
      Interaction_Type = res$interaction_type,
      N_Samples = res$n_samples, stringsAsFactors = FALSE
    )
  }
}

results <- bind_rows(all_rows)

# ---------------- 输出结果 ----------------
out_csv <- file.path(output_path, "geodetector_results_weakenfix.csv")
write.csv(results, out_csv, row.names = FALSE, fileEncoding = "UTF-8")
cat("✅ 已导出完整结果：", out_csv, "\n")

# Top3摘要
top_single <- results %>% filter(Type == "single", is.finite(Q)) %>% 
  arrange(desc(Q)) %>% slice_head(n = 3)
top_double <- results %>% filter(Type == "double", is.finite(Q)) %>%
  arrange(desc(Q)) %>% slice_head(n = 3)

wb <- createWorkbook()
addWorksheet(wb, "Top3_Single")
writeData(wb, "Top3_Single", top_single)
addWorksheet(wb, "Top3_Double")
writeData(wb, "Top3_Double", top_double)
saveWorkbook(wb, file.path(output_path, "geodetector_summary_weakenfix.xlsx"), overwrite = TRUE)

cat("✅ 导出Top3摘要完成\n")
