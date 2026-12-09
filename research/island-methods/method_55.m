
% 📌 MATLAB 脚本：基于 .tif 栅格数据构建随机森林模型并进行单变量模拟预测（EQI为目标）

% 变量名称
var_names = {'EQI', 'FVC', 'Rain', 'LST', ...
             'GDP1', 'GDP2', 'GDP3', 'Edu', 'Urban', 'Landuse'};

% tif文件路径（EQI放首位）
tif_paths = {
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

fprintf('📥 正在读取并对齐所有 TIF 文件...\n');
n_vars = length(tif_paths);
valid_var_idx = true(1, n_vars);  % 跟踪哪些变量有效

% EQI作为基准参考
[ref_data, R_ref] = readgeoraster(tif_paths{1});
ref_data = double(ref_data);
ref_data(ref_data < -999 | ref_data > 1e10) = NaN;
[nr, nc] = size(ref_data);
data_stack = NaN(nr, nc, n_vars);  % 初始化
data_stack(:, :, 1) = ref_data;

[xq, yq] = meshgrid(1:nc, 1:nr);  % 构建统一网格

% 从第2个变量开始依次处理
for i = 2:n_vars
    try
        [A, R] = readgeoraster(tif_paths{i});
        A = double(A);
        A(A < -999 | A > 1e10) = NaN;

        % 重采样（如有必要）
        if ~isequal(size(A), [nr, nc])
            fprintf("⚠️ 大小不一致，正在重采样：%s\n", tif_paths{i});
            [x, y] = meshgrid(linspace(1, nc, size(A,2)), linspace(1, nr, size(A,1)));
            A = interp2(x, y, A, xq, yq, 'linear', NaN);
        end

        % 如果整层都是NaN，标记为无效
        if all(isnan(A), 'all')
            fprintf("❌ 变量全为NaN，跳过：%s\n", var_names{i});
            valid_var_idx(i) = false;
            continue;
        end

        data_stack(:, :, i) = A;
    catch ME
        fprintf("❌ 读取失败：%s\n%s\n", tif_paths{i}, ME.message);
        valid_var_idx(i) = false;
    end
end

% 清理无效变量
var_names = var_names(valid_var_idx);
data_stack = data_stack(:, :, valid_var_idx);
n_vars = size(data_stack, 3);
fprintf("✅ 成功载入变量数: %d\n", n_vars);

% 重塑为二维数组并删除NaN
data_2d = reshape(data_stack, nr * nc, n_vars);
fprintf('📊 总像元数: %d\n', size(data_2d,1));
data_2d = rmmissing(data_2d);
fprintf('✅ 有效样本数: %d\n', size(data_2d,1));

if size(data_2d, 1) < 10
    error('❌ 有效样本太少，无法建模，请检查数据。');
end

% 随机采样最多10000个样本
sample_size = min(10000, size(data_2d,1));
ix = randperm(size(data_2d,1), sample_size);
sample_data = data_2d(ix, :);
Y = sample_data(:, 1);      % 目标变量 EQI
X = sample_data(:, 2:end);  % 特征变量

% 构建随机森林模型
fprintf('🌲 训练随机森林模型...\n');
Mdl = fitrensemble(X, Y, ...
    'Method', 'Bag', ...
    'NumLearningCycles', 500, ...
    'Learners', templateTree());

% 单变量替代实验
X_median = median(X, 1, 'omitnan');
mean_preds = zeros(1, size(X,2));

for i = 1:size(X,2)
    X_test = repmat(X_median, sample_size, 1);
    X_test(:, i) = X(:, i);  % 替换为该变量的真实值

    preds = predict(Mdl, X_test);
    preds = preds(~isnan(preds) & preds < 1000 & preds > 0);
    if ~isempty(preds)
        mean_preds(i) = mean(preds);
    else
        mean_preds(i) = NaN;
    end
    fprintf("✅ %s 模拟预测均值：%.3f\n", var_names{i+1}, mean_preds(i));
end

% 保存CSV
T = table(var_names(2:end)', mean_preds', ...
    'VariableNames', {'Variable', 'MeanPrediction'});
writetable(T, 'data/LOCAL_PATH_11/');
fprintf('✅ 已保存预测结果到 CSV。\n');
