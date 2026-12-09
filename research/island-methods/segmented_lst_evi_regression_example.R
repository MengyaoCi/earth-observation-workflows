#install.packages("segmented")  # 如果您还没有安装segmented包，请先安装
library(segmented)
data <- read.csv('HAI.csv')
head(data) 

#例如，先拟合一个简单的线性回归模型
fit_lm <- lm(LST~EVI, data = data)
summary(fit_lm)

#在上述已知的线性回归模型中，通过函数 segmented() 寻找可能的断点
#详情 ?segmented，可选两种方法

#第一种，通过 npsi 指定断点数量
#例如 1 个断点，将自动在全范围内寻找可能的断点位置
lm_seg1 <- segmented(fit_lm, seg.Z = ~EVI, npsi = 1)
summary(lm_seg1)

#绘图

plot(LST~EVI, data=data, col="#696969", cex=2, pch=16,ann=FALSE,xlim=c(0.1, 0.6), ylim=c(25, 42))
plot(lm_seg1, color="#8B0000", lwd=5, add=T, lty=3)
par(mar=c(5,5,5,2)+0.1)
title(ylab = "地表温度 LST/℃",
      xlab = "增强型植被指数 EVI",
      col.lab="black",
      cex.lab=2, 
      family= "serif")
par(font.axis=1,family= "serif",cex.axis=1.8)
abline(h=c(20), lty=3,col="black",lwd=3)


#第二种，通过 psi 指定断点可能存在的大致初始位置
#例如 x=1997 是可能的断点位置，将它指定，将自动在 x=1997 附近寻找最佳的断点位置
lm_seg1 <- segmented(fit_lm, seg.Z = ~EVI, psi = 0.6) 
summary(lm_seg1)

plot(lm_seg2, xlab = 'year', ylab = 'sqrt.mayflies')
points(sqrt.mayflies~year, data = Arkansas)

#注：segmented() 的两种方法得到的断点位置或参数估计值等可能不同
#不同 R 包的方法之间，得到的断点位置或参数估计值等可能不同
