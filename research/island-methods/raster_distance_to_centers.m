% 这个代码在本地是完全可以用的
% 设置输入输出路径
% input_file = 'data/LOCAL_PATH_01/';
% output_file = 'data/LOCAL_PATH_02/';
input_file = 'data/LOCAL_PATH_03/';
output_file = 'data/LOCAL_PATH_04/';

% 检查输入文件是否存在
if ~exist(input_file, 'file')
    error('输入文件不存在：%s', input_file);
end

% 检查并创建输出目录
output_dir = fileparts(output_file);
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
    fprintf('创建输出目录：%s\n', output_dir);
end

% 用 geotiffread 读取数据和空间参考
[data, R] = geotiffread(input_file);
info = geotiffinfo(input_file); % 获取投影信息

% ✅ 直接转为 single 类型（float）而不是 double
data = single(data); % 转为 single 类型，节省内存

% 创建二值掩膜
bw = data == 0; % 目标为0像元，非目标为1

% 计算欧氏距离（单位为像元）
distMap = bwdist(~bw, 'euclidean');

% ✅ 确保距离图也是 single 类型
distMap = single(distMap);

% ✅ 将像元距离转换为实际地面距离（单位：米）
pixelSize = single(32.44188676); % 实际像元分辨率（单位：米），也使用single类型
distMap = distMap * pixelSize;

% 写出 GeoTIFF，保留原始投影信息
geotiffwrite(output_file, distMap, R, ...
    'GeoKeyDirectoryTag', info.GeoTIFFTags.GeoKeyDirectoryTag);

% 验证输出是否成功
if exist(output_file, 'file')
    fprintf('文件成功保存至：%s\n', output_file);
    file_info = dir(output_file);
    fprintf('文件大小：%.2f MB\n', file_info.bytes / (1024*1024));
else
    error('文件保存失败！');
end

disp('欧氏距离（单位：米）计算完成并保存。');
