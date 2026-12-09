% 读取数据 a和b的坐标系单位必须都是m不能是°
a = shaperead('data/LOCAL_PATH_01/'); %陆地
b = shaperead('data/LOCAL_PATH_02/'); %岛屿

% 提取a的所有边界点坐标（面转边界）
[a_x, a_y] = deal(a.X(~isnan(a.X)), a.Y(~isnan(a.Y)));
a_points = [a_x(:), a_y(:)];

% 初始化结果
num_b = numel(b);
minDist = zeros(num_b,1);
b_closest_point = zeros(num_b, 2);
a_closest_point = zeros(num_b, 2);

% 获取所有字段名（排除Geometry, X, Y等自动字段）
allFieldNames = fieldnames(b);
geomFields = {'Geometry', 'BoundingBox', 'X', 'Y'};
attrFields = setdiff(allFieldNames, geomFields);

% 创建结构数组保存属性
attrTable = struct();

for k = 1:length(attrFields)
    attrTable.(attrFields{k}) = cell(num_b, 1); % 使用 cell 兼容字符串
end

for i = 1:num_b
    % 边界点
    bx = b(i).X(~isnan(b(i).X));
    by = b(i).Y(~isnan(b(i).Y));
    b_points = [bx(:), by(:)];

    % 距离计算
    D = pdist2(b_points, a_points);
    [minDist(i), idx] = min(D(:));
    [row, col] = ind2sub(size(D), idx);

    b_closest_point(i,:) = b_points(row,:);
    a_closest_point(i,:) = a_points(col,:);

    % 保存属性字段
    for k = 1:length(attrFields)
        attrTable.(attrFields{k}){i} = b(i).(attrFields{k});
    end
end

% 构建属性表格
attrT = struct2table(attrTable);

% 构建最终表格
T = table((1:num_b)', minDist, b_closest_point(:,1), b_closest_point(:,2), ...
          a_closest_point(:,1), a_closest_point(:,2), ...
          'VariableNames', {'ID','Distance','BX','BY','AX','AY'});

% 拼接属性字段
T = [T attrT];

% 显示并保存
disp(T);

writetable(T, 'data/LOCAL_PATH_03/');
