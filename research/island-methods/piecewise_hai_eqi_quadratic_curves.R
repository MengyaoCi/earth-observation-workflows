library(readxl)
library(ggplot2)

# 读取数据
data <- read_excel("data/LOCAL_PATH_01/")
colnames(data) <- c("EQI", "HAI")

# 设置连接点（第10点）
split_index <- 10
x0 <- data$HAI[split_index]

# 拆分数据
left_data <- data[1:split_index, ]
right_data <- data[split_index:nrow(data), ]

# 统一常数项b，分别拟合a1, a2（两边开口系数），确保函数值在x0处相接
# 构建目标函数，最小化残差平方和
loss_fn <- function(params) {
  a1 <- params[1]
  a2 <- params[2]
  b  <- params[3]
  
  pred_left <- a1 * (left_data$HAI - x0)^2 + b
  pred_right <- a2 * (right_data$HAI - x0)^2 + b
  
  sum((left_data$EQI - pred_left)^2) + sum((right_data$EQI - pred_right)^2)
}

# 优化参数，约束a1 > 0, a2 > 0
opt <- optim(par = c(1, 1, mean(data$EQI)), fn = loss_fn, method = "L-BFGS-B",
             lower = c(0, 0, -Inf), upper = c(Inf, Inf, Inf))

# 拟合结果
a1 <- opt$par[1]
a2 <- opt$par[2]
b  <- opt$par[3]

# 预测值生成
x_full <- seq(min(data$HAI), max(data$HAI), length.out = 200)
y_fit <- ifelse(x_full <= x0,
                a1 * (x_full - x0)^2 + b,
                a2 * (x_full - x0)^2 + b)

# 绘图
plot(data$HAI, data$EQI, pch=19, col="gray40", xlab="HAI", ylab="EQI",
     main="连接点相接的双段开口向上的二次函数拟合")
lines(x_full, y_fit, col="#ffc556", lwd=2)
abline(v = x0, lty=2, col="#C00000")

# 输出结果
cat(sprintf("左段: y = %.3f*(x - %.3f)^2 + %.3f\n", a1, x0, b))
cat(sprintf("右段: y = %.3f*(x - %.3f)^2 + %.3f\n", a2, x0, b))
# 计算左段的拟合值与R方
pred_left <- a1 * (left_data$HAI - x0)^2 + b
rss_left <- sum((left_data$EQI - pred_left)^2)
tss_left <- sum((left_data$EQI - mean(left_data$EQI))^2)
r2_left <- 1 - rss_left / tss_left

# 计算右段的拟合值与R方
pred_right <- a2 * (right_data$HAI - x0)^2 + b
rss_right <- sum((right_data$EQI - pred_right)^2)
tss_right <- sum((right_data$EQI - mean(right_data$EQI))^2)
r2_right <- 1 - rss_right / tss_right

# 输出R方结果
cat(sprintf("左段: y = %.3f*(x - %.3f)^2 + %.3f | R² = %.3f\n", a1, x0, b, r2_left))
cat(sprintf("右段: y = %.3f*(x - %.3f)^2 + %.3f | R² = %.3f\n", a2, x0, b, r2_right))
