 % 输入原像元值tif，输出归一化后的tif
% 批量归一化文件夹中的 tif 文件到 0-100 范围，并使用指定方法保留地理坐标信息
% 输入文件夹路径（存放原始 tif 文件）
inputFolder = 'data/LOCAL_PATH_01/'; % 替换为你的输入文件夹路径
% 输出文件夹路径（存放归一化后的 tif 文件）
outputFolder = 'data/LOCAL_PATH_02/'; % 替换为你的输出文件夹路径

% 如果输出文件夹不存在，则创建
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

% 获取文件夹中所有的 tif 文件
filePattern = fullfile(inputFolder, '*.tif'); % 匹配所有 tif 文件
tifFiles = dir(filePattern);

% 遍历每个 tif 文件
for i = 1:length(tifFiles)
    % 构造当前文件的完整路径
    filePath = fullfile(tifFiles(i).folder, tifFiles(i).name);
    
    % 使用 geotiffread 和 geotiffinfo 读取图像、地理参考信息和元数据
    [img, R] = geotiffread(filePath); % 读取图像和地理参考信息
    info = geotiffinfo(filePath); % 读取完整的 GeoTIFF 元数据
    
    % 检查数据类型，如果是整数类型则转换为浮点类型
    if isinteger(img)
        fprintf('数据类型为整数 (%s)，正在转换为 double 类型...\n', class(img));
        img = double(img);
    else
        fprintf('数据类型为 %s\n', class(img));
    end
    
    % 将所有值为 -3.4028235e+38 的像素设置为 NaN
    noDataValue1 = -340282346638528859811704183484516925440.000000; % 定义特殊值
    img(img == noDataValue1) = NaN; % 将特殊值替换为 NaN
    
    % 将所有值为 -2147483647.000000 的像素设置为 NaN
    noDataValue2 = -2147483647.000000; % 定义特殊值
    img(img == noDataValue2) = NaN; % 将特殊值替换为 NaN
    
    % 将所有值为 -32768.000000 的像素设置为 NaN
    noDataValue3 = -32768.000000; % 定义特殊值
    img(img == noDataValue3) = NaN; % 将特殊值替换为 NaN
    
    % % 将所有值为 65535 的像素设置为 NaN
    % noDataValue4 = 65535; % 定义特殊值
    % img(img == noDataValue4) = NaN; % 将特殊值替换为 NaN
    
    % 将所有值为 -179769300000000004979913091153546431177385676945343486730197993498529636492108312404543796370045487218955201046137662191918513706549560771088224207924409275479864981823815660983343422176365744870072127934490865277449576937261468130920376085948653305075071243237207672347403131791038321491100101082182265602048.000000 的像素设置为 NaN
    noDataValue5 = -179769300000000004979913091153546431177385676945343486730197993498529636492108312404543796370045487218955201046137662191918513706549560771088224207924409275479864981823815660983343422176365744870072127934490865277449576937261468130920376085948653305075071243237207672347403131791038321491100101082182265602048.000000; % 定义特殊值
    img(img == noDataValue5) = NaN; % 将特殊值替换为 NaN
    
    % 提取有效像素（非 NaN 和非 Inf）
    validPixels = img(isfinite(img)); % 排除 NaN 和 Inf
    
    if ~isempty(validPixels)
        imgMin = min(validPixels(:)); % 当前文件的有效最小值
        imgMax = max(validPixels(:)); % 当前文件的有效最大值
        
        fprintf('已处理文件: %s\n', tifFiles(i).name);
        fprintf('有效像素数量: %d\n', numel(validPixels));
        fprintf('最大值: %f\n', imgMax);
        fprintf('最小值: %f\n', imgMin);
        
        if imgMax > imgMin
            % 对非 NaN 像素进行归一化
            normalizedImg = img;
            validIdx = isfinite(normalizedImg); % 获取有效像素的逻辑索引
            normalizedImg(validIdx) = (img(validIdx) - imgMin) / (imgMax - imgMin) * 100;
        else
            % 如果有效像素值全相同，直接设为 0
            normalizedImg = zeros(size(img));
        end
    else
        % 如果没有有效像素（全是 NaN 或 Inf），直接设为全零矩阵
        normalizedImg = zeros(size(img));
        fprintf('警告: 当前文件中没有有效像素值。\n');
    end
    
    % 确保数据类型为 double（GeoTIFF 通常需要浮点数格式）
    normalizedImg = double(normalizedImg);
    
    % 构造输出文件名
    [~, fileName, fileExt] = fileparts(tifFiles(i).name);
    outputFilePath = fullfile(outputFolder, [fileName '_normalized' fileExt]);
    
    % 使用 geotiffwrite 写入归一化后的图像，并保留地理坐标信息和元数据
    geotiffwrite(outputFilePath, normalizedImg, R, ...
        'GeoKeyDirectoryTag', info.GeoTIFFTags.GeoKeyDirectoryTag);
end

disp('所有文件已处理完成！');
