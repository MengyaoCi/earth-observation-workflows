# Island spatial analysis

The historical R script investigates associations between a discretized response and environmental or human-activity factors. It reads CSV files, computes single-factor q statistics and paired-factor interactions, and exports CSV/XLSX summaries.

## Historical-script setup

Requires R plus `dplyr` and `openxlsx`. Set `ISLAND_INPUT_DIR` to a directory containing compatible CSV files. Edit `y_col`, `x_cols`, and `min_per_level` to match your input schema, then run:

```bash
Rscript research/r/island_geodetector_legacy.R
```

Input predictors must represent pre-discretized strata; the script does not select scientifically justified discretization thresholds. Outputs go to `results_weaken_fix` below the input directory. No real research inputs are distributed. The script has not been executed in this packaging environment.

## Why this is marked legacy

Complete-case selection initially uses both predictors, but subsequent sparse-stratum filtering can leave different samples for the single and joint q values. A smaller joint q can therefore reflect changed observations rather than an interpretable weakening interaction. The historical interaction labels and epsilon rule should not be used as validated scientific evidence. Its ANOVA F-test is not a spatially calibrated significance test or a validated substitute for the geographical-detector significance procedure. Very small retained samples can also leave incomplete return fields.

The Python example instead filters sparse *joint* strata first, then computes all q values on that same retained set. It reports numerical values without assigning historical interaction categories. This is a separate, AI-assisted educational implementation, not a retroactive change to the research results.

For any substantive analysis, justify discretization, examine sample retention and sensitivity, and address spatial dependence and independent validation. Neither implementation establishes causality.
