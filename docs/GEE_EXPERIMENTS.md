# Earth Engine island-classification experiments

These are exploratory 2025 land-cover experiments using Landsat 8/9 Collection 2 Level 2 observations. They are distinct from both the published YRD vegetation dataset and the historical Zhoushan HAI/EQI manuscript. Do not attribute the random-forest experiment to that manuscript.

## Setup

Use a Google Earth Engine account with access to the public Landsat collections. Copy one script into the Code Editor and replace all `projects/YOUR_PROJECT/assets/...` identifiers with your own assets. Inspect parameters, geometry, class definitions, export size and validation design before running. The repository does not provision assets or run exports automatically.

### `island_rf_baseline.js`

- `island_boundaries`: polygon FeatureCollection; the original experiment expected 251 records, but users must check their own geometry.
- `training_labels`: single-band integer reference image, aligned with the class codes in the script; zero is masked.
- The training rectangle is in Shanghai. Labels are auxiliary reference labels, not field truth. The holdout is a deterministic spatial-block split of that source region.
- Features: six surface-reflectance bands, NDVI, MNDWI, NDBI and BSI. QA_PIXEL/QA_RADSAT masks and Collection 2 scaling are explicit.
- Exports: classified GeoTIFF tiles, observation counts, sample points, reference-label agreement and island coverage diagnostics. A source-region holdout does not measure transfer accuracy on target islands.

### `island_label_transfer.js`

- `island_boundaries`: polygon FeatureCollection.
- `reference_sample_points`: point FeatureCollection containing `class`, `fold`, and `island_id` fields. Fold zero is held out. The experiment is intended to use island-level folds; users must independently verify that islands are not shared across folds.
- Annual and quarterly Landsat composites feed an RF transfer baseline.
- Reference labels derive from an existing mapped product. Holdout label agreement is not independently observed ground accuracy or area-weighted accuracy. Missing or scarce classes require additional reference data.
- RF votes are not calibrated accuracy probabilities. Exported predictions are not a mosaic retaining original reference-product pixels.

## Verification status

Scripts were reviewed and private identifiers removed locally. No Earth Engine run, export completion, independent validation or target accuracy was verified during publication of this repository. The original private assets and research outputs are excluded.
