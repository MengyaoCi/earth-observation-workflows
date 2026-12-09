% 设定文件夹路径
folderPath = 'data/LOCAL_PATH_01/'; % 修改为你的文件夹路径

% 获取该文件夹中的所有TIF文件
tifFiles = dir(fullfile(folderPath, '*.tif'));

% 确保文件夹中有足够的文件
if numel(tifFiles) ~= 40
    error('文件夹中没有40个TIF文件。');
end

% 初始化一个数组来存储每个TIF图像的均值
meanValues = zeros(1, numel(tifFiles));

% 创建一个存储结果的单元格数组（包括文件名、均值、R值和斜率）
results = cell(numel(tifFiles)+1, 4); % +1 是为了存储表头
results{1, 1} = '文件名';
results{1, 2} = '均值';
results{1, 3} = 'R方值';
results{1, 4} = '斜率';

% 读取每个TIF文件并计算均值
for i = 1:numel(tifFiles)
    % 读取TIF文件
    img = imread(fullfile(folderPath, tifFiles(i).name));
    
    % 转换为灰度图，如果是彩色图像
    if size(img, 3) == 3
        img = rgb2gray(img);
    end
    
    % 确保数据类型为 double，以避免整数截断
    img = double(img);
    
    % 将值为65535的像素替换为NaN
    img(img == 65535) = NaN;
    
    % 计算图像的均值，忽略 NaN
    meanValues(i) = nanmean(img(:));
    meanValues(i) = meanValues(i)/10000; % 确保值按比例缩放
    
    % 将文件名和均值存入结果
    results{i+1, 1} = tifFiles(i).name;
    results{i+1, 2} = meanValues(i);
    
    % 进行线性回归
    x = 1:numel(tifFiles); % 假设 x 是时间（例如：1984 - 2023 年的年份）
    
    % 线性回归
    p = polyfit(x, meanValues, 1); % 线性回归
    fittedValues = polyval(p, x); % 回归拟合值
    
    % 计算R值（决定系数）
    yFit = polyval(p, x);
    residuals = meanValues - yFit;
    SS_res = sum(residuals.^2);
    SS_tot = sum((meanValues - mean(meanValues)).^2);
    RValue = 1 - SS_res / SS_tot;
    
    % 获取斜率
    slopes(i) = p(1); % 斜率
    
    % 将R方值和斜率存入结果
    results{i+1, 3} = RValue; % 存储R方值
    results{i+1, 4} = slopes(i); % 存储斜率
end

% 绘制所有岛屿的均值和线性回归结果
figure;
hold on;

% 绘制均值的点线图
plot(1:numel(tifFiles), meanValues, 'o-', 'Color', [0.5, 0.5, 1], 'LineWidth', 1.5, 'MarkerSize', 6); % 蓝色淡一点

% 进行回归分析，并绘制回归直线
x = 1:numel(tifFiles); % 横坐标为岛屿索引（1到40）
p = polyfit(x, meanValues, 1); % 线性回归
fittedValues = polyval(p, x); % 回归拟合值
plot(x, fittedValues, '-', 'Color', [1, 0.5, 0.5], 'LineWidth', 2); % 红色淡一点

% 修改X轴的标签为1984-2023年，确保2023年也显示
years = 1984:2023; % 1984到2023年
xticks(1:numel(tifFiles)); % 每年都有一个刻度
xticklabels(years); % 标签显示1984到2023年

% 设置x轴显示的间隔，每5年显示一次
xticks(1:5:numel(tifFiles)); % 每5年显示一个标签
xticklabels(years(1:5:end)); % 标签显示1984, 1989, 1994, ..., 2023

% 添加标题和标签
title('所有岛屿的EVI均值与线性回归');
xlabel('年份');
ylabel('EVI均值');

% 显示网格
grid on;

hold off;

% 将结果写入Excel文件
outputFile = 'regression_results_with_R0.xlsx'; % 输出文件的名称
writecell(results, outputFile); % 保存为Excel文件
fprintf('结果已保存到 %s\n', outputFile);

% 输出R方值和斜率到命令窗口
for i = 1:numel(tifFiles)
    fprintf('岛屿 %s - R方值: %.4f, 斜率: %.4f\n', tifFiles(i).name, results{i+1, 3}, slopes(i));
end
