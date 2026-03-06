import os
import cv2
import numpy as np
import pywt

# Build input and output paths for Question 7.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q07")
os.makedirs(OUT_DIR, exist_ok=True)


def resize_to_width(gray, width=1024):
    # Keep aspect ratio while limiting width and forcing even dimensions.
    h, w = gray.shape
    if w <= width:
        return gray
    new_h = int(round(h * (width / w)))
    if new_h % 2 == 1:
        new_h -= 1
    if width % 2 == 1:
        width -= 1
    return cv2.resize(gray, (width, new_h), interpolation=cv2.INTER_AREA)


# Load host and watermark images.
host = cv2.imread(os.path.join(PRE_DIR, "Image_3.jpg"), cv2.IMREAD_GRAYSCALE)
host = resize_to_width(host, 1024)
wm = cv2.imread(os.path.join(PRE_DIR, "watermark.png"), cv2.IMREAD_GRAYSCALE)
if host is None or wm is None:
    raise FileNotFoundError("Host or watermark image missing")

# Embed watermark in the LL wavelet sub-band.
ll, (lh, hl, hh) = pywt.dwt2(host.astype(np.float32), "haar")
wm_rs = cv2.resize(wm, (ll.shape[1], ll.shape[0]), interpolation=cv2.INTER_NEAREST)
wm_bin = (wm_rs < 128).astype(np.float32)
alpha = 8.0
ll_w = ll + alpha * (2.0 * wm_bin - 1.0)
watermarked = pywt.idwt2((ll_w, (lh, hl, hh)), "haar")
watermarked = np.clip(watermarked, 0, 255).astype(np.uint8)

# Extract watermark using LL-band difference.
ll2, _ = pywt.dwt2(watermarked.astype(np.float32), "haar")
extracted = ((ll2 - ll) / alpha > 0).astype(np.uint8) * 255

# Save all images used in the report.
cv2.imwrite(os.path.join(OUT_DIR, "Q7_host.png"), host)
cv2.imwrite(os.path.join(OUT_DIR, "Q7_watermarked.png"), watermarked)
cv2.imwrite(os.path.join(OUT_DIR, "Q7_extracted_watermark.png"), extracted)
cv2.imwrite(os.path.join(OUT_DIR, "Q7_host_minus_watermarked_absdiff.png"), cv2.absdiff(host, watermarked))

# Save PSNR to quantify imperceptibility.
psnr = cv2.PSNR(host, watermarked)
with open(os.path.join(OUT_DIR, "Q7_metrics.txt"), "w", encoding="utf-8") as f:
    f.write(f"PSNR(host, watermarked) = {psnr:.4f} dB\n")

print("Q7 outputs generated.")
