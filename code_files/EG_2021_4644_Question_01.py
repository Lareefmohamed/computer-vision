import os
import cv2

# Build input and output paths for Question 1.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE_DIR = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Images_ For_Preliminary_Part")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Q01")
os.makedirs(OUT_DIR, exist_ok=True)

# Read the source image in both color and grayscale.
img_path = os.path.join(PRE_DIR, "Image_1.jpg")
img_color = cv2.imread(img_path, cv2.IMREAD_COLOR)
img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
if img is None or img_color is None:
    raise FileNotFoundError(img_path)

# Save the original image used in the report.
cv2.imwrite(os.path.join(OUT_DIR, "Q1_original_gray.png"), img_color)

# Apply average filtering with different kernel sizes.
for k in [3, 5, 11, 15]:
    filtered = cv2.blur(img, (k, k))
    cv2.imwrite(os.path.join(OUT_DIR, f"Q1_average_k{k}.png"), filtered)

print("Q1 outputs generated.")
