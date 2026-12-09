# 加载需要使用的包
library(terra)
library(SiZer)
library(tictoc)
library(parallel)
library(pbapply)

## 设置工作目录
#setwd(r"(data/LOCAL_PATH_01/") # 替换为你的工作目录

# 读取叠好的数据（数据要求：使用composite bands（Arcgis）或stack layer（ENVI）将时间序列的数据堆叠到一起）
Images = rast(r"(data/LOCAL_PATH_02/") # 替换为你的数据路径
cut_vet = vect(r"(data/LOCAL_PATH_03/") # 替换为你的矢量数据路径
Images_cut = trim(mask(Images, cut_vet))

# 定义计算函数
cal_element = function(x) {
  if(length(na.omit(x)) < 40) return(c(NA, NA, NA, NA, NA))  # 替换为你的数据层数
  year = seq(1984, 2023, 1) # 替换为你的时间范围
  model <- SiZer:::bent.cable(year, x, grid.size = 41) # bent_cable拟合
  cf <- coef(model$model) # 获取拟合值
  slope_1 <- cf['x'] # 第一个向量值
  slope_2 <- cf['q'] # 第二个向量值
  CTP <- model$alpha # 转变点位置
  CTPv <- predict(model, CTP) # 转变点数值
  gamma <- model$gamma # 转变时长
  return(c(slope_1, slope_2, CTP, CTPv, gamma))
}

# 设置并行计算的核心数
num_cores <- detectCores() - 1
cl <- makeCluster(num_cores)

# 在集群节点上加载必要的包
clusterEvalQ(cl, {
  library(terra)
  library(SiZer)
})

# 将栅格数据值（作为矩阵）导出到集群中
Images_matrix = as.matrix(Images_cut)
clusterExport(cl, varlist = c("cal_element", "Images_matrix"))

# 使用并行计算
tic("并行计算")
result <- pbapply::pblapply(1:nrow(Images_matrix), function(i) cal_element(Images_matrix[i, ]), cl = cl)
toc()

# 停止集群
stopCluster(cl)

# 将结果转换为矩阵形式
result_matrix <- do.call(rbind, result)

# 检查结果矩阵的维度
print(dim(result_matrix))  # 输出矩阵的维度

# 获取原始栅格的空间信息
extent_rast <- ext(Images_cut)  # 获取空间范围
res_rast <- res(Images_cut)  # 获取分辨率
ncell_rast <- ncell(Images_cut)  # 获取总的像元数

# 确保矩阵行数与栅格的像元数一致
if (nrow(result_matrix) != ncell_rast) {
  stop("Matrix row count does not match the number of raster cells.")
}

# 创建多个层次的结果栅格，每个层次一个变量（如 slope_1, slope_2, CTP 等）
result_raster_stack <- rast(nrows = nrow(Images_cut), ncols = ncol(Images_cut), ext = extent_rast, res = res_rast, nlyr = 5)

# 依次将每一列数据赋值给不同的层
values(result_raster_stack[[1]]) <- result_matrix[, 1]  # slope_1
values(result_raster_stack[[2]]) <- result_matrix[, 2]  # slope_2
values(result_raster_stack[[3]]) <- result_matrix[, 3]  # CTP
values(result_raster_stack[[4]]) <- result_matrix[, 4]  # CTPv
values(result_raster_stack[[5]]) <- result_matrix[, 5]  # gamma

# 运行下方程序输出最终影像
output_filename <- 'data/LOCAL_PATH_04/' #* 将此处的路径换为输出文件的路径
writeRaster(result_raster_stack, filename = output_filename, overwrite = TRUE)
