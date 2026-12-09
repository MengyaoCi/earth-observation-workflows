library(readxl)
library(ggplot2)

# 读取数据
data <- read_excel("data/LOCAL_PATH_01/")
colnames(data) <- c("EQI", "HAI")

# 设置接口点（第10点）
split_index <- 10
x0 <- data$HAI[split_index]

# 分割数据
left_data <- data[1:split_index, ]
right_data <- data[split_index:nrow(data), ]

# 改进的拟合方法，确保接口函数值完全一致
loss_fn <- function(params) {
  a1 <- params[1]
  h1 <- params[2]
  a2 <- params[3]
  h2 <- params[4]
  
  # 接口点处的公共函数值
  c_val <- a1 * (x0 - h1)^2 + 0  # 先以0为临时起点
  
  # 同时强制右段也取相同值
  c_right <- a2 * (x0 - h2)^2 + 0
  
  # 计算两边在接口点处的误差（使两段值尽可能接近）
  penalty <- (c_val - c_right)^2 * 1e6
  
  # 用左段的接口值作为常数项 c
  c <- c_val
  
  pred_left <- a1 * (left_data$HAI - h1)^2 + c
  pred_right <- a2 * (right_data$HAI - h2)^2 + c
  
  sum((left_data$EQI - pred_left)^2) + sum((right_data$EQI - pred_right)^2) + penalty
}

# 初始值
init <- c(a1 = 1, h1 = x0 - 0.01, a2 = 1, h2 = x0 + 0.01)

# 优化
opt <- optim(par = init, fn = loss_fn, method = "L-BFGS-B",
             lower = c(0, min(data$HAI), 0, min(data$HAI)),
             upper = c(Inf, max(data$HAI), Inf, max(data$HAI)))

# 拟合结果
a1 <- opt$par[1]; h1 <- opt$par[2]
a2 <- opt$par[3]; h2 <- opt$par[4]
c_val <- a1 * (x0 - h1)^2  # 确保左右一致

# 构建拟合曲线
x_seq <- seq(min(data$HAI), max(data$HAI), length.out = 300)
y_fit <- ifelse(x_seq <= x0,
                a1 * (x_seq - h1)^2 + c_val,
                a2 * (x_seq - h2)^2 + c_val)

# 绘图
plot(data$HAI, data$EQI, pch=19, col="gray40", xlab="HAI", ylab="EQI",
     main="接口相接的两段二次函数拟合")
lines(x_seq, y_fit, col="blue", lwd=2)
abline(v = x0, lty=2, col="black")

# 输出表达式
cat(sprintf("左函数: y = %.3f*(x - %.3f)^2 + %.3f\n", a1, h1, c_val))
cat(sprintf("右函数: y = %.3f*(x - %.3f)^2 + %.3f\n", a2, h2, c_val))
