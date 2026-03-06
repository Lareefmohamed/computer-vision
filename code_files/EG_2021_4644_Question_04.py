import os
import cv2
import numpy as np

# Build input and output paths for Question 4.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q04")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=1200):
    # Keep aspect ratio while limiting image width.
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


def laplacian_vis(cur, nxt):
    # Upsample next pyramid level and shift difference for display.
    up = cv2.resize(nxt, (cur.shape[1], cur.shape[0]), interpolation=cv2.INTER_LINEAR)
    diff = cur.astype(np.int16) - up.astype(np.int16) + 128
    return np.clip(diff, 0, 255).astype(np.uint8)


# Load and resize the input image.
img_path = os.path.join(PRE_DIR, "Image_3.jpg")
g0 = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
if g0 is None:
    raise FileNotFoundError(img_path)
g0 = resize_to_width(g0, 1200)

# Build Gaussian pyramid levels.
g1 = cv2.pyrDown(cv2.GaussianBlur(g0, (5, 5), 1.0))
g2 = cv2.pyrDown(cv2.GaussianBlur(g1, (5, 5), 1.0))
g3 = cv2.pyrDown(cv2.GaussianBlur(g2, (5, 5), 1.0))

# Save Gaussian pyramid images.
cv2.imwrite(os.path.join(OUT_DIR, "Q4_gaussian_level0.png"), g0)
cv2.imwrite(os.path.join(OUT_DIR, "Q4_gaussian_level1.png"), g1)
cv2.imwrite(os.path.join(OUT_DIR, "Q4_gaussian_level2.png"), g2)
cv2.imwrite(os.path.join(OUT_DIR, "Q4_gaussian_level3.png"), g3)

# Save Laplacian-like visualization images.
cv2.imwrite(os.path.join(OUT_DIR, "Q4_laplacian_level0.png"), laplacian_vis(g0, g1))
cv2.imwrite(os.path.join(OUT_DIR, "Q4_laplacian_level1.png"), laplacian_vis(g1, g2))
cv2.imwrite(os.path.join(OUT_DIR, "Q4_laplacian_level2.png"), laplacian_vis(g2, g3))
cv2.imwrite(os.path.join(OUT_DIR, "Q4_laplacian_residual_level3.png"), g3)

print("Q4 outputs generated.")
