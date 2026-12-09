% 设定文件夹路径
baseFolderPath = 'data/LOCAL_PATH_01/'; % 修改为你的根文件夹路径
islands = {'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z', 'aa', 'ab', 'ac', 'ad'}; % 岛屿文件夹名

% 初始化一个表格来保存每个岛屿的回归结果
regressionResults = table('Size', [length(islands), 5], ...
    'VariableTypes', {'string', 'string', 'double', 'double', 'cell'}, ... % 将 MeanValues 改为 cell 类型
    'VariableNames', {'Island', 'Formula', 'RValue', 'Slope', 'MeanValues'});

% 创建一个新的图形窗口
figure;

% 设置子图的布局，左右各15个图
subplotRows = 6;
subplotCols = 5;

for islandIdx = 1:length(islands)
    island = islands{islandIdx};
    
    % 获取当前岛屿文件夹路径
    folderPath = fullfile(baseFolderPath, island);
    
    % 获取该文件夹中的所有TIF文件
    tifFiles = dir(fullfile(folderPath, '*.tif'));

    % 确保文件夹中有40个TIF文件
    if numel(tifFiles) ~= 40
        error('%s 文件夹中没有40个TIF文件。', island);
    end

    % 初始化一个数组来存储每个TIF图像的均值
    meanValues = zeros(1, 40);

    % 读取每个TIF文件并计算均值
    for i = 1:40
        % 读取TIF文件
        img = imread(fullfile(folderPath, tifFiles(i).name));

        % 转换为灰度图，如果是彩色图像
        if size(img, 3) == 3
            img = rgb2gray(img);
        end
        img(img == 65535) = NaN;
        % 计算图像的均值
        meanValues(i) = mean(img(:));
    end

    % 生成X轴数据，假设X轴是1到40的索引
    x = 1:40;

    % 进行线性回归
    p = polyfit(x, meanValues, 1); % 一阶多项式，即线性回归

    % 计算回归线的y值
    fittedValues = polyval(p, x);

    % 计算R值（决定系数）
    yFit = polyval(p, x);
    residuals = meanValues - yFit;
    SS_res = sum(residuals.^2);
    SS_tot = sum((meanValues - mean(meanValues)).^2);
    Rvalue = 1 - SS_res / SS_tot;

    % 将回归公式、R值和斜率（slope）保存到表格
    formula = sprintf('y = %.2fx + %.2f', p(1), p(2));
    regressionResults.Island{islandIdx} = island;
    regressionResults.Formula{islandIdx} = formula;
    regressionResults.RValue(islandIdx) = Rvalue;
    regressionResults.Slope(islandIdx) = p(1);
    
    % 将均值添加到表格中的 MeanValues 列
    regressionResults.MeanValues{islandIdx} = meanValues; % 使用花括号 {}

    % 在指定的子图位置绘制图像
    subplot(subplotRows, subplotCols, islandIdx);

    % 绘制均值的点线图
    plot(x, meanValues, 'o-', 'Color', [0.5, 0.5, 1], 'LineWidth', 1.5, 'MarkerSize', 6); % 蓝色淡一点

    hold on;

    % 绘制回归直线
    plot(x, fittedValues, '-', 'Color', [1, 0.5, 0.5], 'LineWidth', 2); % 红色淡一点

    % 修改X轴的标签为1984-2023年，确保2023年也显示
    years = 1984:2023; % 1984到2023年
    xticks(1:numel(tifFiles)); % 每年都有一个刻度
    xticklabels(years); % 标签显示1984到2023年

    % 设置x轴显示的间隔，每5年显示一次
    xticks(1:5:numel(tifFiles)); % 每5年显示一个标签
    xticklabels(years(1:5:end)); % 标签显示1984, 1989, 1994, ..., 2023

    % 添加标题和标签
    title(sprintf('岛屿 %s', island), 'FontSize', 10);
    xlabel('年数', 'FontSize', 8);
    ylabel('NDVI均值', 'FontSize', 8);

    % 显示网格
    grid on;

    % 每个子图的间隔
    hold off;
end

% 添加整体标题
sgtitle('30个岛屿的NDVI均值与线性回归', 'FontSize', 14);

% 调整图像外观
set(gcf, 'Position', [100, 100, 2000, 800]); % 调整窗口大小

% 将回归结果输出到 Excel 文件
writetable(regressionResults, 'regression_results1.xlsx');
