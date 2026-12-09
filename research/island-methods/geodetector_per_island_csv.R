# =========================
# 地理探测器（单因子 + 双因子）— 每岛一CSV版
# =========================

# 依赖
library(dplyr)
library(openxlsx)

# -------- 路径与参数 --------
data_path   <- "data/LOCAL_PATH_01/"
output_path <- file.path(data_path, "results")
if (!dir.exists(output_path)) dir.create(output_path, recursive = TRUE)

# 变量设定
y_col  <- "xiangxian0920_tif"
x_cols <- c(
  "GDP11020avg_normalized_tif",
  "GDP21020avg_normalized_tif",
  "GDP31020avg_normalized_tif",
  "bkl1020avg_normalized_tif",
  "cshl1020avg_normalized_tif",
  "gld1020avg_normalized_tif",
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

# ----------------- 主流程 -----------------
island_files <- list.files(data_path, pattern = "\\.csv$", full.names = TRUE)
all_rows <- list()

cat("开始处理，共发现 CSV：", length(island_files), "\n")

for (fp in island_files) {
  island <- tools::file_path_sans_ext(basename(fp))
  message("处理岛屿：", island)
  
  # 用 check.names = FALSE 保留原始列名（含下划线/数字）
  df <- tryCatch(read.csv(fp, stringsAsFactors = FALSE, check.names = FALSE),
                 error = function(e) NULL)
  if (is.null(df)) { warning("读取失败：", fp); next }
  
  if (!y_col %in% names(df)) {
    warning("缺少 Y 列：", y_col, " —— 跳过：", fp)
    next
  }
  
  # 筛掉不存在的 X 列，避免报错
  x_avail <- x_cols[x_cols %in% names(df)]
  if (length(x_avail) == 0) {
    warning("该文件无任何 X 列匹配 —— 跳过：", fp)
    next
  }
  
  y <- df[[y_col]]
  
  # ---- 单因子 ----
  for (xv in x_avail) {
    xr <- df[[xv]]
    gd <- geodetector(y, xr, min_per_level = min_per_level)
    all_rows[[length(all_rows) + 1]] <- data.frame(
      Island = island,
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
    for (i in 1:(length(x_avail) - 1)) {
      for (j in (i + 1):length(x_avail)) {
        x1n <- x_avail[i]; x2n <- x_avail[j]
        res <- interaction_detector(y, df[[x1n]], df[[x2n]], min_per_level = min_per_level)
        all_rows[[length(all_rows) + 1]] <- data.frame(
          Island = island,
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
}

# 合并结果
results <- if (length(all_rows)) bind_rows(all_rows) else {
  stop("未得到任何结果，请检查数据与列名。")
}

# 写出：单因子+双因子合并在同一个 CSV
out_csv <- file.path(output_path, "geodetector_single_double_all_islands.csv")
write.csv(results, out_csv, row.names = FALSE, fileEncoding = "UTF-8")
cat("已导出：", out_csv, "\n")

# 生成 Top3（每岛：单因子前三 + 双因子前三），一个 sheet
top3_list <- list()

for (isl in unique(results$Island)) {
  sub <- results %>% filter(Island == isl)
  
  top_single <- sub %>%
    filter(Type == "single", is.finite(Q)) %>%
    arrange(desc(Q)) %>% slice_head(n = 3) %>%
    transmute(Island, Type, Y, X, Q, Significance)
  
  top_double <- sub %>%
    filter(Type == "double", is.finite(Q)) %>%
    arrange(desc(Q)) %>% slice_head(n = 3) %>%
    transmute(Island, Type, Y, X, Q, Significance)
  
  top3_list[[isl]] <- bind_rows(top_single, top_double)
}

top3 <- if (length(top3_list)) bind_rows(top3_list) else NULL

wb <- createWorkbook()
addWorksheet(wb, "Top3")
writeData(wb, "Top3", top3)

out_xlsx <- file.path(output_path, "geodetector_summary.xlsx")
saveWorkbook(wb, out_xlsx, overwrite = TRUE)
cat("已导出：", out_xlsx, "\n")

cat("全部完成！\n")
