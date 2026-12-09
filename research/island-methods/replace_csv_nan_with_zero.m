% ============================================
% 批量处理CSV：把NaN替换为0
% ============================================

% 输入输出目录
input_dir  = 'data/LOCAL_PATH_01/';
output_dir = fullfile(input_dir, 'nan为0');

% 如果输出目录不存在，就创建
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% 获取目录下所有CSV文件
csv_files = dir(fullfile(input_dir, '*.csv'));

for i = 1:length(csv_files)
    % 文件名
    file_name = csv_files(i).name;
    input_path = fullfile(input_dir, file_name);
    output_path = fullfile(output_dir, file_name);

    % 读取CSV
    T = readtable(input_path);

    % 替换NaN为0
    T{:,:}(isnan(T{:,:})) = 0;

    % 保存到新目录，保持原文件名
    writetable(T, output_path);

    fprintf('✅ 已处理文件: %s\n', file_name);
end

fprintf('🎉 所有文件已处理完毕，结果保存到: %s\n', output_dir);
