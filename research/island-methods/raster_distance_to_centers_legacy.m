% 最简单的内存修复版本
% 设置输入输出路径
input_file = 'data/LOCAL_PATH_01/';
output_file = 'data/LOCAL_PATH_02/';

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

% 获取影像信息
info = geotiffinfo(input_file);
height = info.Height;
width = info.Width;
fprintf('影像尺寸：%d x %d\n', width, height);

% 估算内存需求
memory_needed_gb = (width * height * 4) / (1024^3); % single类型4字节
fprintf('预计需要内存：%.2f GB\n', memory_needed_gb);

% 清理内存
clear all;
clc;

% 重新设置变量
input_file = 'data/LOCAL_PATH_03/';
output_file = 'data/LOCAL_PATH_04/';
info = geotiffinfo(input_file);

try
    % 尝试读取数据
    fprintf('正在读取数据...\n');
    [data, R] = geotiffread(input_file);
    
    % 立即检查数据类型
    fprintf('原始数据类型：%s\n', class(data));
    
    % 如果是double类型，需要转换
    if isa(data, 'double')
        fprintf('正在转换数据类型...\n');
        % 方法1：尝试就地转换
        try
            data = single(data);
            fprintf('成功转换为single类型\n');
        catch
            fprintf('就地转换失败，尝试分块转换...\n');
            % 方法2：分块转换
            block_rows = 5000; % 每次转换5000行
            for i = 1:block_rows:size(data, 1)
                end_row = min(i + block_rows - 1, size(data, 1));
                data(i:end_row, :) = single(data(i:end_row, :));
                if mod(i, block_rows*10) == 1
                    fprintf('转换进度：%.1f%%\n', (i/size(data,1))*100);
                end
            end
        end
    end
    
    % 创建二值掩膜
    fprintf('创建二值掩膜...\n');
    bw = data == 0;
    
    % 释放原始数据内存
    clear data;
    
    % 计算欧氏距离
    fprintf('计算欧氏距离...\n');
    distMap = bwdist(~bw, 'euclidean');
    
    % 释放掩膜内存
    clear bw;
    
    % 转换为single类型
    if ~isa(distMap, 'single')
        distMap = single(distMap);
    end
    
    % 转换为实际地面距离
    fprintf('转换为地面距离...\n');
    pixelSize = single(27.79612956);
    distMap = distMap * pixelSize;
    
    % 写出结果
    fprintf('保存结果...\n');
    geotiffwrite(output_file, distMap, R, ...
        'GeoKeyDirectoryTag', info.GeoTIFFTags.GeoKeyDirectoryTag);
    
    % 验证输出
    if exist(output_file, 'file')
        fprintf('文件成功保存至：%s\n', output_file);
        file_info = dir(output_file);
        fprintf('文件大小：%.2f GB\n', file_info.bytes / (1024^3));
    else
        error('文件保存失败！');
    end
    
    disp('欧氏距离（单位：米）计算完成并保存。');
    
catch ME
    fprintf('错误：%s\n', ME.message);
    fprintf('建议：\n');
    fprintf('1. 关闭其他程序释放内存\n');
    fprintf('2. 增加系统虚拟内存\n');
    fprintf('3. 考虑使用更小的子区域进行测试\n');
    fprintf('4. 联系系统管理员增加RAM\n');
    
    % 显示内存使用情况
    [~, sys] = memory;
    fprintf('系统内存：%.2f GB 可用，%.2f GB 总计\n', ...
        sys.PhysicalMemory.Available/(1024^3), ...
        sys.PhysicalMemory.Total/(1024^3));
end
