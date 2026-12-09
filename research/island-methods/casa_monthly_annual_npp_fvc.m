%% CASA NPP & FVC (monthly & annual) — All-in-one with auto-alignment
% 需要四个文件夹内各自恰好12个同月份的GeoTIFF（可不同网格，本脚本会自动重采样对齐）：
%   NDVI（月；[-1,1]）、气温（月均, °C）、降水（月总, mm）、短波总辐射（月总, MJ/m2）
% 输出：data/LOCAL_PATH_01/
%   NPP_month01..12.tif  （gC/m2/month）
%   NPP_annual.tif       （gC/m2/year）
%   FVC_month01..12.tif  （0..1）
%   FVC_annual.tif       （年度平均FVC，0..1）

% ====== 你的四个输入路径（UNC 共享盘）======
ndviDir = 'data/LOCAL_PATH_02/';
tempDir = 'data/LOCAL_PATH_03/';
precDir = 'data/LOCAL_PATH_04/';
solDir  = 'data/LOCAL_PATH_05/';
outDir  = 'data/LOCAL_PATH_06/';

% 运行主流程
run_casa_npp_fvc_autoalign(ndviDir, tempDir, precDir, solDir, outDir);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% 主函数（自动对齐版本）
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function run_casa_npp_fvc_autoalign(ndviDir, tempDir, precDir, solDir, outDir)
% CASA NPP & FVC (monthly & annual) — 自动将所有输入重采样到统一网格
% NPP：NPP = (0.5*SOL) * FPAR * Te1 * Te2 * W * Emax
% FPAR：SR法（SR=(1+NDVI)/(1-NDVI)），线性拉伸到[0.001,0.95]
% 温度胁迫：经典CASA双因子；Topt取"NDVI最大月"的当月温度（全NaN时退化为像元月均温）
% 水分胁迫：W = 0.5 + 0.5*(ET/PET)，PET=Thornthwaite（月尺度），ET=Turc–Pike近似
% FVC：FVC = (NDVI − NDVImin) / (NDVImax − NDVImin)，裁剪[0,1]；年度FVC=12月平均

global geoInfo; % 声明全局变量用于存储地理信息

%% ========= 参数区（如有植被类型栅格可在此填写） =========
vegCodeRasterPath = '';     % 例如 'data/LOCAL_PATH_07/'；无则留空
vegCodeDefault    = 12;     % 无植被图层时整幅用该类型（可改为4/5/7/12/13/18/21之一）

% 地理参考文件路径
geoRefFile = 'data/LOCAL_PATH_08/';

FPAR_MIN = 0.001; FPAR_MAX = 0.95;
W_MIN = 0.5; W_MAX = 1.0;
NODATA_FLOAT = single(-9999);
LAT_CONST_DEG = 31;         % 若无法从参考推断纬度，则使用该常数纬度（度）

% 你提供的查表（Value: NDVImax NDVImin SRmax SRmin Emax[gC/MJ]）
tbl = [
% val   NDVImax    NDVImin    SRmax      SRmin   Emax(gC/MJ)
   4    0.700000   0.023      5.666668   1.05    0.692
   5    0.639000   0.023      4.540166   1.05    0.429
   7    0.604000   0.023      4.050500   1.05    0.542
   12   0.604000   0.023      4.050500   1.05    0.542
   13   0.604000   0.023      4.050500   1.05    0.542
   18   0.604000   0.023      4.050500   1.05    0.542
   21   0.604000   0.023      4.050500   1.05    0.542
];

%% ========= 列表与参考网格 =========
ndviFiles = listMonthFiles(ndviDir);
tempFiles = listMonthFiles(tempDir);
precFiles = listMonthFiles(precDir);
solFiles  = listMonthFiles(solDir);

