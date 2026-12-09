% 指定文件夹路径
folderPath = 'data/LOCAL_PATH_01/'; % 替换为你的文件夹路径

% 获取文件夹中所有的 .tif 文件
filePattern = fullfile(folderPath, '*.tif');
tifFiles = dir(filePattern);

% 初始化存储最大值、最小值和均值的数组
years = 2000:2020; % 定义年份范围
numYears = length(years);
maxValues = NaN(numYears, 1); % 使用 NaN 初始化，表示无数据
minValues = NaN(numYears, 1);
meanValues = NaN(numYears, 1);

% 遍历每个 .tif 文件并计算统计量
for i = 1:length(tifFiles)
    % 获取当前文件的完整路径
    filePath = fullfile(tifFiles(i).folder, tifFiles(i).name);
    
    % 提取文件名中的年份信息
    [~, name, ~] = fileparts(tifFiles(i).name); % 获取文件名部分
    yearMatch = regexp(name, '(?<year>\d{4})', 'names'); % 匹配年份
    
    if isempty(yearMatch)
        error('文件名中未找到有效的年份信息，请确保文件名包含四位数年份，如 data_2000.tif');
    end
    
    year = str2double(yearMatch.year); % 提取年份
    
    % 检查该年份是否在 2000-2020 范围内
    if year < 2000 || year > 2020
        warning('文件 %s 的年份不在 2000-2020 范围内，跳过该文件', name);
        continue;
    end
    
    % 读取图像数据
    img = imread(filePath); % 读取 TIFF 图像
    
    % 如果图像是多通道的（如 RGB），将其转换为灰度图像
    if size(img, 3) == 3
        img = rgb2gray(img);
    end
    
    % 将 NoData 值替换为 NaN
    noDataValue = -340282346638528859811704183484516925440.0000;
    img(img == noDataValue) = NaN; % 替换 NoData 值为 NaN
    
    % 检查图像是否包含有效数据
    if all(isnan(img(:)))
        warning('文件 %s 中的所有值均为 NaN，跳过该文件', tifFiles(i).name);
        continue;
    end
    
    % 输出调试信息
    fprintf('正在处理文件: %s\n', tifFiles(i).name);
    fprintf('图像大小: [%d, %d]\n', size(img, 1), size(img, 2));
    fprintf('非 NaN 像素数量: %d\n', sum(~isnan(img(:))));
    
    % 计算最大值、最小值和均值（忽略 NaN 值）
    maxVal = max(img(:), [], 'omitnan');
    minVal = min(img(:), [], 'omitnan');
    meanVal = mean(double(img(:)), 'omitnan'); % 转换为 double 类型以避免溢出
    
    % 将结果存入对应年份的位置
    yearIndex = year - 1999; % 年份索引 (2000 对应索引 1)
    maxValues(yearIndex) = maxVal;
    minValues(yearIndex) = minVal;
    meanValues(yearIndex) = meanVal;
end

% 找出有数据的年份
validYearIndices = ~isnan(maxValues); % 找到非 NaN 的年份
validYears = years(validYearIndices);
validMaxValues = maxValues(validYearIndices);
validMinValues = minValues(validYearIndices);
validMeanValues = meanValues(validYearIndices);

% 创建表格来存储结果
dataTable = table(validYears', validMaxValues, validMinValues, validMeanValues, ...
    'VariableNames', {'Year', 'MaxValue', 'MinValue', 'MeanValue'});

% 将表格写入 Excel 文件
excelFileName = 'data/LOCAL_PATH_02/';
writetable(dataTable, excelFileName);

disp(['统计数据已成功保存到 ', excelFileName]);
