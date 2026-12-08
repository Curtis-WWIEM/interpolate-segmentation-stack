# Binary TIFF Stack Interpolator

**Author:** Evan Troendle  
**Purpose:** Interpolate between consecutive binary image slices in a multi-page TIFF stack using signed distance transforms.

---

## Features
- Interpolates between consecutive binary slices in a TIFF stack.
- Saves interpolated slices as PNGs in a specified output folder.

---

## Installation
Clone or download the repository:

```bash
git clone https://github.com/Curtis-WWIEM/binary-tiff-stack-interpolator.git
```
Requires MATLAB with the Image Processing Toolbox™.

## Usage

 - Place your TIFF stack in the same folder or update the inputFile path.
 - Set parameters at the top of interpolate_stack.m:
```matlab
N = 19;                        % Number of interpolation steps between slices
inputFile = 'my_stack.tif';    % Input TIFF stack
outputFolder = 'stackout';     % Folder to save output PNGs
```
- Run the script in MATLAB:
```matlab
interpolate_stack()
```

## Citation

If this work facilitated your research, please cite:

**Martin P.J. Ryan, et al.**  
*"Ultrastructure-resolved flow modelling reveals local extremes and subcellular heterogeneity in wall shear stress across the retinal capillary endothelium"*  
DOI: TBD  

This interpolation tool was used as a preprocessing step to generate the 3D image stacks that made this research possible.
