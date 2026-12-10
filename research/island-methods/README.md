# Island ecosystem research methods archive

55 source scripts collected from the local methods folder. This is a historical working-code archive, not a validated software package or a claim of sole authorship. Descriptive filenames identify script purposes and distinguish historical variants; the manifest retains previous numbered names. Personal-name directory labels are omitted from the index. All variants and exact duplicates are retained.

## Scope and use

Includes raster preprocessing and summaries, normalization, weighted indices, distances, Sen/Mann–Kendall trends, segmented/bent-cable regression, Geodetector, plotting and exploratory random-forest scripts. R, MATLAB, shell, and MATLAB snippets saved as .txt are preserved. Random-forest experiments are exploratory archival material; they should not be cited as methods used in the submitted island HAI/EQI manuscript.

Private absolute drive, NAS and HPC paths were replaced with data/LOCAL_PATH_NN/ placeholders. Configure inputs, outputs and dependencies before use. This replacement is per script and does not establish a working shared data layout. Original local files were not modified. No research data, Excel/CSV outputs, DOCX notes, ZIP bundles, executable R distribution, or bundled third-party package sources are included.

## Provenance and limitations

The original chatgpt folder and AI author annotations identify AI-assisted work. Sen/MK and trend scripts include shared-source material; retain upstream attribution and verify reuse rights. Other scripts are not individually certified as solely authored by the repository owner. No blanket license is assigned to this mixed-source archive.

Only source inventory, path sanitization and upload checks were performed. R/MATLAB/shell scripts were not executed. Historical scripts include fixed years/weights, experimental variants, unresolved variable references, NoData assumptions, dimension-based raster resizing and study-specific filtering. Raster dimensions alone do not ensure CRS/grid alignment. Inspect Geodetector sample masks and discretization choices before interpreting q values; model importance and before/after classification do not establish causal drivers.

## File index

