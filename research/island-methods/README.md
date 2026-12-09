# Island ecosystem research methods archive

55 source scripts collected from the local methods folder. This is a historical working-code archive, not a validated software package or a claim of sole authorship. Numbered filenames avoid collisions between different folders; the table and MANIFEST.json retain the original relative names. All variants and exact duplicates are retained.

## Scope and use

Includes raster preprocessing and summaries, normalization, weighted indices, distances, Sen/Mann–Kendall trends, segmented/bent-cable regression, Geodetector, plotting and exploratory random-forest scripts. R, MATLAB, shell, and MATLAB snippets saved as .txt are preserved. Random-forest experiments are exploratory archival material; they should not be cited as methods used in the submitted island HAI/EQI manuscript.

Private absolute drive, NAS and HPC paths were replaced with data/LOCAL_PATH_NN/ placeholders. Configure inputs, outputs and dependencies before use. This replacement is per script and does not establish a working shared data layout. Original local files were not modified. No research data, Excel/CSV outputs, DOCX notes, ZIP bundles, executable R distribution, or bundled third-party package sources are included.

## Provenance and limitations

The original chatgpt folder and AI author annotations identify AI-assisted work. Sen/MK scripts were shared via Zengke and trend scripts via Hongkai Zhu; retain upstream attribution and verify reuse rights. Other scripts are not individually certified as solely authored by the repository owner. No blanket license is assigned to this mixed-source archive.

Only source inventory, path sanitization and upload checks were performed. R/MATLAB/shell scripts were not executed. Historical scripts include fixed years/weights, experimental variants, unresolved variable references, NoData assumptions, dimension-based raster resizing and study-specific filtering. Raster dimensions alone do not ensure CRS/grid alignment. Inspect Geodetector sample masks and discretization choices before interpreting q values; model importance and before/after classification do not establish causal drivers.

## File index

