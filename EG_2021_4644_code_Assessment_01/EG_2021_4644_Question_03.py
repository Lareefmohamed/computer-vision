import os
import cv2

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q03")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=1200):
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


img_path = os.path.join(PRE_DIR, "Image_3.jpg")
img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
if img is None:
    raise FileNotFoundError(img_path)
img = resize_to_width(img, 1200)

cv2.imwrite(os.path.join(OUT_DIR, "Q3_original_resized_gray.png"), img)
for k in [3, 5, 11, 15]:
    sigma = max(0.8, k / 6.0)
    out = cv2.GaussianBlur(img, (k, k), sigmaX=sigma, sigmaY=sigma)
    cv2.imwrite(os.path.join(OUT_DIR, f"Q3_gaussian_k{k}_sigma{sigma:.1f}.png"), out)

for sigma in [0.8, 1.6, 3.0]:
    out = cv2.GaussianBlur(img, (11, 11), sigmaX=sigma, sigmaY=sigma)
    cv2.imwrite(os.path.join(OUT_DIR, f"Q3_sigma_variation_k11_sigma{sigma:.1f}.png"), out)

print("Q3 outputs generated.")