| Published file | Original relative file | Provenance |
|---|---|---|
| [evi_quadratic_trends_30_islands.m](evi_quadratic_trends_30_islands.m) | chatgpt/a30figuresandexcel_duoxiangshi.m | AI-assisted folder (original label: chatgpt) |
| [evi_linear_trends_30_islands.m](evi_linear_trends_30_islands.m) | chatgpt/a30figuresandexcel_xianxinghuigui.m | AI-assisted folder (original label: chatgpt) |
| [evi_linear_trend_single_series.m](evi_linear_trend_single_series.m) | chatgpt/figure1.m | AI-assisted folder (original label: chatgpt) |
| [evi_linear_trends_letter_named_islands.m](evi_linear_trends_letter_named_islands.m) | chatgpt/figure1_30figures.m | AI-assisted folder (original label: chatgpt) |
| [plot_island_regression_bars_ai_copy.R](plot_island_regression_bars_ai_copy.R) | chatgpt/计算excel中的折线图.R | AI-assisted folder (original label: chatgpt) |
| [plot_geodetector_two_period_interactions.R](plot_geodetector_two_period_interactions.R) | relitu.R | Historical research script; authorship not independently verified |
| [casa_monthly_annual_npp_fvc.m](casa_monthly_annual_npp_fvc.m) | sen+mk/de.m | Shared source; preserve source author annotations; not claimed as sole-authored |
| [mask_sen_trend_by_mann_kendall_significance.txt](mask_sen_trend_by_mann_kendall_significance.txt) | sen+mk/zk_MK+sen.txt | Shared source; preserve source author annotations; not claimed as sole-authored |
| [mann_kendall_raster_significance.txt](mann_kendall_raster_significance.txt) | sen+mk/zk_MK.txt | Shared source; preserve source author annotations; not claimed as sole-authored |
| [sen_slope_raster_trend.txt](sen_slope_raster_trend.txt) | sen+mk/zk_sen.txt | Shared source; preserve source author annotations; not claimed as sole-authored |
| [segmented_lst_evi_regression_example.R](segmented_lst_evi_regression_example.R) | 分段线性回归.R | Historical research script; authorship not independently verified |
| [piecewise_hai_eqi_curves_continuity_test.R](piecewise_hai_eqi_curves_continuity_test.R) | 分段线性回归/分段曲线回归-test.R | Historical research script; authorship not independently verified |
| [piecewise_hai_eqi_quadratic_curves.R](piecewise_hai_eqi_quadratic_curves.R) | 分段线性回归/分段曲线回归.R | Historical research script; authorship not independently verified |
| [piecewise_hai_eqi_linear_regression.R](piecewise_hai_eqi_linear_regression.R) | 分段线性回归/分段线性回归.R | Historical research script; authorship not independently verified |
| [geodetector_per_island_csv.R](geodetector_per_island_csv.R) | 地理探测器/dilitanceqi_islands_HAI-EQIguanxi.R | Historical research script; authorship not independently verified |
| [geodetector_annual_analysis_legacy.R](geodetector_annual_analysis_legacy.R) | 地理探测器/geodetector.R | Historical research script; authorship not independently verified |
| [geodetector_annual_analysis_aug14.R](geodetector_annual_analysis_aug14.R) | 地理探测器/geodetector8.14.R | Historical research script; authorship not independently verified |
| [geodetector_single_year_analysis_aug24.R](geodetector_single_year_analysis_aug24.R) | 地理探测器/geodetector8.24.R | Historical research script; authorship not independently verified |
| [discretize_normalized_predictors_csv.m](discretize_normalized_predictors_csv.m) | 地理探测器/lisanhua_yiguiyihua.m | Historical research script; authorship not independently verified |
| [raster_predictors_to_csv_2000.m](raster_predictors_to_csv_2000.m) | 地理探测器/matlab_split_210excel.m | Historical research script; authorship not independently verified |
| [geodetector_pooled_csv_oct30.R](geodetector_pooled_csv_oct30.R) | 地理探测器重新整理-最新/dilitanceqi_HAI-EQIguanxi1030.R | Historical research script; authorship not independently verified |
| [geodetector_common_sample_interactions_nov03.R](geodetector_common_sample_interactions_nov03.R) | 地理探测器重新整理-最新/dilitanceqi_HAI-EQIguanxi1103-advanced.R | Historical research script; authorship not independently verified |
| [normalize_rasters_geodetector_inputs.m](normalize_rasters_geodetector_inputs.m) | 地理探测器重新整理-最新/guiyihua.m | Historical research script; authorship not independently verified |
| [discretize_normalized_predictors_with_area.m](discretize_normalized_predictors_with_area.m) | 地理探测器重新整理-最新/lisanhua_yiguiyihuahou.m | Historical research script; authorship not independently verified |
| [raster_stack_to_five_csv_parts.m](raster_stack_to_five_csv_parts.m) | 地理探测器重新整理-最新/matlab_split_5csv.m | Historical research script; authorship not independently verified |
| [replace_csv_nan_with_zero.m](replace_csv_nan_with_zero.m) | 地理探测器重新整理-最新/nangui0.m | Historical research script; authorship not independently verified |
| [plot_geodetector_two_period_interactions_archive_copy.R](plot_geodetector_two_period_interactions_archive_copy.R) | 地理探测器重新整理-最新/relitu2.R | Historical research script; authorship not independently verified |
| [gpp_climate_multivariate_regression.r](gpp_climate_multivariate_regression.r) | 多元线性回归.r | Historical research script; authorship not independently verified |
| [batch_hdf_to_geotiff.m](batch_hdf_to_geotiff.m) | 批量hdf转tif/untitled.m | Historical research script; authorship not independently verified |
| [weighted_sum_human_activity_index.m](weighted_sum_human_activity_index.m) | 批量weighted sum/weightedsum.m | Historical research script; authorship not independently verified |
| [inverse_minmax_normalize_rasters.m](inverse_minmax_normalize_rasters.m) | 批量归一化tif/fanguiyihua.m | Historical research script; authorship not independently verified |
| [minmax_normalize_rasters.m](minmax_normalize_rasters.m) | 批量归一化tif/guiyihua.m | Historical research script; authorship not independently verified |
| [raster_summary_statistics_and_trends.m](raster_summary_statistics_and_trends.m) | 批量统计tif的最大值、最小值和均值并画图/stastics.m | Historical research script; authorship not independently verified |
| [count_raster_grid_cells.m](count_raster_grid_cells.m) | 批量统计tif的最大值、最小值和均值并画图/stastics2.m | Historical research script; authorship not independently verified |
| [island_mainland_nearest_distance.m](island_mainland_nearest_distance.m) | 求隔离度/gelidu.m | Historical research script; authorship not independently verified |
| [geodetector_analysis_and_heatmaps.R](geodetector_analysis_and_heatmaps.R) | 热力图/relitu.R | Historical research script; authorship not independently verified |
| [plot_island_regression_bars.R](plot_island_regression_bars.R) | 计算excel中的折线图.R | Historical research script; authorship not independently verified |
| [raster_distance_to_centers_legacy.m](raster_distance_to_centers_legacy.m) | 计算各栅格到市中心的距离m/shizhongxin.m | Historical research script; authorship not independently verified |
| [raster_distance_to_centers.m](raster_distance_to_centers.m) | 计算各栅格到市中心的距离m/shizhongxin2.m | Historical research script; authorship not independently verified |
| [submit_raster_distance_job.sh](submit_raster_distance_job.sh) | 计算各栅格到市中心的距离m/shizhongxin2.sh | Historical research script; authorship not independently verified |
| [submit_raster_distance_legacy_job.sh](submit_raster_distance_legacy_job.sh) | 计算各栅格到市中心的距离m/shizhongxinsh.sh | Historical research script; authorship not independently verified |
| [bent_cable_hai_annual_raster_means.R](bent_cable_hai_annual_raster_means.R) | 过程趋势/HAI和EQI的.R | Shared source; not claimed as sole-authored |
| [bent_cable_excel_series.R](bent_cable_excel_series.R) | 过程趋势/HAI和EQI的2.R | Shared source; not claimed as sole-authored |
| [bent_cable_hai_means_csv_export.r](bent_cable_hai_means_csv_export.r) | 过程趋势/bent_cable_sml-csv.r | Shared source; not claimed as sole-authored |
| [bent_cable_eqi_means.r](bent_cable_eqi_means.r) | 过程趋势/bent_cable_sml.r | Shared source; not claimed as sole-authored |
| [bent_cable_raster_classification_legacy.r](bent_cable_raster_classification_legacy.r) | 过程趋势/bent_cable_v1.r | Shared source; not claimed as sole-authored |
| [bent_cable_raster_classification_updated.r](bent_cable_raster_classification_updated.r) | 过程趋势/bent_cable_v1_new_.r | Shared source; not claimed as sole-authored |
| [bent_cable_raster_classification_linux.r](bent_cable_raster_classification_linux.r) | 过程趋势/bent_cable_v1_new_linux.r | Shared source; not claimed as sole-authored |
| [bent_cable_raster_classification_linux_test.r](bent_cable_raster_classification_linux_test.r) | 过程趋势/test_bent_cable_v1_new_linux.r | Shared source; not claimed as sole-authored |
| [bent_cable_raster_classification_linux_selected_copy.r](bent_cable_raster_classification_linux_selected_copy.r) | 过程趋势/test_bent_cable_v1_new_linux最终用这个.r | Shared source; not claimed as sole-authored |
| [raster_predictors_to_csv_2000_2020.m](raster_predictors_to_csv_2000_2020.m) | 随机森林/matlab_split_210excel.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [raster_predictors_to_csv_keep_missing.m](raster_predictors_to_csv_keep_missing.m) | 随机森林/matlab_split_42excel.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [random_forest_before_after_classifier.m](random_forest_before_after_classifier.m) | 随机森林/new0708.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [random_forest_hai_single_predictor_simulation.m](random_forest_hai_single_predictor_simulation.m) | 随机森林/suijisenlin.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
| [random_forest_eqi_single_year_simulation.m](random_forest_eqi_single_year_simulation.m) | 随机森林/suijisenlinyinian.m | Historical research script; authorship not independently verified; exploratory archive, not evidence of methods used in the submitted island manuscript |
