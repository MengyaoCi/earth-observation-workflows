# Earth Observation Workflows
**Mengyao Ci · Remote sensing and environmental spatial analysis**

Selected code for examining satellite-derived environmental patterns and preparing spatial analyses. The repository brings research scripts together with a compact, reproducible Python example; it is not a publication reproduction package.

## Start here

| Component | What to inspect | Status |
|---|---|---|
| [Earth Engine island experiments](gee/) | Landsat 8/9 preprocessing, spectral features, random-forest classification, spatial holdouts, observation coverage | Exploratory; requires your own assets; no verified accuracy claim |
| [Island ecological-quality analysis](docs/ISLAND_ANALYSIS.md) | Historical R factor/interaction workflow and its sample-filtering limitations | Research script; no raw data or manuscript results included |
| [Python spatial-heterogeneity example](examples/demo.py) | Common-sample q statistics, seeded synthetic data, permutation demonstration | Runnable without third-party packages; tested |
| [MATLAB array normalization](matlab/normalize_values.m) | Missing values and constant arrays | Small AI-assisted utility; MATLAB execution not verified |

## Quickstart: reproducible Python example

Python 3.10 or newer. Run from the repository root:

```bash
python examples/demo.py
python -m unittest discover -s tests -v
```

The example writes `outputs/demo_results.json` and reports retained sample size, single-factor and joint q statistics, and a permutation p-value. **All example observations are synthetic.** No downloads, account credentials, or private datasets are needed.

## Earth Engine experiments

Read [setup, required asset fields, and validation scope](docs/GEE_EXPERIMENTS.md) before copying a script into the Earth Engine Code Editor. Replace the `YOUR_PROJECT` asset placeholders. These experiments are separate from the published Yangtze River Delta vegetation-index dataset.

## Research context

My research interests connect vegetation dynamics and ecosystem productivity with land-use change and human–environment interactions. A related collaborative output is the [30-m Yangtze River Delta NDVI/EVI/kNDVI dataset, 1984–2023](https://doi.org/10.57760/sciencedb.j00001.01149). Its full production pipeline is not included here.

## Scientific interpretation

- q measures stratified heterogeneity, not causation. Predictors must already be categorical.
- The Python interaction example evaluates all q values on one retained sample. It deliberately differs from the historical R workflow; see the analysis note.
- The permutation example assumes exchangeability. Spatially dependent observations require an appropriate spatial null model.
- Agreement with mapped reference labels is not independently validated ground-truth accuracy. Random-forest votes are not calibrated probabilities.

## Contributions and provenance

Research scripts are shared as selected project code with Mengyao Ci's permission. This does not assert sole authorship of every line or invention of the methods. Public packaging, documentation, and the standalone Python example were prepared with AI assistance. The example is not historical independently authored research code. See [provenance](docs/PROVENANCE.md) and the [source manifest](docs/SOURCE_MANIFEST.json).

Private data, original asset identifiers, local filesystem inventories, CVs, transcripts, and contact lists are excluded. No repository-wide open-source license has been assigned; public visibility alone is not a license to redistribute third-party material.
