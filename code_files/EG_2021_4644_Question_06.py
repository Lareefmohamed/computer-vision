import os
import cv2
import numpy as np
import pywt

# Build input and output paths for Question 6.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q06")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=1024):
    # Keep aspect ratio while limiting image width.
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


def add_sp_noise(gray, amount=0.10, seed=606):
    # Add random salt-and-pepper noise.
    out = gray.copy().reshape(-1)
    rng = np.random.default_rng(seed)
    idx = rng.choice(out.size, int(round(out.size * amount)), replace=False)
    out[idx] = np.where(rng.random(idx.size) > 0.5, 255, 0)
    return out.reshape(gray.shape)


# Load and resize the input image.
img = cv2.imread(os.path.join(PRE_DIR, "Image_3.jpg"), cv2.IMREAD_GRAYSCALE)
if img is None:
    raise FileNotFoundError("Image_3.jpg")
img = resize_to_width(img, 1024)

# Build I' by combining original image, noise, and Laplacian term.
sp = add_sp_noise(img, 0.10, 606).astype(np.float32)
lap = cv2.Laplacian(img, cv2.CV_32F, ksize=3)
ip = np.clip(img.astype(np.float32) + sp + lap, 0, 255).astype(np.uint8)

# Save original and modified images.
cv2.imwrite(os.path.join(OUT_DIR, "Q6_I_original.png"), img)
cv2.imwrite(os.path.join(OUT_DIR, "Q6_I_prime.png"), ip)

# Apply wavelet decomposition and remove high-frequency sub-bands.
ll, (lh, hl, hh) = pywt.dwt2(ip.astype(np.float32), "haar")
smooth = pywt.idwt2((ll, (np.zeros_like(lh), np.zeros_like(hl), np.zeros_like(hh))), "haar")
smooth = np.clip(smooth, 0, 255).astype(np.uint8)
cv2.imwrite(os.path.join(OUT_DIR, "Q6_wavelet_smooth_reconstruction.png"), smooth)

print("Q6 outputs generated.")
