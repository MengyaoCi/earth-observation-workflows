# 用于计算Bent-cable并进行分类
# Arthur：HankZhu；Date：2024-01-09
# 需要替换的地方请找有标识的注释：#*

#* 首次运行时安装所需的包
install.packages('parallel')
install.packages('terra')
install.packages('SiZer')
install.packages('tictoc')

# 加载需要使用的包
library(terra)
library(SiZer)
library(tictoc)
library(parallel)

detectCores() #* 运行本行，然后用得到的结果替换第49行或第57行cores参数的数据

# 读取叠好的数据（数据要求：使用composite bands（Arcgis）或stack layer（ENVI）将时间序列的数据堆叠到一起）
Images = rast("data/LOCAL_PATH_01/") #* 用自己的数据路径替换此处数据路径
cut_vet = vect("data/LOCAL_PATH_02/") #* 读取需要处理矢量范围
Images_cut = trim(mask(Images, cut_vet))

cal_element = function(x){
    if(length(na.omit(x))<40) return(c(NA, NA, NA, NA, NA))  #* 将40换成自己的数据层数
    year = seq(1984, 2023, 1) #* 将起始时间和终止时间换成自己的时间范围
    model <- SiZer:::bent.cable(year, x, grid.size = 25) # bent_cable拟合
    cf <- coef(model$model) # 获取拟合值
    slope_1 <- cf['x'] # 第一个向量值
    slope_2 <- cf['q'] # 第二个向量值
    CTP <- model$alpha # 转变点位置
    CTPv <- predict(model, CTP) # 转变点数值
    gamma <- model$gamma # 转变时长
    return (c(slope_1, slope_2, CTP, CTPv, gamma))
}



#* 计算特征向量
tic('elements')
out_image = app(Images_cut, cal_element, cores = 12)
toc()
# 运行下方程序输出特征向量影像
output_filename <- 'data/LOCAL_PATH_03/' #* 将此处的路径换为输出文件的路径
writeRaster(out_image, filename = output_filename, overwrite = TRUE)

cal_error = function(x){
  if(length(na.omit(x))<40) return(c(NA, NA))  #* 将40换成自己的数据层数
  year <- seq(1984, 2023, 1) #* 将起始时间和终止时间换成自己的时间范围
  model <- SiZer:::bent.cable(year, x, grid.size = 20) # bent_cable拟合
  expect_value <- predict(model, year)
  MSE <- sum((x - expect_value)**2) # 计算MSE
  MAE <- sum(abs(x - expect_value)) # 计算MAE
  return (c(MSE, MAE)) # 第一层是MSE，第二l层是MAE
}

# 获取误差
tic('error')
out_image = app(Images_cut, cal_error, cores = 12)
toc()
# 运行下方程序输出误差影像
output_filename <- 'data/LOCAL_PATH_04/' #* 将此处的路径换为输出文件的路径
writeRaster(out_image, filename = output_filename, overwrite = TRUE)
