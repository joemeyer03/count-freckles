# count-freckles
## To Run
1. Download the code.
2. In Matlab, run count_freckles [file.jpg] [-c], where file is the image file to count, "022326_hand_less_wrist" is currently a default, and -c indicates you would like to select new points. Leave -c out if you'd like to use the saved points.

## Description

1. The script first cleans the image by removing the background from the hand using Otsu's method and morphology.
2. Then it collects data points of freckles and non-freckles, or it loads in saved data points from a previous run.
3. Using the Mahalanobis distance and CIELAB, the freckle pixels are separated from hand pixels, and a scatter plot is created.
<img width="330" alt="Scatter" src="https://github.com/joemeyer03/count-freckles/blob/05c13ebdb2b8a7d2c4171ac94ea0f533f4bb2a6c/022326_hand_less_wrist_scatter.JPG" />
4. Morphology is utilized to separate clusters of freckles and remove noise.
<br>5. The final results are displayed and saved.
<img width="330" alt="Results" src="https://github.com/joemeyer03/count-freckles/blob/05c13ebdb2b8a7d2c4171ac94ea0f533f4bb2a6c/022326_hand_less_wrist_freckles_109.JPG" />
