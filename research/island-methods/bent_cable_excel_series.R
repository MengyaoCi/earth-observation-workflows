library(openxlsx)
library(SiZer)

# 读取 Excel 文件
file_path <- "data/LOCAL_PATH_01/"
data <- read.xlsx(file_path)

# 假设第一列为 x，第二列为 y
x_data <- data[[1]]
y_data <- data[[2]]

# 使用 bent-cable 方法进行拟合
model <- SiZer:::bent.cable(x_data, y_data, grid.size = 41)

# 获取拟合值
fitted_values <- predict(model, x_data)

# 输出拟合结果
result_df <- data.frame(
  x = x_data,
  y = y_data,
  Fitted = round(fitted_values, 4)
)

# 输出结果为新的 Excel 文件
output_file <- "data/LOCAL_PATH_02/"
write.xlsx(result_df, output_file, rowNames = FALSE)

cat("✅ 拟合完成，结果已导出为：", output_file, "\n")
