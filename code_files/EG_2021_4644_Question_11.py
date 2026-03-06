import os
import csv
import cv2
import numpy as np

# Build input and output paths for practical part (Question 11).
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB = os.path.join(ROOT, "IPCV_ ASSIGNMENT_01_DATABASE", "Database_For_Practical_Part")
VAL_IMG_DIR = os.path.join(DB, "For Validation", "Foundus Images For Validation")
VAL_GT_DIR = os.path.join(DB, "For Validation", "Ground Truth For Validation")
DESIGN_IMG_DIR = os.path.join(DB, "For Designing", "Fundus images for Designing")
OUT_DIR = os.path.join(ROOT, "final_outputs", "Practical")
SAMPLE_DIR = os.path.join(OUT_DIR, "sample_10")
DESIGN_OUT = os.path.join(OUT_DIR, "design_predictions_10")
os.makedirs(SAMPLE_DIR, exist_ok=True)
os.makedirs(DESIGN_OUT, exist_ok=True)


def vessel_segment(color: np.ndarray) -> np.ndarray:
    # Resize large images for faster and consistent processing.
    h, w = color.shape[:2]
    if w > 512:
        new_h = int(round(h * (512 / w)))
        color = cv2.resize(color, (512, new_h), interpolation=cv2.INTER_AREA)

    # Use green channel because vessels are clearer there.
    green = color[:, :, 1]
    roi = (green > 10).astype(np.uint8)

    # Enhance vessels by subtracting local background.
    eq = cv2.equalizeHist(green)
    bg = cv2.blur(eq, (25, 25))
    enh = cv2.normalize((bg.astype(np.int16) - eq.astype(np.int16)), None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)

    # Get threshold from valid retinal region only.
    valid_vals = enh[roi > 0]
    thr, _ = cv2.threshold(valid_vals, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    mask = (enh > thr).astype(np.uint8) * 255
    mask[roi == 0] = 0

    # Clean mask with opening and closing.
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, k)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, k)

    # Remove very small components as noise.
    n, labels, stats, _ = cv2.connectedComponentsWithStats((mask > 0).astype(np.uint8), 8)
    clean = np.zeros_like(mask)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] >= 20:
            clean[labels == i] = 255
    return color, clean


def dice_jacc(seg: np.ndarray, gt: np.ndarray):
    # Compute Dice and Jaccard with TP/FP/FN counts.
    s = seg > 0
    g = gt > 0
    tp = int(np.logical_and(s, g).sum())
    fp = int(np.logical_and(s, ~g).sum())
    fn = int(np.logical_and(~s, g).sum())
    dice = (2.0 * tp) / max(1.0, (2.0 * tp + fp + fn))
    jac = tp / max(1.0, (tp + fp + fn))
    return dice, jac, tp, fp, fn


# Prepare metric table headers and file list.
metrics = [["image", "dice", "jaccard", "tp", "fp", "fn"]]
val_files = sorted([f for f in os.listdir(VAL_IMG_DIR) if f.lower().endswith(".png")])[:50]
dice_vals, jac_vals = [], []

# Run segmentation on validation set and compare with ground truth.
for i, name in enumerate(val_files):
    img = cv2.imread(os.path.join(VAL_IMG_DIR, name))
    gt = cv2.imread(os.path.join(VAL_GT_DIR, name), cv2.IMREAD_GRAYSCALE)
    color, pred = vessel_segment(img)
    gt = cv2.resize(gt, (pred.shape[1], pred.shape[0]), interpolation=cv2.INTER_NEAREST)
    _, gt = cv2.threshold(gt, 127, 255, cv2.THRESH_BINARY)

    dice, jac, tp, fp, fn = dice_jacc(pred, gt)
    metrics.append([name, f"{dice:.6f}", f"{jac:.6f}", tp, fp, fn])
    dice_vals.append(dice)
    jac_vals.append(jac)

    # Save first 10 validation examples for report figures.
    if i < 10:
        base = os.path.splitext(name)[0]
        cv2.imwrite(os.path.join(SAMPLE_DIR, f"{base}_original.png"), color)
        cv2.imwrite(os.path.join(SAMPLE_DIR, f"{base}_result.png"), pred)
        cv2.imwrite(os.path.join(SAMPLE_DIR, f"{base}_gt.png"), gt)

# Run segmentation for design images and save first 10 examples.
for i, name in enumerate(sorted([f for f in os.listdir(DESIGN_IMG_DIR) if f.lower().endswith(".png")])):
    img = cv2.imread(os.path.join(DESIGN_IMG_DIR, name))
    color, pred = vessel_segment(img)
    if i < 10:
        base = os.path.splitext(name)[0]
        cv2.imwrite(os.path.join(DESIGN_OUT, f"{base}_original.png"), color)
        cv2.imwrite(os.path.join(DESIGN_OUT, f"{base}_pred.png"), pred)

# Save validation metrics.
with open(os.path.join(OUT_DIR, "validation_metrics_50.csv"), "w", newline="", encoding="utf-8") as f:
    csv.writer(f).writerows(metrics)

# Save practical part summary.
with open(os.path.join(OUT_DIR, "practical_summary.txt"), "w", encoding="utf-8") as f:
    f.write("Practical Part Summary\n")
    f.write(f"Validation images evaluated: {len(val_files)}\n")
    f.write(f"Average Dice: {np.mean(dice_vals):.6f}\n")
    f.write(f"Average Jaccard: {np.mean(jac_vals):.6f}\n")
    f.write("Design images processed: 200\n")

print("Practical outputs generated.")
