# Fiji microfluidic droplet detection and analysis

### The macro:
- Detects droplets using Huang2 thresholding
- Filters droplets based on size and circularity
- Allows manual quality control: Deletion of false positive and manual addition of droplets not automatically added with multipoint tool
- Saves ROI files for automatically detected droplets
- Exports droplet measurements for automatically detected droplets
- Creates labelled and non-labelled overlay images for automatically detected droplets

### Requirements
- Fiji/ImageJ
- Bio-Formats plugin
- ND2 image files of droplets

### Workflow
- Place image files in a folder.
- Open Fiji.
- Run Countdroplets_from_folder.ijm.
- Select image folder.
- Verify detected droplets manually.
- Export droplet counts and size measurements.

### Outputs:
- droplets.csv
- summary.csv
- ROI zip files
- labelled PNG images
- non-labelled PNG images

Author: Thea Andresen, Technical University of Denmark (DTU)
