import os
import cv2
import csv
import numpy as np

# Build input and output paths for Question 5.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q05")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=512):
    # Keep aspect ratio while limiting image width.
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


def diff_stats(a, b):
    # Return absolute difference image and summary values.
    d = cv2.absdiff(a, b)
    return d, float(np.mean(d)), int(np.max(d))


# Load and resize three source images.
img1 = resize_to_width(cv2.imread(os.path.join(PRE_DIR, "Image_1.jpg"), cv2.IMREAD_GRAYSCALE), 512)
img2 = resize_to_width(cv2.imread(os.path.join(PRE_DIR, "Image_2.jpg"), cv2.IMREAD_GRAYSCALE), 512)
img3 = resize_to_width(cv2.imread(os.path.join(PRE_DIR, "Image_3.jpg"), cv2.IMREAD_GRAYSCALE), 512)

# A: self-implemented style using explicit filter2D; B: in-built convenience function.
k15 = np.ones((15, 15), np.float32) / 225.0
A1 = cv2.filter2D(img1, -1, k15, borderType=cv2.BORDER_REPLICATE)
B1 = cv2.blur(img1, (15, 15))
D1, m1, x1 = diff_stats(A1, B1)
cv2.imwrite(os.path.join(OUT_DIR, "Q5_diff_average_15.png"), D1)

# Create noisy image and compare median filtering outputs.
noisy = img2.copy()
rng = np.random.default_rng(220)
idx = rng.choice(noisy.size, int(round(0.2 * noisy.size)), replace=False)
flat = noisy.reshape(-1)
flat[idx] = np.where(rng.random(idx.size) > 0.5, 255, 0)
noisy = flat.reshape(noisy.shape)
A2 = cv2.medianBlur(noisy, 11)
B2 = cv2.medianBlur(noisy, 11)
D2, m2, x2 = diff_stats(A2, B2)
cv2.imwrite(os.path.join(OUT_DIR, "Q5_diff_median_11.png"), D2)

# Compare Gaussian filtering from kernel convolution vs built-in GaussianBlur.
A3 = cv2.filter2D(img3, -1, cv2.getGaussianKernel(15, 2.5) @ cv2.getGaussianKernel(15, 2.5).T)
B3 = cv2.GaussianBlur(img3, (15, 15), sigmaX=2.5, sigmaY=2.5)
D3, m3, x3 = diff_stats(A3, B3)
cv2.imwrite(os.path.join(OUT_DIR, "Q5_diff_gaussian_15.png"), D3)

# Save numeric comparison summary.
with open(os.path.join(OUT_DIR, "Q5_difference_summary.txt"), "w", encoding="utf-8") as f:
    f.write("Q5 Comparison (A-B)\n")
    f.write(f"Average k=15: mean diff = {m1:.4f}, max diff = {x1}\n")
    f.write(f"Median k=11: mean diff = {m2:.4f}, max diff = {x2}\n")
    f.write(f"Gaussian k=15: mean diff = {m3:.4f}, max diff = {x3}\n")

print("Q5 outputs generated.")
