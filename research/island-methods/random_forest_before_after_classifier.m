% 文件名模板设置
years = 2000:2020;
n_years = numel(years);
var_names = {'FVC', 'Rain', 'Temp', 'LST', 'GDP1', 'GDP2', 'GDP3', 'Edu', 'Urban', 'Landuse'};
n_vars = numel(var_names);
mean_table = array2table(zeros(n_years, n_vars), 'VariableNames', var_names);
mean_table.year = years';

% 文件路径模板（注意变量顺序要与 var_names 一一对应）
base_paths = {
    'data/LOCAL_PATH_01/'
    'data/LOCAL_PATH_02/'
    'data/LOCAL_PATH_03/'
    'data/LOCAL_PATH_04/'
    'data/LOCAL_PATH_05/'
    'data/LOCAL_PATH_06/'
    'data/LOCAL_PATH_07/'
    'data/LOCAL_PATH_08/'
    'data/LOCAL_PATH_09/'
    'data/LOCAL_PATH_10/'
};

% 提取每年的变量均值
for i = 1:n_years
    y = years(i);
    for j = 1:n_vars
        tif_path = sprintf(base_paths{j}, y);
        if isfile(tif_path)
            [A, R] = readgeoraster(tif_path);
            A = double(A);
            A(A == R.MissingDataIndicator | A == -9999) = NaN;
            mean_table{i, j} = nanmean(A(:));
        else
            fprintf('⚠️ 文件不存在：%s\n', tif_path);
            mean_table{i, j} = NaN;
        end
    end
end

% 重排列顺序
mean_table = movevars(mean_table, 'year', 'Before', 1);

% 保存为CSV
writetable(mean_table, 'data/LOCAL_PATH_11/');
disp('✅ 年度均值提取完成');
% ===============================================
% 脚本名称：rf_turning_point_driver_analysis.m
% 功能：基于随机森林分析2009年转折点驱动因素
% 输入：2000–2020年每年非HAI/EQI变量均值
% 输出：变量重要性排序表格 + 可视化图
% 作者：ChatGPT + 用户数据结构
% ===============================================

% 清空环境
clc; clear;

% ==== 1. 读取已生成的年度变量均值数据 ====
input_csv = 'data/LOCAL_PATH_12/';
T = readtable(input_csv);

% ==== 2. 去除2009年数据（转折点年份） ====
T(T.year == 2009, :) = [];

% ==== 3. 构造标签变量：是否为转折后 ====
T.is_after = T.year >= 2010;   % 2010及以后视为转折后，标记为1

% ==== 4. 准备模型输入输出 ====
% X：10个变量（不含year与标签）
X = T{:, 2:end-1};  % 从第二列到倒数第二列是变量数据
y = T.is_after;     % 标签列

% ==== 5. 构建随机森林分类模型 ====
rng(1);  % 保证结果可复现
nTrees = 300;
Mdl = TreeBagger(nTrees, X, y, ...
    'Method', 'classification', ...
    'OOBPrediction', 'On', ...
    'OOBPredictorImportance', 'on');

% ==== 6. 提取变量重要性 ====
importance = Mdl.OOBPermutedPredictorDeltaError;  % MDA法
varnames = T.Properties.VariableNames(2:end-1);   % 提取变量名（不含year和is_after）

% ==== 7. 输出变量重要性为表格并排序 ====
imp_table = table(varnames', importance', ...
    'VariableNames', {'Variable', 'Importance'});
imp_table = sortrows(imp_table, 'Importance', 'descend');

% ==== 8. 保存CSV结果 ====
output_csv = 'data/LOCAL_PATH_13/';
writetable(imp_table, output_csv);
disp(['✅ 已保存变量重要性排序表格至：' output_csv]);

% ==== 9. 可视化重要性排序图 ====
figure;
barh(imp_table.Importance(end:-1:1), 'FaceColor', [0.2 0.6 0.8]);
yticks(1:length(varnames));
yticklabels(imp_table.Variable(end:-1:1));
xlabel('Mean Decrease in Accuracy (MDA)');
title('变量对2009年人地关系转折点的贡献');
grid on;
set(gca, 'FontSize', 12);
set(gcf, 'Position', [100 100 600 400]);

% 可选保存图
saveas(gcf, 'data/LOCAL_PATH_14/');

% ==== 10. 结果展示 ====
disp('✅ 转折点驱动因子分析完成，结果如下：');
disp(imp_table);
