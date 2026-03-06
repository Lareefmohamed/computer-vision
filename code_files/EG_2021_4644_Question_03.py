import os
import cv2

# Build input and output paths for Question 3.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q03")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=1200):
    # Keep aspect ratio while limiting image width.
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


# Load the source image in color and grayscale.
img_path = os.path.join(PRE_DIR, "Image_3.jpg")
img_color = cv2.imread(img_path, cv2.IMREAD_COLOR)
img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
if img is None or img_color is None:
    raise FileNotFoundError(img_path)

# Resize for consistent report figures.
img = resize_to_width(img, 1200)
if img_color.shape[:2] != img.shape:
    img_color = cv2.resize(img_color, (img.shape[1], img.shape[0]), interpolation=cv2.INTER_AREA)

# Save the original image used for comparison.
cv2.imwrite(os.path.join(OUT_DIR, "Q3_original_resized_gray.png"), img_color)

# Apply Gaussian blur using different kernel sizes.
for k in [3, 5, 11, 15]:
    sigma = max(0.8, k / 6.0)
    out = cv2.GaussianBlur(img, (k, k), sigmaX=sigma, sigmaY=sigma)
    cv2.imwrite(os.path.join(OUT_DIR, f"Q3_gaussian_k{k}_sigma{sigma:.1f}.png"), out)

# Keep kernel fixed and vary sigma values.
for sigma in [0.8, 1.6, 3.0]:
    out = cv2.GaussianBlur(img, (11, 11), sigmaX=sigma, sigmaY=sigma)
    cv2.imwrite(os.path.join(OUT_DIR, f"Q3_sigma_variation_k11_sigma{sigma:.1f}.png"), out)

print("Q3 outputs generated.")
