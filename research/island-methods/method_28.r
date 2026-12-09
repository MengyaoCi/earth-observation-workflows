library(readxl)
library(dplyr)
library(broom)
library(writexl)

# 读取Excel文件
data <- read_excel("data/LOCAL_PATH_01/")

# 创建一个函数来为每个FID构建回归模型并提取所需信息
run_regression <- function(df) {
  model <- lm(GPP ~ T + PRE + SR, data = df)
  summary_model <- summary(model)
  
  # 提取系数并保留两位小数
  coefficients <- coef(model)
  intercept <- formatC(coefficients[1], format = "f", digits = 2)
  T_coef <- formatC(coefficients[2], format = "f", digits = 2)
  PRE_coef <- formatC(coefficients[3], format = "f", digits = 2)
  SR_coef <- formatC(coefficients[4], format = "f", digits = 2)
  
  # 构建模型公式字符串
  formula_str <- paste0("GPP = ", intercept, " + ", T_coef, "T + ", PRE_coef, "PRE + ", SR_coef, "SR")
  
  data.frame(
    FID = unique(df$FID),
    intercept = intercept,
    T_coef = T_coef,
    PRE_coef = PRE_coef,
    SR_coef = SR_coef,
    Multiple_R_squared = summary_model$r.squared,
    p_value_T = summary_model$coefficients[,"Pr(>|t|)"][2],
    p_value_PRE = summary_model$coefficients[,"Pr(>|t|)"][3],
    p_value_SR = summary_model$coefficients[,"Pr(>|t|)"][4],
    Formula = formula_str
  )
}

# 按FID分组，并应用回归模型
results <- data %>% 
  group_by(FID) %>% 
  do(run_regression(.)) %>% 
  ungroup()

# 保存模型摘要结果到Excel文件
write_xlsx(results, "data/LOCAL_PATH_02/")

# 读取新的数据文件，用于预测GPP
predict_data <- read_excel("data/LOCAL_PATH_03/")

# 合并模型参数和预测数据
merged_data <- predict_data %>% 
  left_join(results, by = "FID")

# 确认合并后的数据框中包含所有必要的列
print(names(merged_data))

# 将相关列转换为数值类型
merged_data <- merged_data %>% 
  mutate(
    T = as.numeric(T),
    PRE = as.numeric(PRE),
    SR = as.numeric(SR),
    intercept = as.numeric(intercept),
    T_coef = as.numeric(T_coef),
    PRE_coef = as.numeric(PRE_coef),
    SR_coef = as.numeric(SR_coef)
  )

# 计算预测的GPP值
merged_data <- merged_data %>% 
  mutate(
    GPP_predicted = intercept + T_coef * T + PRE_coef * PRE + SR_coef * SR
  )

# 保存预测结果到Excel文件
write_xlsx(merged_data, "data/LOCAL_PATH_04/")
