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
%             sprintf('%szhibeihuifuli/zhoushan5106/fvc%d_250.tif', prefix, year),  % FVC
%             sprintf('%sjiangshui/zhoushan5106/%d.tif', prefix, year),  % Rain
%             sprintf('%srehuanjing/MODIS_YRD_LST：2002-2021/zhoushan5106/%d.tif', prefix, year),  % LST
%             sprintf('%sGDP/zhoushan5106/GDP1/%dGDP1.tif', prefix, year),  % GDP1
%             sprintf('%sGDP/zhoushan5106/GDP2/%dGDP2.tif', prefix, year),  % GDP2
%             sprintf('%sGDP/zhoushan5106/GDP3/%dGDP3.tif', prefix, year),  % GDP3
%             sprintf('%sbenkejiaoyu/【五六七普人口数据】我国区县层级的人口受教育情况/zhoushan5106/New Folder/bkl%d.tif', prefix, year),  % Edu
%             sprintf('%schengshihualv/zhoushan5106/cshl%d.tif', prefix, year),  % Urban
%             sprintf('%stdly/zhoushan5106/CLCD_v01_%d_albert_zhejiang.tif', prefix, year)   % Landuse
%             sprintf('%sshizhongxin/oushijuli/zhoushan5106/all/szx%d.tif', prefix, year)   % shizhongxin
%             sprintf('%sgelidu/matlab/zhoushan5106/gelidu%d.tif', prefix, year)   % gelidu
% 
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
%         % 去除含 NaN 的行
%         validRows = all(~isnan(fullData), 2);
%         cleanData = fullData(validRows, :);
% 
%         fprintf('✅ 有效像元数: %d\n', size(cleanData,1));
% 
%         % 分成两半保存qgin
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

%% 用于归一化，保留所有xy，不删去存在NAN的行
%% 未分类，原像元值：
years = 2000:2020;
output_dir = 'data/LOCAL_PATH_03/';
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

for year = years
    fprintf('\n📅 正在处理 %d 年数据...\n', year);

    try
        % 文件路径模板
        prefix = 'data/LOCAL_PATH_04/';
        paths = {
            sprintf('%sresults/HAI/HAI%d.tif', prefix, year),     % HAI
            sprintf('%sresults/EQI/EQI%d.tif', prefix, year),     % EQI
            sprintf('%szhibeihuifuli/zhoushan5106/guiyihua/fvc%d_250_normalized.tif', prefix, year),  % FVC
            sprintf('%sjiangshui/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),  % Rain            
            sprintf('%srehuanjing/MODIS_YRD_LST：2002-2021/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),  % LST
            sprintf('%sGDP/zhoushan5106/GDP1/guiyihua/%dGDP1_normalized.tif', prefix, year),  % GDP1
            sprintf('%sGDP/zhoushan5106/GDP2/guiyihua/%dGDP2_normalized.tif', prefix, year),  % GDP2
            sprintf('%sGDP/zhoushan5106/GDP3/guiyihua/%dGDP3_normalized.tif', prefix, year),  % GDP3
            sprintf('%sbenkejiaoyu/【五六七普人口数据】我国区县层级的人口受教育情况/zhoushan5106/New Folder/guiyihua/bkl%d_normalized.tif', prefix, year),  % Edu
            sprintf('%schengshihualv/zhoushan5106/guiyihua/cshl%d_normalized.tif', prefix, year),  % Urban
            sprintf('%stdly/zhoushan5106/guiyihua/CLCD_v01_%d_albert_zhejiang_normalized.tif', prefix, year),   % Landuse
            sprintf('%sshizhongxin/oushijuli/zhoushan5106/all/guiyihua/szx%d_normalized.tif', prefix, year),   % shizhongxin
            sprintf('%sgelidu/matlab/zhoushan5106/guiyihua/gelidu%d_normalized.tif', prefix, year)   % gelidu
        };

        varNames = {'HAI','EQI','FVC','Rain','LST','GDP1','GDP2','GDP3','Edu','Urban','Landuse','szx','gld'};

        allData = [];
        refRows = [];
        refCols = [];
        refR = [];

        % 读取数据
        for i = 1:length(paths)
            file = paths{i};
            if ~isfile(file)
                warning('⚠️ 缺失文件: %s', file);
                data = nan(refRows * refCols, 1);  % 填充空值
            else
                [raster, R] = readgeoraster(file);
                raster = double(raster);

                % 若是多波段，取第一个波段
                if ndims(raster) > 2
                    raster = raster(:, :, 1);
                end

                % 设置参考大小
                if isempty(refRows)
                    refRows = size(raster, 1);
                    refCols = size(raster, 2);
                    refR = R;
                end

                % 尺寸对齐
                if ~isequal(size(raster), [refRows, refCols])
                    raster = imresize(raster, [refRows, refCols], 'nearest');
                end

                raster = raster(:);  % 转列
                data = raster;
            end

            allData = [allData, data];  % 合并数据
        end

        % 生成坐标 (经纬度)
        [row, col] = ndgrid(1:refRows, 1:refCols);
        [lat, lon] = intrinsicToGeographic(refR, col, row);
        x = lon(:);
        y = lat(:);
        yearCol = repmat(year, numel(x), 1);

        % 拼接整表
        fullData = [allData, x, y, yearCol];
        fullVarNames = [varNames, {'x','y','year'}];

        % ✅ 只检查 x 和 y 是否有效（保留 NaN 变量）
        validRows = ~isnan(x) & ~isnan(y);
        cleanData = fullData(validRows, :);

        fprintf('✅ 有效像元数(只看坐标): %d\n', size(cleanData,1));

        % ✅ 筛选出 x < 122.002759 的部分
        x_threshold = 122.002759;
        idx = cleanData(:, strcmp(fullVarNames,'x')) < x_threshold;
        subsetData = cleanData(idx, :);

        if ~isempty(subsetData)
            T_subset = array2table(subsetData, 'VariableNames', fullVarNames);
            outFile = fullfile(output_dir, sprintf('zhoushan_%d_x_less122.csv', year));
            writetable(T_subset, outFile);
            fprintf('📁 已保存 x < 122.002759 的数据: %s\n', outFile);
        else
            fprintf('⚠️ %d 年没有 x < 122.002759 的像元\n', year);
        end

        % 分成两半保存
        half = ceil(size(cleanData, 1)/2);
        T1 = array2table(cleanData(1:half,:), 'VariableNames', fullVarNames);
        T2 = array2table(cleanData(half+1:end,:), 'VariableNames', fullVarNames);

        writetable(T1, fullfile(output_dir, sprintf('zhoushan_%da.csv', year)));
        writetable(T2, fullfile(output_dir, sprintf('zhoushan_%db.csv', year)));

        fprintf('📁 已保存: zhoushan_%da.csv 和 zhoushan_%db.csv\n', year, year);

    catch ME
        warning('❌ 错误: 处理 %d 年失败：%s', year, ME.message);
    end
end
