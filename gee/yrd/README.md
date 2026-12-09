# Yangtze River Delta Landsat vegetation workflows

Nine Google Earth Engine research scripts for NDVI, EVI and kNDVI annual maxima and peak day of year (DOY). Mengyao Ci adapted these workflows for the YRD vegetation dataset; upstream method attribution to Yang Chen and the cited reconstruction paper remains in the source headers. These are adapted research workflows, not wholly original implementations of every algorithm.

## Version and coverage

All scripts are configured for 1984–2025. The associated published dataset covers 1984–2023: https://doi.org/10.57760/sciencedb.j00001.01149 . Extending a year parameter does not establish a validated 2024–2025 dataset or reproduce the published release. Historical filenames are retained apart from the updated year range.

## Script groups

- `*max*线性插值*`: gap filling with a 30-day interpolation window, followed by degree-3, 7-observation SG smoothing and annual maximum extraction.
- `*max*无线性插值*` (excluding `maxtime`): annual maxima without interpolation or SG smoothing.
- `*maxtime*`: DOY at the maximum of the unsmoothed observation-date composite sequence. The `_sg` variable name does not indicate actual smoothing.

NDVI/EVI/kNDVI values are scaled by 10,000; DOY outputs are integer day-of-year values. Exports target Google Drive at 30 m over the rectangular study extent defined in each script. No data or private Earth Engine assets are bundled.

## Review status and known limitations

Static source review only; these scripts were not executed or scientifically validated in this review. Only year declarations and filename ranges were standardized.

- Some 2012 branches omit `masksr`, so scaling and quality masking are inconsistent with other years.
- Peak-day scripts assign composite timestamps to the preceding day, shifting derived DOY by one day.
- Interpolation scripts operate on observation dates; comments claiming a fixed 8-day grid do not describe the current implementation. SG uses observation positions rather than elapsed-time spacing.
- Missing values are filled with zero before smoothing in the interpolation versions; users should assess the resulting bias and insufficient-observation cases.
- Cloud-cover and QA_RADSAT comments contain historical inaccuracies. QA_RADSAT is used for saturation masking, not water removal.
- Filenames mentioning SG in non-interpolation and peak-day variants are historical labels, not evidence that SG is applied.

Inspect and resolve these limitations before quantitative reuse. Preserve original attribution; public availability does not by itself grant rights to upstream code.
