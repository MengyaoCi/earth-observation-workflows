% 输入输出路径
inputFolder = 'data/LOCAL_PATH_01/';
outputFolder = 'data/LOCAL_PATH_02/';

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

% 获取所有 HDF 文件
hdfFiles = dir(fullfile(inputFolder, '*.hdf'));

for i = 1:length(hdfFiles)
    hdfPath = fullfile(hdfFiles(i).folder, hdfFiles(i).name);
    info = hdfinfo(hdfPath);

    % 检查 SDS 字段是否存在
    if isfield(info, 'SDS') && ~isempty(info.SDS)
        % 获取所有数据集名称（首次运行建议打开查看）
        sdsNames = {info.SDS.Name};
        disp(['文件: ', hdfFiles(i).name]);
        disp('可用SDS数据集：');
        disp(sdsNames);

        % 选择包含 "FVC" 的数据集（也可以直接指定名字）
        idx = find(contains(sdsNames, 'FVC', 'IgnoreCase', true));
        if isempty(idx)
            fprintf('未找到FVC相关数据集，跳过文件 %s\n', hdfFiles(i).name);
            continue;
        end

        % 读取该数据集
        sds = info.SDS(idx(1));
        data = hdfread(sds);
        data = double(data);  % 转为 double
        
        % 设置地理参考（⚠️根据你的数据分辨率和范围修改）
        % 假设为全球720x1440像素，0.25度分辨率
        latlim = [-90 90];
        lonlim = [-180 180];
        R = georefcells(latlim, lonlim, size(data));

        % 写入 GeoTIFF
        [~, name, ~] = fileparts(hdfFiles(i).name);
        outputPath = fullfile(outputFolder, [name '.tif']);
        geotiffwrite(outputPath, data, R);
        fprintf('已写入 %s\n', outputPath);
    else
        fprintf('文件 %s 中未找到SDS数据集，跳过\n', hdfFiles(i).name);
    end
end
