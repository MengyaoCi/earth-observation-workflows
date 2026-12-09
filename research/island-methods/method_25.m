% %% 用于归一化，保留所有xy，不删去存在NAN的行
% %% 未分类，原像元值：
% years = 2000:2020;
% output_dir = 'data/LOCAL_PATH_01/';
% if ~exist(output_dir, 'dir')
%     mkdir(output_dir);
% end
% 
% for year = years
%     fprintf('\n📅 正在处理 %d 年数据...\n', year);
% 
%     try
%         % 文件路径模板
%         prefix = 'data/LOCAL_PATH_02/';
%         paths = {
%             sprintf('%sresults/HAI/HAI%d.tif', prefix, year),     % HAI
%             sprintf('%sresults/EQI/EQI%d.tif', prefix, year),     % EQI
%             sprintf('%szhibeihuifuli/zhoushan5106/guiyihua/fvc%d_250_normalized.tif', prefix, year),  % FVC
%             sprintf('%sjiangshui/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),  % Rain            
%             sprintf('%srehuanjing/MODIS_YRD_LST：2002-2021/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),  % LST
%             sprintf('%sGDP/zhoushan5106/GDP1/guiyihua/%dGDP1_normalized.tif', prefix, year),  % GDP1
%             sprintf('%sGDP/zhoushan5106/GDP2/guiyihua/%dGDP2_normalized.tif', prefix, year),  % GDP2
%             sprintf('%sGDP/zhoushan5106/GDP3/guiyihua/%dGDP3_normalized.tif', prefix, year),  % GDP3
%             sprintf('%sbenkejiaoyu/【五六七普人口数据】我国区县层级的人口受教育情况/zhoushan5106/New Folder/guiyihua/bkl%d_normalized.tif', prefix, year),  % Edu
%             sprintf('%schengshihualv/zhoushan5106/guiyihua/cshl%d_normalized.tif', prefix, year),  % Urban
%             sprintf('%stdly/zhoushan5106/guiyihua/CLCD_v01_%d_albert_zhejiang_normalized.tif', prefix, year),   % Landuse
%             sprintf('%sshizhongxin/oushijuli/zhoushan5106/all/guiyihua/szx%d_normalized.tif', prefix, year),   % shizhongxin
%             sprintf('%sgelidu/matlab/zhoushan5106/guiyihua/gelidu%d_normalized.tif', prefix, year)   % gelidu
%         };
% 
%         varNames = {'HAI','EQI','FVC','Rain','LST','GDP1','GDP2','GDP3','Edu','Urban','Landuse','szx','gld'};
% 
%         allData = [];
%         refRows = [];
%         refCols = [];
%         refR = [];
% 
%         % 读取数据
%         for i = 1:length(paths)
%             file = paths{i};
%             if ~isfile(file)
%                 warning('⚠️ 缺失文件: %s', file);
%                 data = nan(refRows * refCols, 1);  % 填充空值
%             else
%                 [raster, R] = readgeoraster(file);
%                 raster = double(raster);
% 
%                 % 若是多波段，取第一个波段
%                 if ndims(raster) > 2
%                     raster = raster(:, :, 1);
%                 end
% 
%                 % 设置参考大小
%                 if isempty(refRows)
%                     refRows = size(raster, 1);
%                     refCols = size(raster, 2);
%                     refR = R;
%                 end
% 
%                 % 尺寸对齐
%                 if ~isequal(size(raster), [refRows, refCols])
%                     raster = imresize(raster, [refRows, refCols], 'nearest');
%                 end
% 
%                 raster = raster(:);  % 转列
%                 data = raster;
%             end
% 
%             allData = [allData, data];  % 合并数据
%         end
% 
%         % 生成坐标 (经纬度)
%         [row, col] = ndgrid(1:refRows, 1:refCols);
%         [lat, lon] = intrinsicToGeographic(refR, col, row);
%         x = lon(:);
%         y = lat(:);
%         yearCol = repmat(year, numel(x), 1);
% 
%         % 拼接整表
%         fullData = [allData, x, y, yearCol];
%         fullVarNames = [varNames, {'x','y','year'}];
% 
%         % ✅ 只检查 x 和 y 是否有效（保留 NaN 变量）
%         validRows = ~isnan(x) & ~isnan(y);
%         cleanData = fullData(validRows, :);
% 
%         fprintf('✅ 有效像元数(只看坐标): %d\n', size(cleanData,1));
% 
%         % ✅ 筛选出 x < 122.002759 的部分
%         x_threshold = 122.002759;
%         idx = cleanData(:, strcmp(fullVarNames,'x')) < x_threshold;
%         subsetData = cleanData(idx, :);
% 
%         if ~isempty(subsetData)
%             T_subset = array2table(subsetData, 'VariableNames', fullVarNames);
%             outFile = fullfile(output_dir, sprintf('zhoushan_%d_x_less122.csv', year));
%             writetable(T_subset, outFile);
%             fprintf('📁 已保存 x < 122.002759 的数据: %s\n', outFile);
%         else
%             fprintf('⚠️ %d 年没有 x < 122.002759 的像元\n', year);
%         end
% 
%         % 分成两半保存
%         half = ceil(size(cleanData, 1)/2);
%         T1 = array2table(cleanData(1:half,:), 'VariableNames', fullVarNames);
%         T2 = array2table(cleanData(half+1:end,:), 'VariableNames', fullVarNames);
% 
%         writetable(T1, fullfile(output_dir, sprintf('zhoushan_%da.csv', year)));
%         writetable(T2, fullfile(output_dir, sprintf('zhoushan_%db.csv', year)));
% 
%         fprintf('📁 已保存: zhoushan_%da.csv 和 zhoushan_%db.csv\n', year, year);
% 
%     catch ME
%         warning('❌ 错误: 处理 %d 年失败：%s', year, ME.message);
%     end
% end

%% HAI-EQI关系与各个因子 —— 拆成5个CSV
% 功能：与原脚本一致地堆叠所有TIF，并将最终结果按行平均拆成5个CSV输出。
% 说明：每个CSV都有完整表头（第一列是指定的firstFile），末两列为x、y坐标。
%      输出文件命名：<原outFile去掉.csv>_part01_of_05.csv ... _part05_of_05.csv

clc; clear;

% === 路径与输出 ===%⭐⭐⭐改这里
% rootDir   = 'data/LOCAL_PATH_03/';
% outFile   = fullfile(rootDir, 'stack3_2000_2009.csv');
% firstFile = 'xiangxian0009.tif';
rootDir   = 'data/LOCAL_PATH_04/'; %⭐⭐⭐改这里
outFile   = fullfile(rootDir, 'stack3_2010_2020.csv'); %⭐⭐⭐改这里
firstFile = 'xiangxian0920.tif'; %⭐⭐⭐改这里

% === 收集文件 ===
S = dir(fullfile(rootDir, '*.tif'));
if isempty(S)
    error('在目录中未找到任何 *.tif：%s', rootDir);
end
allNames = {S.name};
idxFirst = find(strcmpi(allNames, firstFile), 1);
if isempty(idxFirst)
    error('未找到指定第一列文件：%s', firstFile);
end
otherNames = sort(setdiff(allNames, allNames{idxFirst}, 'stable'));
files = [{allNames{idxFirst}}, otherNames];
nFiles = numel(files);
fprintf('将导出 %d 个 TIF 到 CSV，第一列为：%s\n', nFiles, files{1});

% === 读取参考栅格（以第一列文件为参考） ===
[refRaster, R] = readgeoraster(fullfile(rootDir, files{1}));
refRaster = double(refRaster);
if ndims(refRaster) > 2, refRaster = refRaster(:,:,1); end
[nrow, ncol] = size(refRaster);
npix = nrow * ncol;

% === 读取并堆叠所有栅格为列向量 ===
Data = zeros(npix, nFiles);
for j = 1:nFiles
    f = fullfile(rootDir, files{j});
    [A, Rj] = readgeoraster(f);
    A = double(A);
    if ndims(A) > 2, A = A(:,:,1); end
    if ~isequal(size(A), [nrow, ncol])
        warning('尺寸不一致：%s，使用最近邻重采样到参考尺寸。', files{j});
        A = imresize(A, [nrow, ncol], 'nearest');
    end
    Data(:, j) = A(:);
end

% === 生成坐标（根据参考栅格的空间参考） ===
[rowIdx, colIdx] = ndgrid(1:nrow, 1:ncol);
if isprop(R, 'CoordinateSystemType') && strcmp(R.CoordinateSystemType, 'geographic')
    [lat, lon] = intrinsicToGeographic(R, colIdx, rowIdx);
    x = lon(:); y = lat(:);
else
    [xw, yw] = intrinsicToWorld(R, colIdx, rowIdx);
    x = xw(:);  y = yw(:);
end

% === 拆分设置 ===
nParts = 5;
edges = round(linspace(0, npix, nParts + 1));  % 0..npix
partStart = edges(1:end-1) + 1;
partEnd   = edges(2:end);

% 输出文件名
[folder, stem, ~] = fileparts(outFile);
outFiles = cell(1, nParts);
for p = 1:nParts
    outFiles{p} = fullfile(folder, sprintf('%s_part%02d_of_%02d.csv', stem, p, nParts));
end

% === 为每个分段写表头 ===
header = [files, {'x','y'}];
for p = 1:nParts
    if exist(outFiles{p}, 'file'); delete(outFiles{p}); end
    writecell(header, outFiles{p});   % 每个子文件写一行表头
end

% === 分块写出（并在每个块内按分段切片写入对应CSV） ===
blockSize = 500000;  % 可按内存情况调整
numBlocks = ceil(npix / blockSize);
fprintf('总像元数：%d，将拆为 %d 份，每份行数约：%s\n', npix, nParts, mat2str(partEnd - partStart + 1));
fprintf('分块写出：%d 块（每块最多 %d 行）\n', numBlocks, blockSize);

for b = 1:numBlocks
    s = (b-1)*blockSize + 1;
    e = min(b*blockSize, npix);
    % 本块数据
    chunk = [Data(s:e, :), x(s:e), y(s:e)];

    % 将本块切到各分段
    for p = 1:nParts
        L = partStart(p); U = partEnd(p);
        os = max(s, L);
        oe = min(e, U);
        if os <= oe
            j1 = os - s + 1;
            j2 = oe - s + 1;
            writematrix(chunk(j1:j2, :), outFiles{p}, 'WriteMode', 'append');
        end
    end
    fprintf('  已写出第 %d/%d 块：全局行 %d-%d\n', b, numBlocks, s, e);
end

for p = 1:nParts
    fprintf('✅ 完成导出：%s （行 %d-%d）\n', outFiles{p}, partStart(p), partEnd(p));
end
