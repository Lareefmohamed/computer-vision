import os
import csv
import cv2
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q02")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray: np.ndarray, width: int = 960) -> np.ndarray:
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


def add_salt_pepper(gray: np.ndarray, amount: float, seed: int) -> np.ndarray:
    noisy = gray.copy().reshape(-1)
    rng = np.random.default_rng(seed)
    n = int(round(gray.size * amount))
    idx = rng.choice(gray.size, size=n, replace=False)
    salt_mask = rng.random(n) > 0.5
    noisy[idx[salt_mask]] = 255
    noisy[idx[~salt_mask]] = 0
    return noisy.reshape(gray.shape)


img_path = os.path.join(PRE_DIR, "Image_2.jpg")
img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
if img is None:
    raise FileNotFoundError(img_path)
img = resize_to_width(img, 960)
cv2.imwrite(os.path.join(OUT_DIR, "Q2_original_resized_gray.png"), img)

rows = [["noise_level", "kernel", "psnr_vs_original_db"]]
for level in [0.10, 0.20]:
    pct = int(level * 100)
    noisy = add_salt_pepper(img, level, 200 + pct)
    cv2.imwrite(os.path.join(OUT_DIR, f"Q2_noisy_{pct}pct.png"), noisy)
    for k in [3, 5, 11]:
        med = cv2.medianBlur(noisy, k)
        cv2.imwrite(os.path.join(OUT_DIR, f"Q2_median_{pct}pct_k{k}.png"), med)
        rows.append([pct, k, f"{cv2.PSNR(img, med):.4f}"])

with open(os.path.join(OUT_DIR, "Q2_metrics.csv"), "w", newline="", encoding="utf-8") as f:
    csv.writer(f).writerows(rows)

print("Q2 outputs generated.")
