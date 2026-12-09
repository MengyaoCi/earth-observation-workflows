% 批量归一化文件夹中的 tif 文件（原最小值→100，原最大值→0），保留地理坐标信息

% 输入文件夹路径
inputFolder = 'data/LOCAL_PATH_01/'; % 替换为你的输入文件夹路径
% 输出文件夹路径
outputFolder = 'data/LOCAL_PATH_02/'; % 替换为你的输出文件夹路径

% 如果输出文件夹不存在，则创建
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

% 获取文件夹中所有的 tif 文件
filePattern = fullfile(inputFolder, '*.tif'); 
tifFiles = dir(filePattern);

% 遍历每个 tif 文件
for i = 1:length(tifFiles)
    % 构造当前文件的完整路径
    filePath = fullfile(tifFiles(i).folder, tifFiles(i).name);
    
    % 读取图像和地理信息
    [img, R] = geotiffread(filePath); 
    info = geotiffinfo(filePath); 
    
    % 处理无效值（替换为 NaN）
    noDataValue = -340282346638528859811704183484516925440.000000; 
    img(img == noDataValue) = NaN; 
    
    % 提取有效像素
    validPixels = img(isfinite(img)); 
    if ~isempty(validPixels)
        imgMin = min(validPixels(:)); % 原最小值 → 目标100
        imgMax = max(validPixels(:)); % 原最大值 → 目标0
        
        fprintf('已处理文件: %s\n', tifFiles(i).name);
        fprintf('有效像素数量: %d\n', numel(validPixels));
        fprintf('原最大值: %f → 目标0\n', imgMax);
        fprintf('原最小值: %f → 目标100\n', imgMin);
        
        if imgMax > imgMin
            % 反向归一化公式：(1 - (x - min)/(max - min)) * 100
            normalizedImg = img;
            validIdx = isfinite(normalizedImg); 
            normalizedImg(validIdx) = 100 - ( (img(validIdx) - imgMin) / (imgMax - imgMin) ) * 100;
        else
            % 如果所有有效值相同，设为100（因为原min和原max相同，应映射到100）
            normalizedImg = 100 * ones(size(img));
        end
    else
        % 无有效像素时设为NaN（避免干扰分析）
        normalizedImg = NaN(size(img));
        fprintf('警告: 当前文件中没有有效像素值。\n');
    end
    
    % 确保数据类型为 double
    normalizedImg = double(normalizedImg);
    
    % 输出文件名
    [~, fileName, fileExt] = fileparts(tifFiles(i).name);
    outputFilePath = fullfile(outputFolder, [fileName '_inverse_normalized' fileExt]);
    
    % 写入GeoTIFF（保留地理信息）
    geotiffwrite(outputFilePath, normalizedImg, R, ...
        'GeoKeyDirectoryTag', info.GeoTIFFTags.GeoKeyDirectoryTag);
end

disp('所有文件反向归一化完成！（原min→100，原max→0）');
