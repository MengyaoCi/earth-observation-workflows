%% 未分类（即还没有离散化处理），原像元值：
years = 2000:2000;
output_dir = 'data/LOCAL_PATH_01/';
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% 定义需要转换为NaN的无效值
invalid_values = [-3.40282346638529E+38, -2147483647, 65535, -32768, -1.797693e+308];

for year = years
    fprintf('\n📅 正在处理 %d 年数据...\n', year);

    try
        % 文件路径模板
        prefix = 'data/LOCAL_PATH_02/';
        paths = {
            sprintf('%sresults/HAI/HAI%d.tif', prefix, year),     % HAI
            sprintf('%sresults/EQI/EQI%d.tif', prefix, year),     % EQI
            sprintf('%szhibeihuifuli/zhoushan5106/guiyihua/fvc%d_250_normalized.tif', prefix, year),  % FVC
            sprintf('%sjiangshui/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),  % Rain
            sprintf('%sqiwen/zhoushan5106/guiyihua/%d_normalized.tif', prefix, year),     % Temp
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

        varNames = {'HAI','EQI','FVC','Rain','Temp','LST','GDP1','GDP2','GDP3','Edu','Urban','Landuse','szx','gld'};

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

                % 将指定的无效值转换为NaN
                raster(ismember(raster, invalid_values)) = NaN;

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

        % 去除含 NaN 的行
        validRows = all(~isnan(fullData), 2);
        cleanData = fullData(validRows, :);

        fprintf('✅ 有效像元数: %d\n', size(cleanData,1));

        % 分成10份保存
        n_parts = 10;
        n_rows = size(cleanData, 1);
        rows_per_part = ceil(n_rows / n_parts);
        fprintf('🔢 总行数: %d，每份约: %d 行\n', n_rows, rows_per_part);

        for part = 1:n_parts
            start_idx = (part - 1) * rows_per_part + 1;
            end_idx = min(part * rows_per_part, n_rows);

            T_part = array2table(cleanData(start_idx:end_idx, :), 'VariableNames', fullVarNames);
            filename = sprintf('zhoushan_%d%02d.csv', year, part);  % 两位数编号
            writetable(T_part, fullfile(output_dir, filename));
        end

        fprintf('📁 已保存: zhoushan_%d01.csv ~ zhoushan_%d10.csv\n', year, year);

    catch ME
        warning('❌ 错误: 处理 %d 年失败：%s', year, ME.message);
    end
end