% 从指定的地理参考文件获取投影信息
fprintf('[Info] 从地理参考文件获取投影信息: %s\n', geoRefFile);
try
    [~, Rref] = geotiffread(geoRefFile);
    geoInfo = geotiffinfo(geoRefFile);
    fprintf('[Info] 成功读取地理参考信息\n');
    
    % 读取第一个NDVI文件获取数据尺寸，但使用参考文件的地理信息
    fprintf('[Info] 读取NDVI数据文件: %s\n', ndviFiles{1});
    [ndvi1, ~] = readRaster(ndviFiles{1});
    
    % 调整参考对象的RasterSize以匹配实际数据
    [H, W] = size(ndvi1);
    if isfield(Rref, 'RasterSize')
        Rref.RasterSize = [H, W];
    else
        Rref.RasterSize = [H, W];
    end
    
    % 调整世界坐标范围以匹配新的栅格尺寸
    if isfield(Rref, 'XWorldLimits') && isfield(Rref, 'YWorldLimits')
        % 计算像元大小
        if isfield(geoInfo, 'PixelScale') && length(geoInfo.PixelScale) >= 2
            pixel_width = geoInfo.PixelScale(1);
            pixel_height = geoInfo.PixelScale(2);
        else
            % 从原始范围估算像元大小
            orig_width = Rref.XWorldLimits(2) - Rref.XWorldLimits(1);
            orig_height = Rref.YWorldLimits(2) - Rref.YWorldLimits(1);
            pixel_width = orig_width / W;
            pixel_height = orig_height / H;
        end
        
        % 保持左上角坐标，调整右下角
        x_min = Rref.XWorldLimits(1);
        y_max = Rref.YWorldLimits(2);
        Rref.XWorldLimits = [x_min, x_min + W * pixel_width];
        Rref.YWorldLimits = [y_max - H * pixel_height, y_max];
    end
    
    fprintf('[Info] 调整后的栅格信息: 尺寸=[%d,%d], X范围=[%.3f,%.3f], Y范围=[%.3f,%.3f]\n', ...
        Rref.RasterSize(1), Rref.RasterSize(2), ...
        Rref.XWorldLimits(1), Rref.XWorldLimits(2), ...
        Rref.YWorldLimits(1), Rref.YWorldLimits(2));
        
catch ME
    warning('无法读取地理参考文件，回退到NDVI文件的参考信息: %s', ME.message);
    [ndvi1, Rref] = readRaster(ndviFiles{1});
    Rref = normalizeRasterRef(Rref, ndvi1);
    geoInfo = [];
end

fprintf('[Info] 使用调整后的地理参考作为基准\n');

%% ========= 读取并"对齐"四类数据到参考网格 =========
ndvi = readMonthlyStackAligned(ndviFiles, Rref, 'linear'); % NDVI 线性插值
temp = readMonthlyStackAligned(tempFiles, Rref, 'linear');
prec = readMonthlyStackAligned(precFiles, Rref, 'linear');
sol  = readMonthlyStackAligned(solFiles , Rref, 'linear');

% 清理异常值
ndvi = sanitize(ndvi); temp = sanitize(temp); prec = sanitize(prec); sol = sanitize(sol);

[H,W,~] = size(ndvi);

%% ========= 植被类型映射（如提供则重采样到参考网格；分类用邻近插值） =========
if ~isempty(vegCodeRasterPath)
    [vegSrc, Rv] = readRaster(vegCodeRasterPath);
    Rv = normalizeRasterRef(Rv, vegSrc);
    vegCode = resampleToRef(vegSrc, Rv, Rref, 'nearest');
    vegCode = round(vegCode);
else
    vegCode = vegCodeDefault * ones(H,W,'double');
end

% —— 参数：SRmin/SRmax/Emax（用于 NPP）——
[SRminMap, SRmaxMap, EmaxMap] = lookupParamsPerPixel(vegCode, tbl);
% —— 参数：NDVImin/NDVImax（用于 FVC）——
[NDVIminMap, NDVImaxMap] = lookupNDVIBoundsPerPixel(vegCode, tbl);

%% ========= FPAR（SR法，NDVI∈[-1,1]） =========
ndviC = max(min(ndvi, 0.999), -0.999); % 防除零
SR = (1 + ndviC) ./ (1 - ndviC);

