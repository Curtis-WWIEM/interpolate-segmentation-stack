

# Interpolate Segmentation Stack

**Author:** Evan Troendle

Interpolate between consecutive 2D segmentation images to generate intermediate sections for 3D image stacks. The script uses linear interpolation of Euclidean signed distance fields (SDFs) to produce intermediate transitions between binary masks.

## Features

- Interpolates between consecutive segmentation images using signed distance fields.
- Supports selecting individual material labels or combining multiple labels.
- Optional cropping to a specified region of interest.
- Retains the original sections alongside the interpolated sections.
- Saves the resulting stack as sequentially numbered PNG images.

## Installation

Clone or download the repository:

```bash
git clone https://github.com/Curtis-WWIEM/iterpolate-segmentation-stack.git
```

Requires MATLAB with the Image Processing Toolbox.

## Usage

1. Place the input segmentation images in the `src` directory.
2. Open `interpolate_stack.m` and configure the parameters at the top of the file:

```matlab
input_dir = 'src';
output_dir = 'dst';

input_prefix = 'endo_interior';
output_prefix = 'endo_interp_';

slice_start = 49;
slice_end = 278;

n_intermediate = 4;

material_indices = [];  % [] = all non-zero labels; e.g. [1 2] = materials 1 and 2

crop_rectangle = [1231 1943 1852 2502];  % Set to [] to disable cropping
```

3. Run the function in MATLAB:

```matlab
interpolate_stack()
```

The script processes the input sections, generates the specified number of intermediate images between consecutive sections, and saves the resulting stack in the output directory.

## Citation

If this work facilitated your research, please cite:

**Martin P. J. Ryan et al.**  
*Ultrastructure-resolved flow modelling reveals local extremes and subcellular heterogeneity in wall shear stress across the retinal capillary endothelium.*

DOI: To be added.

This tool was used as a preprocessing step to generate the 3D image stacks for this research.