| Published file | Original relative file | Provenance |
|---|---|---|
| [method_01.m](method_01.m) | chatgpt/a30figuresandexcel_duoxiangshi.m | AI-assisted folder (original label: chatgpt) |
| [method_02.m](method_02.m) | chatgpt/a30figuresandexcel_xianxinghuigui.m | AI-assisted folder (original label: chatgpt) |
| [method_03.m](method_03.m) | chatgpt/figure1.m | AI-assisted folder (original label: chatgpt) |
| [method_04.m](method_04.m) | chatgpt/figure1_30figures.m | AI-assisted folder (original label: chatgpt) |
| [method_05.R](method_05.R) | chatgpt/计算excel中的折线图.R | AI-assisted folder (original label: chatgpt) |
| [method_06.R](method_06.R) | relitu.R | Historical research script; authorship not independently verified |
| [method_07.m](method_07.m) | sen+mk（曾珂师姐）/de.m | Shared via Zengke; preserve source author annotations; not claimed as sole-authored |
| [method_08.txt](method_08.txt) | sen+mk（曾珂师姐）/zk_MK+sen.txt | Shared via Zengke; preserve source author annotations; not claimed as sole-authored |
| [method_09.txt](method_09.txt) | sen+mk（曾珂师姐）/zk_MK.txt | Shared via Zengke; preserve source author annotations; not claimed as sole-authored |
| [method_10.txt](method_10.txt) | sen+mk（曾珂师姐）/zk_sen.txt | Shared via Zengke; preserve source author annotations; not claimed as sole-authored |
| [method_11.R](method_11.R) | 分段线性回归.R | Historical research script; authorship not independently verified |
| [method_12.R](method_12.R) | 分段线性回归/分段曲线回归-test.R | Historical research script; authorship not independently verified |
| [method_13.R](method_13.R) | 分段线性回归/分段曲线回归.R | Historical research script; authorship not independently verified |
| [method_14.R](method_14.R) | 分段线性回归/分段线性回归.R | Historical research script; authorship not independently verified |
| [method_15.R](method_15.R) | 地理探测器/dilitanceqi_islands_HAI-EQIguanxi.R | Historical research script; authorship not independently verified |
| [method_16.R](method_16.R) | 地理探测器/geodetector.R | Historical research script; authorship not independently verified |
| [method_17.R](method_17.R) | 地理探测器/geodetector8.14.R | Historical research script; authorship not independently verified |
| [method_18.R](method_18.R) | 地理探测器/geodetector8.24.R | Historical research script; authorship not independently verified |
| [method_19.m](method_19.m) | 地理探测器/lisanhua_yiguiyihua.m | Historical research script; authorship not independently verified |
| [method_20.m](method_20.m) | 地理探测器/matlab_split_210excel.m | Historical research script; authorship not independently verified |
| [method_21.R](method_21.R) | 地理探测器重新整理-最新/dilitanceqi_HAI-EQIguanxi1030.R | Historical research script; authorship not independently verified |
| [method_22.R](method_22.R) | 地理探测器重新整理-最新/dilitanceqi_HAI-EQIguanxi1103-advanced.R | Historical research script; authorship not independently verified |
| [method_23.m](method_23.m) | 地理探测器重新整理-最新/guiyihua.m | Historical research script; authorship not independently verified |
| [method_24.m](method_24.m) | 地理探测器重新整理-最新/lisanhua_yiguiyihuahou.m | Historical research script; authorship not independently verified |
| [method_25.m](method_25.m) | 地理探测器重新整理-最新/matlab_split_5csv.m | Historical research script; authorship not independently verified |
| [method_26.m](method_26.m) | 地理探测器重新整理-最新/nangui0.m | Historical research script; authorship not independently verified |
| [method_27.R](method_27.R) | 地理探测器重新整理-最新/relitu2.R | Historical research script; authorship not independently verified |
| [method_28.r](method_28.r) | 多元线性回归.r | Historical research script; authorship not independently verified |
| [method_29.m](method_29.m) | 批量hdf转tif/untitled.m | Historical research script; authorship not independently verified |
| [method_30.m](method_30.m) | 批量weighted sum/weightedsum.m | Historical research script; authorship not independently verified |
| [method_31.m](method_31.m) | 批量归一化tif/fanguiyihua.m | Historical research script; authorship not independently verified |
| [method_32.m](method_32.m) | 批量归一化tif/guiyihua.m | Historical research script; authorship not independently verified |
| [method_33.m](method_33.m) | 批量统计tif的最大值、最小值和均值并画图/stastics.m | Historical research script; authorship not independently verified |
| [method_34.m](method_34.m) | 批量统计tif的最大值、最小值和均值并画图/stastics2.m | Historical research script; authorship not independently verified |
| [method_35.m](method_35.m) | 求隔离度/gelidu.m | Historical research script; authorship not independently verified |
| [method_36.R](method_36.R) | 热力图/relitu.R | Historical research script; authorship not independently verified |
| [method_37.R](method_37.R) | 计算excel中的折线图.R | Historical research script; authorship not independently verified |
| [method_38.m](method_38.m) | 计算各栅格到市中心的距离m/shizhongxin.m | Historical research script; authorship not independently verified |
| [method_39.m](method_39.m) | 计算各栅格到市中心的距离m/shizhongxin2.m | Historical research script; authorship not independently verified |
| [method_40.sh](method_40.sh) | 计算各栅格到市中心的距离m/shizhongxin2.sh | Historical research script; authorship not independently verified |
| [method_41.sh](method_41.sh) | 计算各栅格到市中心的距离m/shizhongxinsh.sh | Historical research script; authorship not independently verified |
| [method_42.R](method_42.R) | 过程趋势（朱泓恺师兄）/HAI和EQI的.R | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_43.R](method_43.R) | 过程趋势（朱泓恺师兄）/HAI和EQI的2.R | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_44.r](method_44.r) | 过程趋势（朱泓恺师兄）/bent_cable_sml-csv.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_45.r](method_45.r) | 过程趋势（朱泓恺师兄）/bent_cable_sml.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_46.r](method_46.r) | 过程趋势（朱泓恺师兄）/bent_cable_v1.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_47.r](method_47.r) | 过程趋势（朱泓恺师兄）/bent_cable_v1_new_.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_48.r](method_48.r) | 过程趋势（朱泓恺师兄）/bent_cable_v1_new_linux.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_49.r](method_49.r) | 过程趋势（朱泓恺师兄）/test_bent_cable_v1_new_linux.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_50.r](method_50.r) | 过程趋势（朱泓恺师兄）/test_bent_cable_v1_new_linux最终用这个.r | Shared via Hongkai Zhu; not claimed as sole-authored |
| [method_51.m](method_51.m) | 随机森林/matlab_split_210excel.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [method_52.m](method_52.m) | 随机森林/matlab_split_42excel.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [method_53.m](method_53.m) | 随机森林/new0708.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [method_54.m](method_54.m) | 随机森林/suijisenlin.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [method_55.m](method_55.m) | 随机森林/suijisenlinyinian.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