spanSR = max(SRmaxMap - SRminMap, 1e-6);
FPAR = (SR - SRminMap) ./ spanSR;
FPAR = FPAR_MIN + FPAR .* (FPAR_MAX - FPAR_MIN);
FPAR(~isfinite(FPAR)) = 0;
FPAR = max(min(FPAR, FPAR_MAX), FPAR_MIN);
% NDVI<=0 或 NaN 置0（常见 CASA 处理）
FPAR = FPAR .* (ndvi > 0) .* isfinite(ndvi);

%% ========= PAR & APAR =========
PAR  = 0.5 .* sol;   % MJ/m2/month
APAR = PAR .* FPAR;  % MJ/m2

%% ========= 温度胁迫（Topt取NDVI最大月的当月温度） =========
[~, idx] = max(ndvi, [], 3, 'omitnan');
Topt = pickByIndex(temp, idx); % H×W
nanMask = isnan(Topt);
if any(nanMask,'all')
    tmpMean = mean(temp,3,'omitnan');
    Topt(nanMask) = tmpMean(nanMask);
end
[Te1, Te2] = temperatureStress(temp, Topt);

%% ========= 水分胁迫 W =========
try
    latGrid = latitudeGridFromRef(Rref);  % 直接用参考栅格求纬度
catch
    latGrid = LAT_CONST_DEG * ones(H,W,'double');
    warning('未能从参考推断纬度，改用常数纬度 %.2f°。', LAT_CONST_DEG);
end
PET = thornthwaitePET(temp, latGrid);     % mm
ET  = turcPikeET(prec, PET);              % mm
W   = 0.5 + 0.5 .* (ET ./ max(PET, 1e-6));
W   = min(max(W, W_MIN), W_MAX);

%% ========= Emax（gC/MJ） =========
EmaxStack = repmat(EmaxMap, 1,1,12);   % H×W×12

%% ========= NPP（月/年） =========
NPP_month = APAR .* EmaxStack .* Te1 .* Te2 .* W;   % gC/m2/month
NPP_month(~isfinite(NPP_month)) = NaN;
NPP_annual = nansum(NPP_month, 3);                  % gC/m2/year

%% ========= FVC（月/年） =========
spanNDVI = max(NDVImaxMap - NDVIminMap, 1e-6);
FVC = (ndvi - NDVIminMap) ./ spanNDVI;   % 0..1（未裁剪）
FVC(~isfinite(FVC)) = NaN;
FVC = min(max(FVC, 0), 1);               % 裁剪到[0,1]
FVC_annual = mean(FVC, 3, 'omitnan');    % 年度FVC = 12月平均（忽略NaN）

%% ========= 写结果 =========
if ~exist(outDir,'dir'), mkdir(outDir); end

% —— NPP —— 
for m = 1:12
    writeGeotiffSingle(fullfile(outDir, sprintf('NPP_month%02d.tif', m)), ...
        single(NPP_month(:,:,m)), Rref, NODATA_FLOAT);
end
writeGeotiffSingle(fullfile(outDir, 'NPP_annual.tif'), single(NPP_annual), Rref, NODATA_FLOAT);

% —— FVC —— 
for m = 1:12
    writeGeotiffSingle(fullfile(outDir, sprintf('FVC_month%02d.tif', m)), ...
        single(FVC(:,:,m)), Rref, NODATA_FLOAT);
end
writeGeotiffSingle(fullfile(outDir, 'FVC_annual.tif'), single(FVC_annual), Rref, NODATA_FLOAT);

