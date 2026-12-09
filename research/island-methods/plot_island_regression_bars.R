# 加载所需的包
library(readxl)
library(ggplot2)

# 读取Excel文件
file_path <- "data/LOCAL_PATH_01/"
data <- read_excel(file_path)

# 将 Island 列转换为因子，并将 aa, ab, ac, ad 放在最后
data$Island <- factor(data$Island, levels = c(setdiff(unique(data$Island), c("aa", "ab", "ac", "ad")), c("aa", "ab", "ac", "ad")))

# 绘制第一个柱状图：R Value
ggplot(data, aes(x = Island, y = RValue)) +
  geom_bar(stat = "identity", fill = "blue", color = "black", width = 0.7) +  # 使用柱状图
  labs(title = "R Value by Island", x = "Island", y = "R Value") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +  # 使x轴标签倾斜，避免重叠
  theme_minimal()   # 使用简洁主题

# 绘制第二个柱状图：Slope
ggplot(data, aes(x = Island, y = Slope)) +
  geom_bar(stat = "identity", fill = "green", color = "black", width = 0.7) +  # 使用柱状图
  labs(title = "Slope by Island", x = "Island", y = "Slope") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +  # 使x轴标签倾斜，避免重叠
  theme_minimal()   # 使用简洁主题
