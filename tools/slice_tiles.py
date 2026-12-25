"""
Demirboğaz v2 — WebP Karo Piramidi Üreticisi (tools/slice_tiles.py)

9000x6000 RGB/L taban haritalarını önce BORDER_REPLICATE ile tam 9216x6144
(36x256 x 24x256) boyutuna tamamlar; ardından her zoom seviyesinde tam /2
(LANCZOS) küçülterek düz `{z}_{x}_{y}.webp` dosya yapısında 256x256 karoları
ve `assets/data/asset_manifest.json` dosyasını üretir.

Beklenen karo adetleri (stil başına):
  z=0: 2x1  =   2
  z=1: 3x2  =   6
  z=2: 5x3  =  15
  z=3: 9x6  =  54
  z=4: 18x12 = 216
  z=5: 36x24 = 864
  Toplam    = 1,157 karo / stil (2,314 toplam)
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path
from typing import Any

import cv2
import numpy as np
from PIL import Image

# Pillow 9000x6000 (54 MP) için DecompressionBomb uyarısını yükselt
Image.MAX_IMAGE_PIXELS = 120_000_000

DEFAULT_SRC_DIR = Path(
    r"C:\Users\Kursu\.gemini\antigravity\brain\acce95a5-ec54-4da2-8364-f987a1345d53\scratch"
)
REPO_ROOT = Path(__file__).resolve().parent.parent
TILES_ROOT = REPO_ROOT / "assets" / "tiles"
DB_PATH = REPO_ROOT / "assets" / "data" / "demirbogaz_v2_db.json"
MANIFEST_PATH = REPO_ROOT / "assets" / "data" / "asset_manifest.json"

ACTIVE_W = 9000
ACTIVE_H = 6000
CANVAS_W = 9216  # 36 * 256
CANVAS_H = 6144  # 24 * 256
TILE_SIZE = 256
MIN_ZOOM = 0
MAX_NATIVE_ZOOM = 5


def pad_replicate(
    arr: np.ndarray, target_w: int, target_h: int, *, inset: int = 0
) -> np.ndarray:
    """Sağ ve alt kenarı BORDER_REPLICATE ile hedef boyuta tamamlar.

    `inset > 0` verildiğinde, kaynak PNG'nin en dıştaki ince çerçeve çizgisini
    (ör. S-B tabanda y=5995..5999'daki koyu kenar çizgisi) uzatmamak için
    içteki temiz kenar satır/sütununu kopyalayarak doğal devam sağlar; aktif
    [0..9000)x[0..6000) bölgesindeki kaynak piksellere dokunulmaz.
    """
    h, w = arr.shape[:2]
    pad_right = target_w - w
    pad_bottom = target_h - h
    if pad_right < 0 or pad_bottom < 0:
        raise ValueError(f"Hedef boyut ({target_w}x{target_h}) kaynaktan ({w}x{h}) küçük!")
    if pad_right == 0 and pad_bottom == 0:
        return arr

    if inset <= 0:
        return cv2.copyMakeBorder(arr, 0, pad_bottom, 0, pad_right, cv2.BORDER_REPLICATE)

    # İçteki temiz satır/sütundan BORDER_REPLICATE üret, ardından orijinal aktif alanı geri koy
    clean_h = max(1, h - inset)
    clean_w = max(1, w - inset)
    clean_crop = arr[:clean_h, :clean_w]
    padded = cv2.copyMakeBorder(
        clean_crop, 0, target_h - clean_h, 0, target_w - clean_w, cv2.BORDER_REPLICATE
    )
    padded[:h, :w] = arr
    return padded


def build_pyramid(src_path: Path, out_dir: Path, mode: str, webp_quality: int) -> dict[str, Any]:
    """Tek bir tema (color/bw) için z=5..0 düz WebP karo piramidini üretir."""
    out_dir.mkdir(parents=True, exist_ok=True)
    for old_tile in out_dir.glob("*.webp"):
        old_tile.unlink()

    with Image.open(src_path) as raw:
        img = raw.convert(mode)
        if img.size != (ACTIVE_W, ACTIVE_H):
            raise ValueError(f"Beklenen boyut {ACTIVE_W}x{ACTIVE_H}, gelen: {img.size} ({src_path})")
        arr = np.array(img)

    # z=5: 9000x6000 -> 9216x6144 (BORDER_REPLICATE: right=+216, bottom=+144;
    # inset=6 ile kaynak PNG'deki 4-5 px koyu baskı çerçevesinin dışarı yayılması önlenir)
    canvas_arr = pad_replicate(arr, CANVAS_W, CANVAS_H, inset=6)
    base_level_img = Image.fromarray(canvas_arr, mode=mode)

    total_count = 0
    total_bytes = 0
    grid_per_zoom: dict[str, list[int]] = {}

    for z in range(MAX_NATIVE_ZOOM, MIN_ZOOM - 1, -1):
        scale_div = 1 << (MAX_NATIVE_ZOOM - z)
        level_w = CANVAS_W // scale_div
        level_h = CANVAS_H // scale_div

        if z == MAX_NATIVE_ZOOM:
            level_img = base_level_img
        else:
            level_img = base_level_img.resize((level_w, level_h), Image.Resampling.LANCZOS)

        cols = math.ceil(level_w / TILE_SIZE)
        rows = math.ceil(level_h / TILE_SIZE)
        grid_per_zoom[str(z)] = [cols, rows]

        padded_w = cols * TILE_SIZE
        padded_h = rows * TILE_SIZE
        level_arr = np.array(level_img)
        level_padded = pad_replicate(level_arr, padded_w, padded_h)
        padded_img = Image.fromarray(level_padded, mode=mode)

        level_count = 0
        level_bytes = 0
        for ty in range(rows):
            for tx in range(cols):
                box = (
                    tx * TILE_SIZE,
                    ty * TILE_SIZE,
                    (tx + 1) * TILE_SIZE,
                    (ty + 1) * TILE_SIZE,
                )
                tile = padded_img.crop(box)
                # WebP kaydetmek için S-B (L) görseller sorunsuz desteklenir
                tile_path = out_dir / f"{z}_{tx}_{ty}.webp"
                tile.save(tile_path, format="WEBP", quality=webp_quality, method=4)
                size = tile_path.stat().st_size
                level_count += 1
                level_bytes += size

        total_count += level_count
        total_bytes += level_bytes
        print(
            f"  [{out_dir.name}] z={z}: {level_w}x{level_h} -> {padded_w}x{padded_h} "
            f"({cols}x{rows}={level_count} karo, {level_bytes / (1024 * 1024):.2f} MB)"
        )

    assert total_count == 1157, f"Beklenen 1157 karo, üretilen: {total_count}"
    ordered_grid = {str(z): grid_per_zoom[str(z)] for z in range(MIN_ZOOM, MAX_NATIVE_ZOOM + 1)}
    return {
        "count": total_count,
        "bytes": total_bytes,
        "quality": webp_quality,
        "gridPerZoom": ordered_grid,
    }


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def write_manifest(
    db_path: Path,
    color_stats: dict[str, Any],
    bw_stats: dict[str, Any],
    out_path: Path,
) -> None:
    db_data = json.loads(db_path.read_text(encoding="utf-8"))
    canvas = db_data["canvas"]
    manifest = {
        "schemaVersion": 1,
        "mapName": "Demirboğaz v2",
        "width": ACTIVE_W,
        "height": ACTIVE_H,
        "tileCanvasWidth": CANVAS_W,
        "tileCanvasHeight": CANVAS_H,
        "tileSize": TILE_SIZE,
        "minZoom": MIN_ZOOM,
        "maxNativeZoom": MAX_NATIVE_ZOOM,
        "tilesGridPerZoom": color_stats["gridPerZoom"],
        "metersPerPx": round(float(canvas.get("meters_per_px", 2.3333)), 4),
        "scaleBar500mPx": round(float(canvas.get("scale_bar_500m_px", 214.3)), 1),
        "scaleBar2kmPx": round(float(canvas.get("scale_bar_2km_px", 857.1)), 1),
        "dbSha256": sha256_file(db_path),
        "tileSets": {
            "color": {
                "count": color_stats["count"],
                "bytes": color_stats["bytes"],
                "quality": color_stats["quality"],
            },
            "bw": {
                "count": bw_stats["count"],
                "bytes": bw_stats["bytes"],
                "quality": bw_stats["quality"],
            },
        },
    }
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Slice 9000x6000 base maps into WebP tiles")
    parser.add_argument("--src-dir", type=Path, default=DEFAULT_SRC_DIR)
    parser.add_argument("--tiles-root", type=Path, default=TILES_ROOT)
    parser.add_argument("--db", type=Path, default=DB_PATH)
    parser.add_argument("--manifest", type=Path, default=MANIFEST_PATH)
    args = parser.parse_args()

    color_src = args.src_dir / "mega_v2_base_color.png"
    bw_src = args.src_dir / "mega_v2_base_bw.png"
    if not color_src.is_file() or not bw_src.is_file():
        print(f"[HATA] Kaynak PNG eksik: {color_src} veya {bw_src}", file=sys.stderr)
        return 1
    if not args.db.is_file():
        print(f"[HATA] Önce tools/validate_db.py çalıştırılmalı: {args.db}", file=sys.stderr)
        return 1

    print("[1/2] Renkli karo piramidi üretiliyor (q=82)...")
    color_stats = build_pyramid(color_src, args.tiles_root / "color", "RGB", webp_quality=82)

    print("[2/2] Siyah-Beyaz karo piramidi üretiliyor (q=84)...")
    bw_stats = build_pyramid(bw_src, args.tiles_root / "bw", "L", webp_quality=84)

    write_manifest(args.db, color_stats, bw_stats, args.manifest)
    total_mb = (color_stats["bytes"] + bw_stats["bytes"]) / (1024 * 1024)
    print(
        f"[OK] Toplam {color_stats['count'] + bw_stats['count']} karo ({total_mb:.2f} MB)\n"
        f"  color: {color_stats['count']} karo, {color_stats['bytes'] / (1024 * 1024):.2f} MB\n"
        f"  bw:    {bw_stats['count']} karo, {bw_stats['bytes'] / (1024 * 1024):.2f} MB\n"
        f"  manifest: {args.manifest}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