fprintf('Done.\nNPP: %s -> %s; %s\nFVC: %s -> %s; %s\n', ...
    fullfile(outDir,'NPP_month01.tif'), fullfile(outDir,'NPP_month12.tif'), fullfile(outDir,'NPP_annual.tif'), ...
    fullfile(outDir,'FVC_month01.tif'), fullfile(outDir,'FVC_month12.tif'), fullfile(outDir,'FVC_annual.tif'));
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% 对齐与读写工具
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function R = normalizeRasterRef(R, A)
% 标准化参考对象，确保包含必要字段（针对R2024a优化）
    
    % 调试信息：显示所有可用字段
    fprintf('[Debug] 参考对象包含以下字段:\n');
    fields = fieldnames(R);
    for i = 1:length(fields)
        field_name = fields{i};
        field_value = R.(field_name);
        if isnumeric(field_value)
            if length(field_value) <= 10
                fprintf('  %s: %s\n', field_name, mat2str(field_value));
            else
                fprintf('  %s: [%dx%d numeric]\n', field_name, size(field_value,1), size(field_value,2));
            end
        else
            fprintf('  %s: %s\n', field_name, class(field_value));
        end
    end
    
    % 检查RasterSize字段
    if ~isfield(R, 'RasterSize')
        if isfield(R, 'Height') && isfield(R, 'Width')
            % 旧版本格式
            R.RasterSize = [R.Height, R.Width];
            fprintf('[Debug] 从Height/Width构建RasterSize: [%d, %d]\n', R.RasterSize(1), R.RasterSize(2));
        else
            % 从数据矩阵推断
            [h, w] = size(A);
            R.RasterSize = [h, w];
            fprintf('[Debug] 从数据矩阵推断RasterSize: [%d, %d]\n', R.RasterSize(1), R.RasterSize(2));
        end
    end
    
    % 检查地理参考信息
    has_world_limits = isfield(R, 'XWorldLimits') && isfield(R, 'YWorldLimits');
    has_world_matrix = isfield(R, 'WorldFileMatrix');
    
    fprintf('[Debug] 地理参考检查: XWorldLimits=%d, WorldFileMatrix=%d\n', has_world_limits, has_world_matrix);
    
    if ~has_world_limits && ~has_world_matrix
        % 尝试各种可能的字段来构建地理参考
        if isfield(R, 'BoundingBox')
            fprintf('[Debug] 使用BoundingBox构建地理参考\n');
            R.XWorldLimits = [R.BoundingBox(1,1), R.BoundingBox(2,1)];
            R.YWorldLimits = [R.BoundingBox(1,2), R.BoundingBox(2,2)];
            
        elseif isfield(R, 'Geotrans') && length(R.Geotrans) >= 6
            fprintf('[Debug] 使用Geotrans构建地理参考: %s\n', mat2str(R.Geotrans));
            x0 = R.Geotrans(1); dx = R.Geotrans(2); dxy = R.Geotrans(3);
            y0 = R.Geotrans(4); dyx = R.Geotrans(5); dy = R.Geotrans(6);
            
            % 计算栅格范围（像元边界）
            [H, W] = deal(R.RasterSize(1), R.RasterSize(2));
            
            % 左上角和右下角世界坐标
            x_min = x0; y_max = y0;
            x_max = x0 + W * dx + H * dxy;
            y_min = y0 + W * dyx + H * dy;
            
            R.XWorldLimits = [min(x_min, x_max), max(x_min, x_max)];
            R.YWorldLimits = [min(y_min, y_max), max(y_min, y_max)];
            
        elseif isfield(R, 'SpatialRef')
            fprintf('[Debug] 检测到SpatialRef对象\n');
            % R2024a可能使用SpatialRef对象
            spatialRef = R.SpatialRef;
            if hasfield_safe(spatialRef, 'XWorldLimits')
                R.XWorldLimits = spatialRef.XWorldLimits;
                R.YWorldLimits = spatialRef.YWorldLimits;
            else
                % 创建默认的地理参考（警告用户）
                warning('SpatialRef对象不包含XWorldLimits，使用默认地理参考');
                R.XWorldLimits = [0.5, R.RasterSize(2) + 0.5];
                R.YWorldLimits = [0.5, R.RasterSize(1) + 0.5];
            end
            
        else
            % 最后的回退方案：创建默认的像元坐标系
            fprintf('[Warning] 无法找到地理参考信息，创建默认像元坐标系\n');
            R.XWorldLimits = [0.5, R.RasterSize(2) + 0.5];
            R.YWorldLimits = [0.5, R.RasterSize(1) + 0.5];
            warning('输入文件缺少地理参考信息，使用默认像元坐标系。结果可能不准确。');
        end
    end
    
    fprintf('[Debug] 最终地理参考: X=[%.3f, %.3f], Y=[%.3f, %.3f]\n', ...
        R.XWorldLimits(1), R.XWorldLimits(2), R.YWorldLimits(1), R.YWorldLimits(2));
