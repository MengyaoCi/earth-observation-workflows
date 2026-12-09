# =========================
# 地理探测器（单因子 + 双因子）一CSV版（合并所有数据）
# =========================

# 依赖
library(dplyr)
library(openxlsx)

# -------- 路径与参数 --------
data_path   <- "data/LOCAL_PATH_01/"
output_path <- file.path(data_path, "results")
if (!dir.exists(output_path)) dir.create(output_path, recursive = TRUE)

# 变量设定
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

# 每类的最小样本数（类别阈值），如需放宽可改小
min_per_level <- 30

# -------- 工具函数：显著性星号 --------
sig_code <- function(p) {
  ifelse(is.na(p), "Unknown",
         ifelse(p < 0.001, "***",
                ifelse(p < 0.01,  "**",
                       ifelse(p < 0.05, "*", "ns"))))
}

# -------- 单因子 geodetector --------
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

# -------- 双因子交互探测器（返回 q12 与 p12 及交互类型） --------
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
  
  gd12 <- geodetector(y12, x12, min_per_level)
  q12 <- gd12$q
  p12 <- gd12$p_value
  
  if (any(is.na(c(q1, q2, q12)))) {
    return(list(q_interaction = NA_real_, p_value = NA_real_,
                interaction_type = "Unknown", q1 = q1, q2 = q2))
  }
  eps <- 1e-6
  itype <-
    if (q12 > (q1 + q2) + eps) {
      "Enhance, nonlinear"
    } else if (q12 > max(q1, q2) + eps && q12 <= (q1 + q2) + eps) {
      "Enhance, bivariate"
    } else if (abs(q12 - (q1 + q2)) <= eps) {
      "Independent (approx.)"
    } else {
      "Weaken, univariate"
    }
  list(q_interaction = q12, p_value = p12, interaction_type = itype, q1 = q1, q2 = q2)
}

# ----------------- 主流程：先合并所有CSV -----------------
island_files <- list.files(data_path, pattern = "\\.csv$", full.names = TRUE)
cat("开始读取并合并 CSV，共发现：", length(island_files), "个文件\n")

all_data_list <- list()

for (fp in island_files) {
  island <- tools::file_path_sans_ext(basename(fp))
  message("读取文件：", island)
  
  # 用 check.names = FALSE 保留原始列名（含下划线/数字）
  df <- tryCatch(read.csv(fp, stringsAsFactors = FALSE, check.names = FALSE),
                 error = function(e) NULL)
  if (is.null(df)) { 
    warning("读取失败：", fp)
    next 
  }
  
  # 添加岛屿标识列（可选，用于追溯数据来源）
  df$Island_Source <- island
  
  all_data_list[[length(all_data_list) + 1]] <- df
}

# 合并所有数据为一个大数据框
if (length(all_data_list) == 0) {
  stop("未成功读取任何CSV文件，请检查路径和文件。")
}

merged_data <- bind_rows(all_data_list)
cat("数据合并完成，总行数：", nrow(merged_data), "\n")

# 检查必需列
if (!y_col %in% names(merged_data)) {
  stop("合并后的数据缺少 Y 列：", y_col)
}

# 筛掉不存在的 X 列
x_avail <- x_cols[x_cols %in% names(merged_data)]
if (length(x_avail) == 0) {
  stop("合并后的数据无任何 X 列匹配")
}

cat("可用的 X 变量数：", length(x_avail), "\n")

# 提取 Y 和 X 数据
y <- merged_data[[y_col]]

# ----------------- 计算地理探测器结果 -----------------
all_rows <- list()

# ---- 单因子 ----
cat("开始计算单因子地理探测器...\n")
for (xv in x_avail) {
  message("  处理单因子：", xv)
  xr <- merged_data[[xv]]
  gd <- geodetector(y, xr, min_per_level = min_per_level)
  all_rows[[length(all_rows) + 1]] <- data.frame(
    Type = "single",
    Y = y_col,
    X = xv,
    X1 = NA_character_,
    X2 = NA_character_,
    Q = gd$q,
    P_value = gd$p_value,
    Significance = sig_code(gd$p_value),
    Interaction_Type = NA_character_,
    stringsAsFactors = FALSE
  )
}

# ---- 双因子（两两组合）----
if (length(x_avail) >= 2) {
  cat("开始计算双因子交互探测器...\n")
  total_pairs <- choose(length(x_avail), 2)
  pair_count <- 0
  
  for (i in 1:(length(x_avail) - 1)) {
    for (j in (i + 1):length(x_avail)) {
      pair_count <- pair_count + 1
      x1n <- x_avail[i]; x2n <- x_avail[j]
      message("  处理双因子 (", pair_count, "/", total_pairs, ")：", x1n, " * ", x2n)
      
      res <- interaction_detector(y, merged_data[[x1n]], merged_data[[x2n]], 
                                  min_per_level = min_per_level)
      all_rows[[length(all_rows) + 1]] <- data.frame(
        Type = "double",
        Y = y_col,
        X = paste0(x1n, " * ", x2n),
        X1 = x1n,
        X2 = x2n,
        Q = res$q_interaction,
        P_value = res$p_value,
        Significance = sig_code(res$p_value),
        Interaction_Type = res$interaction_type,
        stringsAsFactors = FALSE
      )
    }
  }
}

# 合并结果
results <- bind_rows(all_rows)

# 写出：单因子+双因子合并在同一个 CSV
out_csv <- file.path(output_path, "geodetector_single_double_merged1020.csv") #⭐⭐⭐
write.csv(results, out_csv, row.names = FALSE, fileEncoding = "UTF-8")
cat("已导出完整结果：", out_csv, "\n")

# 生成 Top3（单因子前三 + 双因子前三）
cat("生成Top3摘要...\n")

top_single <- results %>%
  filter(Type == "single", is.finite(Q)) %>%
  arrange(desc(Q)) %>% 
  slice_head(n = 3) %>%
  transmute(Type, Y, X, Q, Significance)

top_double <- results %>%
  filter(Type == "double", is.finite(Q)) %>%
  arrange(desc(Q)) %>% 
  slice_head(n = 3) %>%
  transmute(Type, Y, X, Q, Significance)

top3 <- bind_rows(top_single, top_double)

# 导出Excel
wb <- createWorkbook()
addWorksheet(wb, "Top3_Merged")
writeData(wb, "Top3_Merged", top3)

out_xlsx <- file.path(output_path, "geodetector_summary_merged1020.xlsx") #⭐⭐⭐
saveWorkbook(wb, out_xlsx, overwrite = TRUE)
cat("已导出Top3摘要：", out_xlsx, "\n")

cat("\n全部完成！\n")
cat("数据来源：", length(island_files), "个CSV文件\n")
cat("总样本数：", nrow(merged_data), "行\n")
cat("单因子结果数：", sum(results$Type == "single"), "\n")
cat("双因子结果数：", sum(results$Type == "double"), "\n")
