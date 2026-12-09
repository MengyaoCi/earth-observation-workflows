years = 2000:2020;
result_all_years = table();  % 初始化总表格

for year = years
    fprintf('\n📅 正在处理年份: %d\n', year);

    % --------------------------
    % 变量名称
    var_names = {'HAI', 'FVC', 'Rain', 'LST', ...
                 'GDP1', 'GDP2', 'GDP3', 'Edu', 'Urban', 'Landuse'};

    % tif文件路径（⚠️ 注意替换年份）
    tif_paths = {
        sprintf('data/LOCAL_PATH_01/', year)
        sprintf('data/LOCAL_PATH_02/', year)
        sprintf('data/LOCAL_PATH_03/', year)
        sprintf('data/LOCAL_PATH_04/', year)
        sprintf('data/LOCAL_PATH_05/', year)
        sprintf('data/LOCAL_PATH_06/', year)
        sprintf('data/LOCAL_PATH_07/', year)
        sprintf('data/LOCAL_PATH_08/', year)
        sprintf('data/LOCAL_PATH_09/', year)
        sprintf('data/LOCAL_PATH_10/', year)
    };

    try
        % 👉 以下内容为你原有逻辑（可提炼为函数）
        % 读取并对齐数据、构建随机森林、单变量预测...

        % --------------------------
        % == 数据读取与对齐 ==
        n_vars = length(tif_paths);
        valid_var_idx = true(1, n_vars);
        [ref_data, R_ref] = readgeoraster(tif_paths{1});
        ref_data = double(ref_data);
        ref_data(ref_data < -999 | ref_data > 1e10) = NaN;
        [nr, nc] = size(ref_data);
        data_stack = NaN(nr, nc, n_vars);
        data_stack(:, :, 1) = ref_data;

        [xq, yq] = meshgrid(1:nc, 1:nr);

        for i = 2:n_vars
            try
                [A, R] = readgeoraster(tif_paths{i});
                A = double(A);
                A(A < -999 | A > 1e10) = NaN;

                if ~isequal(size(A), [nr, nc])
                    [x, y] = meshgrid(linspace(1, nc, size(A,2)), linspace(1, nr, size(A,1)));
                    A = interp2(x, y, A, xq, yq, 'linear', NaN);
                end

                if all(isnan(A), 'all')
                    valid_var_idx(i) = false;
                    continue;
                end

                data_stack(:, :, i) = A;
            catch
                valid_var_idx(i) = false;
            end
        end

        var_names = var_names(valid_var_idx);
        data_stack = data_stack(:, :, valid_var_idx);
        n_vars = size(data_stack, 3);
        data_2d = reshape(data_stack, nr * nc, n_vars);
        data_2d = rmmissing(data_2d);

        if size(data_2d, 1) < 10
            warning('⚠️ 有效样本太少，跳过年份 %d', year);
            continue;
        end

        sample_size = min(10000, size(data_2d,1));
        ix = randperm(size(data_2d,1), sample_size);
        sample_data = data_2d(ix, :);
        Y = sample_data(:, 1);
        X = sample_data(:, 2:end);

        Mdl = fitrensemble(X, Y, ...
            'Method', 'Bag', ...
            'NumLearningCycles', 500, ...
            'Learners', templateTree());

        X_median = median(X, 1, 'omitnan');
        mean_preds = zeros(1, size(X,2));
        for i = 1:size(X,2)
            X_test = repmat(X_median, sample_size, 1);
            X_test(:, i) = X(:, i);
            preds = predict(Mdl, X_test);
            preds = preds(~isnan(preds) & preds < 1000 & preds > 0);
            mean_preds(i) = mean(preds, 'omitnan');
        end

        % 👉 合并年份标签
        T = table(repmat(year, length(mean_preds), 1), var_names(2:end)', mean_preds', ...
            'VariableNames', {'Year', 'Variable', 'MeanPrediction'});
        result_all_years = [result_all_years; T];

    catch ME
        fprintf('❌ 年份 %d 处理失败：%s\n', year, ME.message);
    end
end

% 👉 保存所有年份结果
writetable(result_all_years, 'data/LOCAL_PATH_11/');
fprintf('📦 所有年份已处理完成，结果已保存。\n');