end

function tf = hasfield_safe(obj, field)
% 安全检查字段是否存在
    try
        tf = isfield(obj, field) || isprop(obj, field);
    catch
        tf = false;
    end
end

function stack = readMonthlyStackAligned(filelist, Rref, method)
% 读取一组（12个）tif，并重采样到参考网格 Rref
    if numel(filelist) ~= 12
        error('期望12个文件，实际为 %d。', numel(filelist));
    end
    
    [H,W] = deal(Rref.RasterSize(1), Rref.RasterSize(2));
    stack = nan(H,W,12);
    
    for m = 1:12
        [A, Rsrc] = readRaster(filelist{m});
        Rsrc = normalizeRasterRef(Rsrc, A);
        
        if isequalRef(Rsrc, Rref)
            % 同网格：直接放入
            stack(:,:,m) = double(A);
        else
            % 不同网格：重采样到参考
            stack(:,:,m) = resampleToRef(double(A), Rsrc, Rref, method);
        end
    end
end

function B = resampleToRef(A, Rsrc, Rdst, method)
% 将 A@Rsrc 重采样到 Rdst，method='linear'/'nearest'
% 利用 intrinsic/world 坐标变换 + interp2 实现
    if nargin < 4, method = 'linear'; end
    
    % 目标网格像元中心的内坐标
    [XI, YI] = meshgrid(1:Rdst.RasterSize(2), 1:Rdst.RasterSize(1));
    
    % 目标内坐标 -> 世界坐标
    [Xw, Yw] = intrinsicToWorld(Rdst, XI, YI);
    
    % 世界坐标 -> 源内坐标
    [Xs, Ys] = worldToIntrinsic(Rsrc, Xw, Yw);
    
    % 双线性/邻近插值（超出范围填NaN）
    switch lower(method)
        case 'nearest'
            B = interp2(double(A), Xs, Ys, 'nearest', NaN);
        otherwise
            B = interp2(double(A), Xs, Ys, 'linear',  NaN);
    end
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% 其他通用工具
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function C = sanitize(A)
% 将异常nodata转NaN：<= -1e35 或 >= 1e35 或 Inf
    C = double(A);
    C(~isfinite(C)) = NaN;
    C(C <= -1e35)   = NaN;
    C(C >=  1e35)   = NaN;
end

function files = listMonthFiles(folder)
% 列出并按月份顺序的12个tif；优先按文件名中的 1..12 数字排序，否则按名称
    S = dir(fullfile(folder, '*.tif'));
    if numel(S) ~= 12
        error('%s 需恰好包含12个GeoTIFF（找到%d）', folder, numel(S));
    end
    names = {S.name}';
    months = zeros(12,1);
    for i=1:12
        toks = regexp(names{i}, '(\d+)', 'tokens');
        month_i = NaN;
        if ~isempty(toks)
            nums = cellfun(@str2double, [toks{:}]);
            cand = nums(nums>=1 & nums<=12);
            if ~isempty(cand), month_i = cand(end); end
        end
        if isnan(month_i), month_i = i; end
        months(i) = month_i;
    end
    [~,ord] = sort(months);
    S = S(ord);
    files = fullfile({S.folder}', {S.name}');
end

