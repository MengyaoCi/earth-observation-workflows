% 设定文件夹路径
baseFolderPath = 'data/LOCAL_PATH_01/'; 
islands = {'ZSD', 'LHD', 'DSD', 'JTD', 'ZJJD', 'QSD', 'THD', 'DCTSD', 'MSD', 'DXD', 'DYSD', 'SJSD', 'XSD', 'BDZD', 'XZD', 'CZD', 'DBD', 'XCTSD', 'CBD', 'PTSD', 'XGD', 'CHZD', 'FDD', 'DPSD', 'YSD', 'DMD', 'GQD', 'DHGTJZ', 'DHLD', 'SLHD'};

% ================== 关键修改1：表格结构调整 ==================
% 初始化回归结果表格（存储多项式系数）
regressionResults = table('Size', [length(islands), 5], ...
    'VariableTypes', {'string', 'string', 'double', 'cell', 'cell'}, ... % 改为存储系数向量
    'VariableNames', {'Island', 'Formula', 'RValue', 'Coefficients', 'MeanValues'});

% 初始化输出表格（增加二次项列）
yearColumns = compose('Year_%d', 1984:2023);  % 生成40个年份列名
outputTable = table('Size', [length(islands), 44], ... % 40+3+1=44列
    'VariableTypes', [repmat({'double'}, 1, 40), repmat({'double'}, 1, 4)], ...
    'VariableNames', [yearColumns, {'Quadratic', 'Linear', 'Intercept', 'RValue'}]);

% ================== 图形设置保持不变 ==================
figure;
subplotRows = 6;
subplotCols = 5;
figureWidth = 2400;
figureHeight = 1200;
set(gcf, 'Position', [100, 100, figureWidth, figureHeight]);

for islandIdx = 1:length(islands)
    % ================== 数据读取部分保持不变 ==================
    island = islands{islandIdx};
    folderPath = fullfile(baseFolderPath, island);
    tifFiles = dir(fullfile(folderPath, '*.tif'));

    if numel(tifFiles) ~= 40
        error('%s 文件夹中没有40个TIF文件。', island);
    end

    meanValues = zeros(1, 40);
    for i = 1:40
        img = imread(fullfile(folderPath, tifFiles(i).name));
        if size(img, 3) == 3
            img = rgb2gray(img);
        end
        img(img == 65535) = NaN;
        meanValues(i) = mean(img(:), 'omitnan') / 10000;
    end

    % ================== 关键修改2：多项式回归 ==================
    x = 1:40;
    p = polyfit(x, meanValues, 2); % 二阶多项式
    fittedValues = polyval(p, x);
    
    % 计算R²（保持原计算方式）
    yMean = mean(meanValues);
    SS_tot = sum((meanValues - yMean).^2);
    SS_res = sum((meanValues - fittedValues).^2);
    Rvalue = 1 - (SS_res / SS_tot);

    % ================== 关键修改3：结果存储 ==================
    % 回归结果表
    formula = sprintf('y = %.4fx² + %.4fx + %.4f', p(1), p(2), p(3)); % 二次公式
    regressionResults.Island{islandIdx} = island;
    regressionResults.Formula{islandIdx} = formula;
    regressionResults.RValue(islandIdx) = Rvalue;
    regressionResults.Coefficients{islandIdx} = p; % 存储完整系数向量
    regressionResults.MeanValues{islandIdx} = meanValues;

    % 输出表格
    outputTable{islandIdx, 1:40} = meanValues;
    outputTable{islandIdx, 41} = p(1);  % 二次项系数
    outputTable{islandIdx, 42} = p(2);  % 一次项系数
    outputTable{islandIdx, 43} = p(3);  % 常数项
    outputTable{islandIdx, 44} = Rvalue;

    % ================== 关键修改4：绘图调整 ==================
    subplot(subplotRows, subplotCols, islandIdx);
    plot(x, meanValues, 'o-', 'Color', [0.5, 0.5, 1], 'LineWidth', 1.5);
    hold on;
    plot(x, fittedValues, '--', 'Color', [1, 0.3, 0.3], 'LineWidth', 2); % 改为虚线
    
    years = 1984:2023;
    xticks(1:5:40);
    xticklabels(years(1:5:end));
    
    title(sprintf('岛屿 %s', island), 'FontSize', 10);
    xlabel('年份', 'FontSize', 8);
    ylabel('EVI', 'FontSize', 8);
    grid on;
    hold off;
end

sgtitle('30个岛屿的EVI均值与二次多项式回归', 'FontSize', 14); % 修改标题

% 输出结果
writetable(regressionResults, 'polynomial_regression_results0305.xlsx');
writetable(outputTable, 'island_polynomial_statistics0305.xlsx');
