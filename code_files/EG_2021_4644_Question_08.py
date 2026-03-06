import os
import cv2
import numpy as np

# Build input and output paths for Question 8.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q08")
os.makedirs(OUT_DIR, exist_ok=True)

# Load CT image and convert it to grayscale.
ct_color = cv2.imread(os.path.join(PRE_DIR, "Image_4.jpg"))
if ct_color is None:
    raise FileNotFoundError("Image_4.jpg")
ct_gray = cv2.cvtColor(ct_color, cv2.COLOR_BGR2GRAY)

# Build a rough organ mask using intensity ranges.
body = ct_gray > 15
organ = (ct_gray > 85) & (ct_gray < 185) & body
organ = organ.astype(np.uint8) * 255

# Refine the mask using morphological opening and closing.
k1 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
k2 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
organ = cv2.morphologyEx(organ, cv2.MORPH_OPEN, k1)
organ = cv2.morphologyEx(organ, cv2.MORPH_CLOSE, k2)

# Keep only larger connected components.
n_labels, labels, stats, _ = cv2.connectedComponentsWithStats((organ > 0).astype(np.uint8), connectivity=8)
keep = np.zeros_like(organ)
areas = [(i, stats[i, cv2.CC_STAT_AREA]) for i in range(1, n_labels) if stats[i, cv2.CC_STAT_AREA] >= 300]
areas = sorted(areas, key=lambda x: x[1], reverse=True)[:6]
for i, _ in areas:
    keep[labels == i] = 255

# Draw the final mask as a red overlay on the original image.
overlay = ct_color.copy()
overlay[keep > 0] = (0.45 * np.array([0, 0, 255]) + 0.55 * overlay[keep > 0]).astype(np.uint8)

# Save outputs used in the report.
cv2.imwrite(os.path.join(OUT_DIR, "Q8_organs_mask.png"), keep)
cv2.imwrite(os.path.join(OUT_DIR, "Q8_organs_overlay.png"), overlay)

print("Q8 outputs generated.")