function [A, R] = readRaster(path)
% 读取GeoTIFF（R2024a优化版本）
    try
        % R2024a默认使用readgeoraster
        [A, R] = readgeoraster(path);
    catch ME1
        % 如果readgeoraster失败，尝试geotiffread
        try
            [A, R] = geotiffread(path);
        catch ME2
            % 两个都失败，抛出更详细的错误信息
            error('无法读取文件 %s\nreadgeoraster错误: %s\ngeotiffread错误: %s', ...
                path, ME1.message, ME2.message);
        end
    end
end

function tf = isequalRef(R1,R2)
% 粗略判断参考一致（尺寸与范围）
    tf = isequal(R1.RasterSize, R2.RasterSize) && ...
         ( isequalSafe(R1, R2, 'WorldFileMatrix') || ...
           (isequalSafe(R1,R2,'XWorldLimits') && isequalSafe(R1,R2,'YWorldLimits')) );
end

function tf = isequalSafe(A,B,field)
    tf = isfield(A,field) && isfield(B,field) && isequal(A.(field),B.(field));
end

function [SRminMap, SRmaxMap, EmaxMap] = lookupParamsPerPixel(vegCode, tbl)
% 按像元vegCode查 SRmin/SRmax/Emax；未匹配则用表第一行兜底
    vals  = tbl(:,1);
    SRmax = tbl(:,4);
    SRmin = tbl(:,5);
    Emax  = tbl(:,6);
    [H,W] = size(vegCode);
    SRminMap = nan(H,W); SRmaxMap = nan(H,W); EmaxMap = nan(H,W);
    [tf,loc] = ismember(vegCode(:), vals);
    idx = min(max(loc,1),numel(vals));
    SRminMap(:) = SRmin(idx);
    SRmaxMap(:) = SRmax(idx);
    EmaxMap(:)  = Emax (idx);
    % 未匹配位置用第一行
    SRminMap(~tf) = SRmin(1);
    SRmaxMap(~tf) = SRmax(1);
    EmaxMap (~tf) = Emax(1);
end

function [NDVIminMap, NDVImaxMap] = lookupNDVIBoundsPerPixel(vegCode, tbl)
% 按像元vegCode查 NDVImin/NDVImax；未匹配则用表第一行兜底
    vals    = tbl(:,1);
    NDVImax = tbl(:,2);
    NDVImin = tbl(:,3);
    [H,W] = size(vegCode);
    NDVIminMap = nan(H,W); NDVImaxMap = nan(H,W);
    [tf,loc] = ismember(vegCode(:), vals);
    idx = min(max(loc,1),numel(vals));
    NDVIminMap(:) = NDVImin(idx);
    NDVImaxMap(:) = NDVImax(idx);
    % 未匹配位置用第一行
    NDVIminMap(~tf) = NDVImin(1);
    NDVImaxMap(~tf) = NDVImax(1);
end

function X = pickByIndex(stack, idx) % stack:H×W×12, idx:H×W（1..12）
    [H,W,~] = size(stack);
    X = nan(H,W);
    for i = 1:H
        for j = 1:W
            k = idx(i,j);
            if ~isnan(k) && k>=1 && k<=size(stack,3)
                X(i,j) = stack(i,j,k);
            end
        end
    end
end

function [Te1, Te2] = temperatureStress(T, Topt)
% T: H×W×12，Topt: H×W
    Topt3 = repmat(Topt, 1,1, size(T,3));
    Te1 = 0.8 + 0.02*Topt3 - 0.0005*(Topt3.^2);
    Te2 = (1.1814 ./ (1.0 + exp(0.2*((Topt3 - 10.0) - T)))) .* ...
          (1.0    ./ (1.0 + exp(0.3*((-Topt3 - 10.0) + T))));
    Te1 = min(max(Te1,0),1);
    Te2 = min(max(Te2,0),1);
end

