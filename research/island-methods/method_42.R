library(terra)
library(SiZer)
library(openxlsx)

# 设置路径
folder_path <- "data/LOCAL_PATH_01/"
years <- 2000:2020
file_names <- paste0("HAI", years, ".tif")
file_paths <- file.path(folder_path, file_names)

# 计算每个tif的均值
mean_values <- sapply(file_paths, function(path) {
  r <- rast(path)
  mean(values(r), na.rm = TRUE)
})

# 使用 bent-cable 拟合
model <- SiZer:::bent.cable(years, mean_values, grid.size = length(years))
fitted_values <- predict(model, years)

# 组织结果
result_df <- data.frame(
  File = file_names,
  Mean = round(mean_values, 4),
  Fitted = round(fitted_values, 4)
)

# 导出结果为 Excel
output_excel <- file.path(folder_path, "HAI_bentcable_results.xlsx")
write.xlsx(result_df, output_excel, rowNames = FALSE)

cat("✅ 拟合完成，结果已导出为：", output_excel, "\n")
