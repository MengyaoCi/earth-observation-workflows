% 输入归一化后的csv，输出tif归一化并离散化处理后的像元值的csv数据
% CSV文件批量离散化处理（基于列名）
% 指定列名保持不变: HAI-EQI、x、y
% 指定列名进行离散化: FVC、Rain、area、LST、GDP1、GDP2、GDP3、Edu、Urban、Landuse、szx、gld
% 离散化规则: 0≤数据<10为1, 10≤数据<20为2, ..., 90≤数据≤100为10

clear;
clc;

% 设置输入和输出路径
input_folder = 'data/LOCAL_PATH_01/';
output_folder = 'data/LOCAL_PATH_02/';

% 创建输出文件夹（如果不存在）
if ~exist(output_folder, 'dir')
    mkdir(output_folder);
end

% 获取所有CSV文件
csv_files = dir(fullfile(input_folder, '*.csv'));
total_files = length(csv_files);

if total_files == 0
    fprintf('未找到CSV文件，请检查路径是否正确！\n');
    return;
end

fprintf('找到 %d 个CSV文件，开始处理...\n', total_files);

% 处理每个CSV文件
for i = 1:total_files
    try
        % 获取文件路径
        input_file = fullfile(input_folder, csv_files(i).name);
        output_file = fullfile(output_folder, csv_files(i).name);
        
        fprintf('正在处理文件 %d/%d: %s\n', i, total_files, csv_files(i).name);
        
        % 读取CSV文件
        data = readtable(input_file);
        
        % 获取数据维度
        [num_rows, num_cols] = size(data);
        
        if num_cols < 1
            fprintf('警告: 文件 %s 没有数据列，跳过处理\n', csv_files(i).name);
            continue;
        end
        
        % 复制原始数据
        processed_data = data;
        
        % 定义需要保持不变的列名
        % keep_unchanged = {'xiangxian0009_tif', 'x', 'y'}; %⭐⭐⭐改这里
        keep_unchanged = {'xiangxian0920_tif', 'x', 'y'}; %⭐⭐⭐改这里
        
        % 定义需要离散化处理的列名 %⭐⭐⭐改这里
       %  discretize_cols = {'GDP10009avg_normalized_tif', 'GDP20009avg_normalized_tif', 'GDP30009avg_normalized_tif', 'area0009avg_normalized_tif', 'bkl0009avg_normalized_tif', 'cshl0009avg_normalized_tif', 'gld10009avg_normalized_tif', 'gld20009avg_normalized_tif', 'js0009avg_normalized_tif', 'rhj0009avg_normalized_tif', 'szx0009avg_normalized_tif', 'tdly0009avg_normalized_tif', 'zbhfl0009avg_normalized_tif'};
       discretize_cols = {'GDP11020avg_normalized_tif', 'GDP21020avg_normalized_tif', 'GDP31020avg_normalized_tif', 'area1020avg_normalized_tif', 'bkl1020avg_normalized_tif', 'cshl1020avg_normalized_tif', 'gld11020avg_normalized_tif', 'gld21020avg_normalized_tif', 'js1020avg_normalized_tif', 'rhj1020avg_normalized_tif', 'szx1020avg_normalized_tif', 'tdly1020avg_normalized_tif', 'zbhfl1020avg_normalized_tif'};
        
        % 获取所有列名
        column_names = data.Properties.VariableNames;
        
        % 对每一列进行处理
        for col = 1:num_cols
            current_col_name = column_names{col};
            
            % 检查当前列是否需要离散化处理
            if ismember(current_col_name, discretize_cols)
                % 获取当前列的数据
                column_data = table2array(data(:, col));
                
                % 检查是否为数值类型
                if isnumeric(column_data)
                    % 进行离散化处理
                    discretized_data = discretize_column(column_data);
                    
                    % 将处理后的数据写回表格
                    processed_data{:, col} = discretized_data;
                    
                    fprintf('  - 列 "%s" 已进行离散化处理\n', current_col_name);
                else
                    fprintf('警告: 列 "%s" 不是数值类型，保持原样\n', current_col_name);
                end
            elseif ismember(current_col_name, keep_unchanged)
                fprintf('  - 列 "%s" 保持不变\n', current_col_name);
                % 保持不变的列不需要额外处理
            else
                fprintf('  - 列 "%s" 未在指定列表中，保持原样\n', current_col_name);
            end
        end
        
        % 保存处理后的数据
        writetable(processed_data, output_file);
        
    catch ME
        fprintf('处理文件 %s 时发生错误: %s\n', csv_files(i).name, ME.message);
        continue;
    end
end

fprintf('批量处理完成！所有文件已保存到: %s\n', output_folder);

% 离散化函数
function discretized = discretize_column(data)
    % 初始化输出数组
    discretized = zeros(size(data));
    
    % 处理每个数据点
    for j = 1:length(data)
        value = data(j);
        
        % 处理NaN值
        if isnan(value)
            discretized(j) = NaN;
            continue;
        end
        
        % 离散化规则
        if value >= 0 && value < 10
            discretized(j) = 1;
        elseif value >= 10 && value < 20
            discretized(j) = 2;
        elseif value >= 20 && value < 30
            discretized(j) = 3;
        elseif value >= 30 && value < 40
            discretized(j) = 4;
        elseif value >= 40 && value < 50
            discretized(j) = 5;
        elseif value >= 50 && value < 60
            discretized(j) = 6;
        elseif value >= 60 && value < 70
            discretized(j) = 7;
        elseif value >= 70 && value < 80
            discretized(j) = 8;
        elseif value >= 80 && value < 90
            discretized(j) = 9;
        elseif value >= 90 && value <= 100
            discretized(j) = 10;
        else
            % 超出范围的值保持原样或设为特殊值
            discretized(j) = value; % 或者可以设为0或其他特殊标记
        end
    end
end