function PET = thornthwaitePET(T, latDeg)
% Thornthwaite 月PET（mm）
% T: H×W×12 (°C), latDeg: H×W
    [H,W,~] = size(T);
    Ti = max(T, 0); % T<=0 记0
    I = sum((Ti/5).^1.514, 3);   % H×W
    I(I==0) = NaN;
    a = (6.75e-7).*I.^3 - (7.71e-5).*I.^2 + (1.792e-2).*I + 0.49239;
    days = [31 28 31 30 31 30 31 31 30 31 30 31];
    doym = [15 46 74 105 135 166 196 227 258 288 319 349];
    PET = zeros(H,W,12);
    for m = 1:12
        dl  = daylengthHours(latDeg, doym(m));  % H×W（小时）
        L   = dl / 12.0;
        N   = days(m)/30.0;
        term = ((10.*Ti(:,:,m)) ./ I).^a;
        term(~isfinite(term)) = 0;
        petm = 16.0 .* L .* N .* term;
        petm(T(:,:,m)<=0) = 0;
        petm(~isfinite(petm)) = 0;
        PET(:,:,m) = petm;
    end
end

function ET = turcPikeET(P, PET)
% Turc–Pike 近似：ET = P / sqrt(1 + (PET/P)^2)
    ratio = PET ./ max(P, 1e-6);
    ET = P ./ sqrt(1 + ratio.^2);
    ET(~isfinite(ET)) = 0;
end

function dl = daylengthHours(latDeg, doy)
% 计算给定日序doy的昼长（小时）
    delta = 23.44 * sind(360*(284 + doy)/365);
    phi = deg2rad(latDeg);
    dlt = deg2rad(delta);
    cosw = -tan(phi).*tan(dlt);
    cosw = max(min(cosw,1),-1);
    omega = acos(cosw);
    dl = 24/pi * omega;
end

function latGrid = latitudeGridFromRef(R)
% 从参考栅格估计纬度网格；若为地理参考直接取；否则尝试projinv
    isGeo = contains(class(R), 'geographic', 'IgnoreCase', true);
    [H,W] = deal(R.RasterSize(1), R.RasterSize(2));
    [XI, YI] = meshgrid( (1:W), (1:H) ); % intrinsic坐标
    
    if isGeo
        [lat, ~] = intrinsicToGeographic(R, XI, YI);
        latGrid = lat;
        return;
    else
        [x, y] = intrinsicToWorld(R, XI, YI);
        try
            info = georasterinfoTemp(R); % 简化：此处无法直接取EPSG
            if ~isempty(info.EPSG)
                crs = projcrs(info.EPSG);
                [lat, ~] = projinv(crs, x, y);
                latGrid = lat;
                return;
            else
                error('No EPSG');
            end
        catch
            error('无法从参考对象推断纬度（缺少投影信息或Mapping Toolbox）。');
        end
    end
end

function info = georasterinfoTemp(~)
% 简化：此处无法从R直接拿EPSG，留空，交由上层捕获并回退
    info.EPSG = [];
end

function writeGeotiffSingle(path, A, R, nodata)
% 写单波段GeoTIFF并附带投影信息和NoData标记
    global geoInfo; % 使用全局变量获取地理信息
    
    if ~isempty(geoInfo) && isfield(geoInfo, 'GeoTIFFTags') && isfield(geoInfo.GeoTIFFTags, 'GeoKeyDirectoryTag')
        % 使用参考文件的完整投影信息
        geotiffwrite(path, A, R, 'GeoKeyDirectoryTag', geoInfo.GeoTIFFTags.GeoKeyDirectoryTag);
        fprintf('[Info] 写入文件 %s (使用参考投影信息)\n', path);
    else
        % 回退到基本写入
        geotiffwrite(path, A, R);
        fprintf('[Info] 写入文件 %s (基本地理参考)\n', path);
    end
    
    % 写入NoData标记
    writeAuxXML(path, nodata);
end

function writeAuxXML(tifPath, nodata)
% 写 ESRI .aux.xml 声明NoData
    xmlPath = [tifPath, '.aux.xml'];
    fid = fopen(xmlPath, 'w');
    if fid<0, return; end
    fprintf(fid, '<PAMDataset><SRS></SRS><MDI key="NODATA_VALUES">%g</MDI></PAMDataset>', nodata);
    fclose(fid);
end
