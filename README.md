# ScoresExplorer

Interactive MATLAB GUI for exploring 2D score space and extracting ROI-specific spectra from a matrix.

## Repository

The source code is available on the [Scores Explorer GitHub repository](https://github.com/asicreconesa/Scores-Explorer).

## Version History

- **v1.1.0** - Same functionality as v1.0.0; added the GitHub repository link.
- **v1.0.0** - Initial release.

## What This Tool Does

`ScoresExplorer` helps you inspect high-dimensional matrices where rows are samples (or pixels) and columns are variables (for example, spectral channels).

The GUI:
- Lists numeric 2D matrices from the MATLAB base workspace.
- Computes and displays a score scatter (`score1` vs `score2`) using PCA when available, with SVD fallback.
- Lets you draw up to three freehand ROIs (ROI1, ROI2, ROI3) on the score plot.
- Plots spectra (`X(idx,:)`) for each ROI in dedicated right-side panels.
- Saves per-ROI indices and selected spectra back to base workspace with user-defined variable names.

## Requirements

- MATLAB release with App Designer UI components (`uifigure`, `uiaxes`, `uigridlayout`, `uidropdown`, `uibutton`).
- No external toolbox is strictly required for scoring:
  - If `pca` is available, it is used.
  - Otherwise, the code automatically falls back to `svd`.

## Input Data Requirements

- Input must be a numeric **2D matrix** in base workspace.
- `size(X,1) >= 2` and `size(X,2) >= 1`.
- Data must be finite (no `NaN` or `Inf`).

## Quick Start

1. Place `src/ScoresExplorer.m` on the MATLAB path, or set current folder to `src`.
2. Prepare a matrix in base workspace (for example `X`).
3. Run:

```matlab
ScoresExplorer
```

4. Select your matrix from the dropdown.
5. Click `ROI1`, `ROI2`, or `ROI3`, then draw a freehand region on the scatter.
6. Review corresponding spectra on the right panels.
7. Click `Save ROI` to export selected row indices and spectra matrix.

## Example Usage

See [`examples/example_usage.m`](examples/example_usage.m) for a reproducible synthetic dataset and launch flow.

## Package Contents

- `src/ScoresExplorer.m` - main GUI function.
- `examples/example_usage.m` - demo script creating synthetic data and launching the GUI.
- `README.md` - usage and requirements.
- `LICENSE` - open-source license (MIT).


