"""Starter scaffold for Assessment 01 - Question 7.

Student: M.R. Miflal Ahamed
Registration: EG/2021/4650
"""

from pathlib import Path

import cv2
import numpy as np
import pywt


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "IPCV_ ASSIGNMENT_01_DATABASE" / "Images_ For_Preliminary_Part"
OUT_DIR = ROOT / "EG_2021_4650_outputs" / "Q07"


def load_inputs() -> tuple[cv2.typing.MatLike, cv2.typing.MatLike]:
    host_path = IMAGE_DIR / "Image_3.jpg"
    watermark_path = IMAGE_DIR / "watermark.png"
    host = cv2.imread(str(host_path), cv2.IMREAD_GRAYSCALE)
    watermark = cv2.imread(str(watermark_path), cv2.IMREAD_GRAYSCALE)
    if host is None or watermark is None:
        raise FileNotFoundError("Host image or watermark could not be loaded.")
    return host, watermark


def embed_watermark(host: cv2.typing.MatLike, watermark: cv2.typing.MatLike) -> cv2.typing.MatLike:
    ll, (lh, hl, hh) = pywt.dwt2(host.astype(np.float32), "haar")
    _ = ll, lh, hl, hh, watermark
    # TODO: implement the embedding rule for the chosen sub-band.
    return host.copy()


def extract_watermark(host: cv2.typing.MatLike, watermarked: cv2.typing.MatLike) -> cv2.typing.MatLike:
    _ = host, watermarked
    # TODO: recover the watermark from your embedded representation.
    return np.zeros((64, 64), dtype=np.uint8)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    host, watermark = load_inputs()
    watermarked = embed_watermark(host, watermark)
    extracted = extract_watermark(host, watermarked)
    cv2.imwrite(str(OUT_DIR / "Q7_host.png"), host)
    cv2.imwrite(str(OUT_DIR / "Q7_watermarked.png"), watermarked)
    cv2.imwrite(str(OUT_DIR / "Q7_extracted.png"), extracted)
    print("Question 7 starter prepared. Add the embedding and extraction logic plus any quality metric you need.")


if __name__ == "__main__":
    main()
