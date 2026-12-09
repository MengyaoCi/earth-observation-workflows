# 加载包
library(readxl)

# 读取数据
data <- read_excel("data/LOCAL_PATH_01/")
colnames(data) <- c("EQI", "HAI")

# 获取断点（第10个点）
break_value <- data$HAI[10]

# 分段
data1 <- data[data$HAI <= break_value, ]
data2 <- data[data$HAI > break_value, ]

# 拟合两段回归
lm1 <- lm(EQI ~ HAI, data = data1)
lm2 <- lm(EQI ~ HAI, data = data2)

# 输出公式和p值
cat("第一段回归公式（HAI ≤", round(break_value, 3), "）:\n")
cat("EQI =", round(coef(lm1)[1], 4), "+", round(coef(lm1)[2], 4), "* HAI\n")
cat("p值:", summary(lm1)$coefficients[2, 4], "\n\n")

cat("第二段回归公式（HAI >", round(break_value, 3), "）:\n")
cat("EQI =", round(coef(lm2)[1], 4), "+", round(coef(lm2)[2], 4), "* HAI\n")
cat("p值:", summary(lm2)$coefficients[2, 4], "\n\n")

# 计算断点处的EQI值（来自第一段回归预测）
break_eqi <- predict(lm1, newdata = data.frame(HAI = break_value))

# 设置默认字体为 Times New Roman（基础图形系统使用 par()）
par(family = "Times New Roman")

# 绘图
plot(data$HAI, data$EQI, col = "#696969", pch = 16, cex = 1.5,
     xlab = "HAI", ylab = "EQI", main = "两段拟合线强制连接")

# 画第一段拟合线
x1_seq <- seq(min(data1$HAI), break_value, length.out = 100)
y1_seq <- predict(lm1, newdata = data.frame(HAI = x1_seq))
lines(x1_seq, y1_seq, col = "#1b9e77", lwd = 3)

# 画第二段拟合线，从断点出发
x2_seq <- seq(break_value, max(data2$HAI), length.out = 100)
# 为保持连续，第二段起点强制用断点值 + 自身斜率
slope2 <- coef(lm2)[2]
x2_base <- break_value
y2_base <- break_eqi
y2_seq <- y2_base + slope2 * (x2_seq - x2_base)
lines(x2_seq, y2_seq, col = "#d95f02", lwd = 3)

# 添加断点虚线
abline(v = break_value, col = "blue", lty = 3, lwd = 2)
