% ========= 设置输入路径（不变） =========
% %EQI路径
% inputFolders = {
%     'data/LOCAL_PATH_01/',        
%     'data/LOCAL_PATH_02/',        
%     'data/LOCAL_PATH_03/',        
%     'data/LOCAL_PATH_04/',          
%     'data/LOCAL_PATH_05/'               
% };
%HAI路径
inputFolders = {
    'data/LOCAL_PATH_06/',        
    'data/LOCAL_PATH_07/',        
    'data/LOCAL_PATH_08/',        
    'data/LOCAL_PATH_09/',          
    'data/LOCAL_PATH_10/'              
};


referenceFilePath = 'data/LOCAL_PATH_11/';

% ========= 读取参考图层一次即可 =========
[referenceData, referenceR] = geotiffread(referenceFilePath);
info = geotiffinfo(referenceFilePath);
[rows, cols] = size(referenceData);

% ========= 权重设定 =========
weights = [1/3, 1/9, 1/9, 1/9, 1/3];
numInputs = length(inputFolders);
if length(weights) ~= numInputs
    error('❌ 权重数量 (%d) 与输入图层数量 (%d) 不一致！', length(weights), numInputs);
end

% ========= 年份循环 =========
for year = 2000:2020
    targetYear = num2str(year);
    fprintf('\n======= 正在处理年份：%s =======\n', targetYear);

    filePattern = ['*' targetYear '*.tif'];
    tifFiles = cell(1, numInputs);

    % 查找文件
    for i = 1:numInputs
        files = dir(fullfile(inputFolders{i}, filePattern));
        if length(files) ~= 1
            warning('⚠️ 文件夹 %d 中未找到恰好一个包含 "%s" 的tif文件，跳过该年份！', i, targetYear);
            continue;  % 跳过此年份
        end
        tifFiles{i} = files;
    end

    % 若有未成功找到的文件，跳过年份
    if any(cellfun(@isempty, tifFiles))
        continue;
    end

    % 初始化图层数据
    resampledData = cell(1, numInputs);

    for i = 1:numInputs
        currentFile = fullfile(tifFiles{i}.folder, tifFiles{i}.name);
        [dataRaw, ~] = geotiffread(currentFile);
        originalClass = class(dataRaw);

        % 类型处理
        if strcmp(originalClass, 'int8')
            fprintf('⚠️ 图层 %d 为 int8 类型，转换为 uint8 -> double\n', i);
            data = double(uint8(dataRaw));
        elseif strcmp(originalClass, 'int16')
            fprintf('⚠️ 图层 %d 为 int16 类型，将 128 替换为 NaN\n', i);
            dataRaw(dataRaw == 128) = NaN;
            data = double(dataRaw);
        elseif strcmp(originalClass, 'single')  % float32
            fprintf('ℹ️ 图层 %d 为 float32 类型，转换为 double\n', i);
            dataRaw(dataRaw == -340282346638528859811704183484516925440.0000) = NaN;
            data = double(dataRaw);
        else
            data = double(dataRaw);
        end

        data(isnan(data)) = 0;  % NoData转0

        % 多波段处理
        if ndims(data) > 2
            data = data(:,:,1);
        end

        % 重采样
        resized = imresize(data, [rows, cols], 'bilinear');
        resampledData{i} = resized;

        fprintf('图层 %d (%s): 最小 = %.4f, 最大 = %.4f\n', ...
            i, tifFiles{i}.name, min(resized(:)), max(resized(:)));
    end

    % 尺寸一致性检查
    for i = 2:numInputs
        if ~isequal(size(resampledData{1}), size(resampledData{i}))
            error('❌ 第 %d 个图层尺寸与第一个不一致！', i);
        end
    end

    % 加权计算
    weightedSum = zeros(rows, cols);
    for i = 1:numInputs
        weightedSum = weightedSum + weights(i) * resampledData{i};
    end

    % 输出路径
    outputPath = fullfile('data/LOCAL_PATH_12/', ['HAI' targetYear '.tif']);

    % 写出结果
    geotiffwrite(outputPath, weightedSum, referenceR, ...
        'GeoKeyDirectoryTag', info.GeoTIFFTags.GeoKeyDirectoryTag);

    fprintf('✅ %s 年份处理完成，结果保存至：%s\n', targetYear, outputPath);
end

disp('🎉 所有年份处理完毕！');
