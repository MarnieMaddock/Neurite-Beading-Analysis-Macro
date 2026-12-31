# Neurite Beading / Varicosity Analysis for Fiji

[![DOI](https://zenodo.org/badge/github/1293232266.svg)](https://doi.org/10.5281/zenodo.25820834)

A semi-automated Fiji/ImageJ macro for quantifying neurite beads/varicosities and mitochondrial occupancy from fluorescence microscopy images.

The workflow standardises manual neurite annotation while automating varicosity morphology measurements and mitochondrial quantification.

![Neurite beading analysis workflow](beading%20methods.svg)
---

## Features

- Manual neurite tracing
- Manual annotation of neurite varicosities using elliptical ROIs
- Automated neurite length measurement
- Mean neurite width measurement (average of three measurements)
- Automated varicosity morphology measurements
  - Area
  - Feret diameter
  - Major axis
  - Minor axis
  - Angle
- Relative swelling calculation
- Automated mitochondrial segmentation using the 3D Adaptive Threshold plugin
- Quantification of:
  - Mean mitochondrial mask intensity
  - Mitochondrial area fraction within each varicosity
  - Estimated mitochondrial area within each varicosity
  - Mito-positive classification
- Export of per-varicosity CSV results
- Export of quality control overlay images

---

## Workflow

1. Open a folder containing multichannel TIFF images.
2. Assign image channels (Nuclei, Mitochondria, Cell membrane, and Transmitted Light).
3. Select the Z-slices to analyse if present.
4. Set mitochondrial segmentation parameters.
5. Trace each neurite manually.
6. Measure neurite shaft width at three locations (do not measure at regions that have a neurite bead).
7. Draw elliptical ROIs around each bead.
8. Review the generated mitochondrial mask.
9. The macro automatically measures each varicosity and exports the results.

---

## Input Images

The default workflow assumes four image channels:

| Channel | Contents |
|---------|----------|
| C1 | Nuclei |
| C2 | Mitochondria |
| C3 | Cell membrane |
| C4 | Transmitted light |

Channel assignments can be modified within the macro if required.

---

## Output

The macro creates the following output folders:

```
ROIs/
CSV_results/
```

### CSV Output

One row is generated for each analysed varicosity containing:

- Image
- Slice
- Neurite ID
- Neurite length (µm)
- Mean neurite shaft width (µm)
- Varicosity ID
- Varicosity area (µm²)
- Feret diameter (µm)
- Major axis (µm)
- Minor axis (µm)
- Angle
- Relative swelling
- Mean mitochondrial mask intensity
- Mitochondrial area fraction (%)
- Estimated mitochondrial area within the varicosity (µm²)
- Mito-positive classification

### Overlay Images

Flattened TIFF images showing:

- traced neurites
- shaft width measurements
- analysed beads

These provide a permanent quality control record of each analysed image.

---

## Relative Swelling

Relative swelling is calculated as:

```
Relative swelling = Bead minor axis / Mean neurite width
```

where the neurite width is the average of three user-defined measurements taken from non-bead regions of the neurite.

---

## Software Requirements

This workflow was developed and tested using:

- Fiji/ImageJ 1.54p
- Java 8 (1.8.0_322, 64-bit)
- 3D Adaptive Threshold plugin

### Important

The 3D Adaptive Threshold plugin currently requires Java 8 and may not function correctly with newer Fiji releases bundled with Java 21 or later.

If the macro reports errors related to the **3D Threshold** command, use Fiji 1.54p running Java 8 (FIJI Stable Release).

---

## Installing the 3D Adaptive Threshold Plugin

Download the plugin from:

https://imagej.net/plugins/3d-adaptive-threshold

Copy the plugin into the Fiji `plugins` directory and restart Fiji.

---

## Customising Thresholding

The mitochondrial segmentation step is modular.

Users who wish to use a different segmentation method can replace the `apply3DThreshold()` function with any preferred thresholding workflow (for example Otsu).

setAutoThreshold("Otsu dark");
run("Convert to Mask");
---

## Citation

Image analysis was performed using a custom Fiji/ImageJ macro (Maddock, 2026), with source code and documentation available on GitHub and the archived software available through Zenodo https://doi.org/10.5281/zenodo.25820834

## License

MIT License
