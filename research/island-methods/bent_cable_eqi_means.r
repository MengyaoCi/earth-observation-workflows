# 加载需要使用的包
library(terra)
library(SiZer)
library(ggplot2)

# 设置工作目录
setwd("data/LOCAL_PATH_01/")

# 读取2000-2020年的HAI数据并计算均值
years <- 2000:2020
eqi_means <- numeric(length(years))

for (i in seq_along(years)) {
  year <- years[i]
  filename <- paste0("EQI", year, ".tif")
  
  if (file.exists(filename)) {
    raster_data <- rast(filename)
    eqi_means[i] <- global(raster_data, fun = "mean", na.rm = TRUE)[1, 1]
  } else {
    eqi_means[i] <- NA
  }
}

# 创建数据框
eqi_data <- data.frame(
  year = years,
  eqi_mean = eqi_means
)

# 移除NA值
eqi_data <- na.omit(eqi_data)

# Bent Cable 拟合
model <- bent.cable(eqi_data$year, eqi_data$eqi_mean, grid.size = 50)

# 获取拟合结果参数
cf <- coef(model$model)
slope_1 <- cf['x']         # 转折点前斜率
slope_2 <- cf['q']         # 转折点后斜率
CTP <- model$alpha         # 转折点年份
CTPv <- predict(model, CTP) # 转折点对应的HAI值
gamma <- model$gamma       # 过渡区宽度参数
intercept <- cf['(Intercept)'] # 截距

# 计算转折点前后拟合直线的截距（保持曲线连续）
# 转折点前公式: y = intercept + slope_1 * x
# 转折点后公式: y = (intercept + (slope_1 - slope_2) * CTP) + slope_2 * x
intercept_after <- intercept + (slope_1 - slope_2) * CTP

# 打印出拟合公式
cat("\n================ Bent Cable 拟合公式 ================\n")
cat(sprintf("转折点 (CTP): %.2f 年, 对应值: %.4f\n", CTP, CTPv))
cat(sprintf("转折过渡宽度 (gamma): %.4f\n\n", gamma))

cat("转折点前拟合公式：\n")
cat(sprintf("  y = %.4f + %.4f * x\n", intercept, slope_1))
cat("转折点后拟合公式：\n")
cat(sprintf("  y = %.4f + %.4f * x\n", intercept_after, slope_2))
cat("======================================================\n\n")

# 生成预测值
pred_years <- seq(min(eqi_data$year), max(eqi_data$year), length.out = 200)
pred_eqi <- predict(model, pred_years)

pred_data <- data.frame(
  year = pred_years,
  eqi_pred = pred_eqi
)

# 找到纵坐标范围
y_min <- floor(min(eqi_data$eqi_mean, na.rm = TRUE))
y_max <- ceiling(max(eqi_data$eqi_mean, na.rm = TRUE))

# 绘图
p <- ggplot() +
  geom_line(data = pred_data, aes(x = year, y = eqi_pred), 
            color = "#E74C3C", size = 4, linetype = "solid") +
  geom_point(data = eqi_data, aes(x = year, y = eqi_mean), 
             color = "#2C3E50", size = 8, shape = 19) +
  geom_line(data = eqi_data, aes(x = year, y = eqi_mean), 
            color = "#34495E", size = 3, alpha = 0.6) +
  geom_vline(xintercept = CTP, linetype = "dashed", 
             color = "#3498DB", size = 4) +
  labs( 
    x = "Year",
    y = "Mean HAI"
  ) +
  theme_minimal(base_size = 14) +
  theme(
    plot.title   = element_text(hjust = 0.5, face = "bold", size = 22),
    axis.title.x = element_text(face = "bold", size = 40, 
                                margin = margin(t = 20)),
    axis.title.y = element_text(face = "bold", size = 40, 
                                margin = margin(r = 20)),
    axis.text.x  = element_text(size = 35, angle = 45, hjust = 1),
    axis.text.y  = element_text(size = 35),
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank(),
    legend.position = "none",
    panel.border = element_rect(color = "black", fill = NA, size = 2),
    axis.ticks.length = unit(7, "pt"),    # 刻度线长度
    axis.ticks = element_line(size = 1, color = "black")  # 刻度线样式
  ) +
  scale_x_continuous(breaks = seq(2000, 2020, 2),
                     minor_breaks = seq(2000, 2020, 1)) +
  scale_y_continuous(breaks = seq(y_min, y_max, 0.5),
                     minor_breaks = seq(y_min, y_max, 0.25))

print(p)

# 保存图形 (4:3 比例)
ggsave("EQI_BentCable_Analysis.png", plot = p, 
       width = 12, height = 9, dpi = 300, bg = "white")

# 保存拟合结果到CSV
results_summary <- data.frame(
  Parameter = c("Intercept_before", "Slope_1", 
                "Intercept_after", "Slope_2", 
                "Change_Point_Year", "Change_Point_Value", 
                "Transition_Duration"),
  Value = c(intercept, slope_1, intercept_after, slope_2, CTP, CTPv, gamma)
)

write.csv(results_summary, "EQI_BentCable_Results.csv", row.names = FALSE)
write.csv(eqi_data, "EQI_Mean_Values.csv", row.names = FALSE)

