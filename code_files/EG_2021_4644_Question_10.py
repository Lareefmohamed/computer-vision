import os
import csv
import cv2
import numpy as np

# Build input and output paths for Question 10.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q10")
os.makedirs(OUT_DIR, exist_ok=True)

# Load grayscale image.
img = cv2.imread(os.path.join(PRE_DIR, "Image_6.jpg"), cv2.IMREAD_GRAYSCALE)
if img is None:
    raise FileNotFoundError("Image_6.jpg")

# Create binary mask and apply morphology operations.
_, binary = cv2.threshold(img, 70, 255, cv2.THRESH_BINARY_INV)
kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
ero = cv2.erode(binary, kernel, iterations=1)
dil = cv2.dilate(binary, kernel, iterations=1)
opn = cv2.morphologyEx(binary, cv2.MORPH_OPEN, kernel)
cls = cv2.morphologyEx(binary, cv2.MORPH_CLOSE, kernel)

# Save morphology outputs used in the report figure.
cv2.imwrite(os.path.join(OUT_DIR, "Q10_binary.png"), binary)
cv2.imwrite(os.path.join(OUT_DIR, "Q10_erosion.png"), ero)
cv2.imwrite(os.path.join(OUT_DIR, "Q10_dilation.png"), dil)
cv2.imwrite(os.path.join(OUT_DIR, "Q10_opening.png"), opn)
cv2.imwrite(os.path.join(OUT_DIR, "Q10_closing.png"), cls)


def area_perimeter(mask: np.ndarray):
    # Compute area and contour perimeter for one mask.
    area = int(np.count_nonzero(mask))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    perimeter = int(sum(cv2.arcLength(c, True) for c in contours))
    return area, perimeter


# Measure each output and save metrics in CSV.
rows = [["operation", "area_pixels", "perimeter_pixels"]]
for name, m in [("binary", binary), ("erosion", ero), ("dilation", dil), ("opening", opn), ("closing", cls)]:
    a, p = area_perimeter(m)
    rows.append([name, a, p])

with open(os.path.join(OUT_DIR, "Q10_morphological_features.csv"), "w", newline="", encoding="utf-8") as f:
    csv.writer(f).writerows(rows)

print("Q10 outputs generated.")
