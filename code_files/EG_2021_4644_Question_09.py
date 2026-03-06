import os
import cv2
import numpy as np

# Build input and output paths for Question 9.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q09")
os.makedirs(OUT_DIR, exist_ok=True)

# Load MRI image in grayscale.
img = cv2.imread(os.path.join(PRE_DIR, "Image_5.jpg"), cv2.IMREAD_GRAYSCALE)
if img is None:
    raise FileNotFoundError("Image_5.jpg")

# Apply three contrast/noise enhancement methods.
he = cv2.equalizeHist(img)
p1, p99 = np.percentile(img, (1, 99))
cs = np.clip((img.astype(np.float32) - p1) * 255.0 / max(1.0, (p99 - p1)), 0, 255).astype(np.uint8)
nr = cv2.GaussianBlur(img, (5, 5), sigmaX=1.1, sigmaY=1.1)

# Save original and processed results.
cv2.imwrite(os.path.join(OUT_DIR, "Q9_original_mri.png"), img)
cv2.imwrite(os.path.join(OUT_DIR, "Q9_histogram_equalization.png"), he)
cv2.imwrite(os.path.join(OUT_DIR, "Q9_contrast_stretching.png"), cs)
cv2.imwrite(os.path.join(OUT_DIR, "Q9_noise_reduction_gaussian.png"), nr)

print("Q9 outputs generated.")
