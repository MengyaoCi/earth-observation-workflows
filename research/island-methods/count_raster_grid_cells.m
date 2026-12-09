% 一个文件夹中所有栅格的像元数
% 设置文件夹路径
folder = 'data/LOCAL_PATH_01/';

% 获取文件夹下所有tif文件
files = dir(fullfile(folder, '*.tif'));

for i = 1:length(files)
    % 拼接完整路径
    filepath = fullfile(files(i).folder, files(i).name);
    
    % 读取栅格信息
    info = georasterinfo(filepath);
    
    % 获取行列数
    rows = info.RasterSize(1);
    cols = info.RasterSize(2);
    
    % 当前文件像元个数
    num_pixels = rows * cols;
    
    % 输出结果
    fprintf('文件 %s 的像元个数：%d\n', files(i).name, num_pixels);
end
