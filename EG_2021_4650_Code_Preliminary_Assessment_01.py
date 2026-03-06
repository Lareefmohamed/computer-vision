"""Starter scaffold for the practical part of Assessment 01.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path
import csv

import cv2
import numpy as np


ROOT = Path(__file__).resolve().parent
DB_ROOT = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Database_For_Practical_Part"
VAL_IMG_DIR = DB_ROOT / "For Validation" / "Foundus Images For Validation"
VAL_GT_DIR = DB_ROOT / "For Validation" / "Ground Truth For Validation"
DESIGN_IMG_DIR = DB_ROOT / "For Designing" / "Fundus images for Designing"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Practical"
VAL_PREVIEW_DIR = OUT_DIR / "validation_preview"
DESIGN_PREVIEW_DIR = OUT_DIR / "design_preview"


def segment_vessels(color_image: cv2.typing.MatLike) -> cv2.typing.MatLike:
    green_channel = color_image[:, :, 1]
    _ = green_channel
    # TODO: add preprocessing, thresholding, and cleanup for vessel extraction.
    return np.zeros(color_image.shape[:2], dtype=np.uint8)


def dice_and_jaccard(prediction: cv2.typing.MatLike, ground_truth: cv2.typing.MatLike) -> tuple[float, float]:
    pred_mask = prediction > 0
    gt_mask = ground_truth > 0
    intersection = float(np.logical_and(pred_mask, gt_mask).sum())
    pred_sum = float(pred_mask.sum())
    gt_sum = float(gt_mask.sum())
    union = float(np.logical_or(pred_mask, gt_mask).sum())
    dice = (2.0 * intersection) / max(1.0, pred_sum + gt_sum)
    jaccard = intersection / max(1.0, union)
    return dice, jaccard


def save_preview_examples(file_names: list[str], source_dir: Path, target_dir: Path) -> None:
    target_dir.mkdir(parents=True, exist_ok=True)
    for name in file_names[:10]:
        image = cv2.imread(str(source_dir / name), cv2.IMREAD_COLOR)
        if image is None:
            continue
        prediction = segment_vessels(image)
        cv2.imwrite(str(target_dir / f"{Path(name).stem}_prediction.png"), prediction)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    validation_files = sorted(path.name for path in VAL_IMG_DIR.glob("*.png"))[:50]
    metric_rows: list[list[object]] = [["image", "dice", "jaccard"]]

    for name in validation_files:
        image = cv2.imread(str(VAL_IMG_DIR / name), cv2.IMREAD_COLOR)
        ground_truth = cv2.imread(str(VAL_GT_DIR / name), cv2.IMREAD_GRAYSCALE)
        if image is None or ground_truth is None:
            continue

        prediction = segment_vessels(image)
        dice, jaccard = dice_and_jaccard(prediction, ground_truth)
        metric_rows.append([name, f"{dice:.6f}", f"{jaccard:.6f}"])

    with (OUT_DIR / "validation_metrics.csv").open("w", newline="", encoding="utf-8") as handle:
        csv.writer(handle).writerows(metric_rows)

    save_preview_examples(validation_files, VAL_IMG_DIR, VAL_PREVIEW_DIR)
    design_files = sorted(path.name for path in DESIGN_IMG_DIR.glob("*.png"))
    save_preview_examples(design_files, DESIGN_IMG_DIR, DESIGN_PREVIEW_DIR)

    print("Practical-part starter prepared. Add the actual segmentation logic before using the metrics.")


if __name__ == "__main__":
    main()
