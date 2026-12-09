% 设定文件夹路径
baseFolderPath = 'data/LOCAL_PATH_01/'; 
islands = {'ZSD', 'LHD', 'DSD', 'JTD', 'ZJJD', 'QSD', 'THD', 'DCTSD', 'MSD', 'DXD', 'DYSD', 'SJSD', 'XSD', 'BDZD', 'XZD', 'CZD', 'DBD', 'XCTSD', 'CBD', 'PTSD', 'XGD', 'CHZD', 'FDD', 'DPSD', 'YSD', 'DMD', 'GQD', 'DHGTJZ', 'DHLD', 'SLHD'};

% 初始化回归结果表格
regressionResults = table('Size', [length(islands), 5], ...
    'VariableTypes', {'string', 'string', 'double', 'double', 'cell'}, ...
    'VariableNames', {'Island', 'Formula', 'RValue', 'Slope', 'MeanValues'});

% 初始化输出表格（关键修正部分）
yearColumns = compose('Year_%d', 1984:2023);  % 生成40个年份列名
outputTable = table('Size', [length(islands), 43], ...
    'VariableTypes', [repmat({'double'}, 1, 40), repmat({'double'}, 1, 3)], ...
    'VariableNames', [yearColumns, {'Slope', 'Intercept', 'RValue'}]);  % 规范列名

% 创建一个新的图形窗口
figure;

% 设置子图的布局，左右各15个图
subplotRows = 6;
subplotCols = 5;

% 调整图形窗口的大小为正方形
figureWidth = 2400; % 图形窗口的宽度
figureHeight = 1200; % 图形窗口的高度
set(gcf, 'Position', [100, 100, figureWidth, figureHeight]); % 设置窗口大小

for islandIdx = 1:length(islands)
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

    x = 1:40;
    p = polyfit(x, meanValues, 1);
    fittedValues = polyval(p, x);
    
    % 计算R²
    yMean = mean(meanValues);
    SS_tot = sum((meanValues - yMean).^2);
    SS_res = sum((meanValues - fittedValues).^2);
    Rvalue = 1 - (SS_res / SS_tot);

    % 保存到回归结果表
    regressionResults.Island{islandIdx} = island;
    regressionResults.Formula{islandIdx} = sprintf('y = %.4fx + %.4f', p(1), p(2));
    regressionResults.RValue(islandIdx) = Rvalue;
    regressionResults.Slope(islandIdx) = p(1);
    regressionResults.MeanValues{islandIdx} = meanValues;

    % 保存到输出表格
    outputTable{islandIdx, 1:40} = meanValues;
    outputTable{islandIdx, 41} = p(1);   % Slope
    outputTable{islandIdx, 42} = p(2);   % Intercept
    outputTable{islandIdx, 43} = Rvalue; % R²

    % 绘图部分
    subplot(subplotRows, subplotCols, islandIdx);
    plot(x, meanValues, 'o-', 'Color', [0.5, 0.5, 1], 'LineWidth', 1.5);
    hold on;
    plot(x, fittedValues, '-', 'Color', [1, 0.5, 0.5], 'LineWidth', 2);
    
    years = 1984:2023;
    xticks(1:5:40);
    xticklabels(years(1:5:end));
    
    title(sprintf('岛屿 %s', island), 'FontSize', 10);
    xlabel('年份', 'FontSize', 8);
    ylabel('EVI', 'FontSize', 8);
    grid on;
    %axis square;
    hold off;
end

sgtitle('30个岛屿的EVI均值与线性回归', 'FontSize', 14);

% 输出结果
writetable(regressionResults, 'regression_results0305.xlsx');
writetable(outputTable, 'island_statistics0305.xlsx');
