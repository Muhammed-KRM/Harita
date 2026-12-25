"""
Demirboğaz v2 — Veritabanı Doğrulayıcı ve `geo_labels` Birleştirici (tools/validate_db.py)

Kaynak dosyalar (varsayılan olarak scratch veya CLI argümanlarından okunur):
  - demirbogaz_v2_db.json
  - mega_v2_meta.json

Görevleri:
  1. `mega_v2_meta.json` içindeki boğaz, deniz, körfez, göl, nehir, yarımada,
     ada ve dış orman kayıtlarından temiz, çakışmasız `geo_labels` dizisini üretir.
  2. Doğrulanmış nihai dosyayı `assets/data/demirbogaz_v2_db.json` olarak yazar.
  3. Şema adetlerini, benzersiz ID'leri, [0..9000]x[0..6000] koordinat sınırlarını,
     A1..E5 pafta kodlarını ve yasaklı kelime taramasını kesin assert ile doğrular.
  4. `assets/data/asset_manifest.json` zaten mevcutsa `dbSha256` alanını günceller.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path
from typing import Any

DEFAULT_SRC_DIR = Path(
    r"C:\Users\Kursu\.gemini\antigravity\brain\acce95a5-ec54-4da2-8364-f987a1345d53\scratch"
)
REPO_ROOT = Path(__file__).resolve().parent.parent
OUT_DB_PATH = REPO_ROOT / "assets" / "data" / "demirbogaz_v2_db.json"
MANIFEST_PATH = REPO_ROOT / "assets" / "data" / "asset_manifest.json"

MAP_WIDTH = 9000.0
MAP_HEIGHT = 6000.0
VALID_CELLS = {f"{row}{col}" for row in "ABCDE" for col in "12345"}
FORBIDDEN_TERMS = ["Sıfır Noktası", "Soylu", "Bozkurt", "Çelik", "STK"]

# Türkçe büyük harf dönüşümü (Python .upper() 'i' -> 'I' hatasından kaçınmak için)
TR_UPPER_MAP = str.maketrans({"i": "İ", "ı": "I", "ğ": "Ğ", "ü": "Ü", "ş": "Ş", "ö": "Ö", "ç": "Ç"})


def tr_upper(text: str) -> str:
    return text.translate(TR_UPPER_MAP).upper()


def clamp_angle_readable(deg: float) -> float:
    """Metnin baş aşağı görünmemesi için açıyı [-90, 90] aralığına normalize eder."""
    while deg > 90.0:
        deg -= 180.0
    while deg < -90.0:
        deg += 180.0
    return round(deg, 1)


def compute_river_label(pts: list[list[float]]) -> tuple[float, float, float]:
    """Nehir polyline orta noktasını ve yerel teğet açısını döndürür."""
    mid = len(pts) // 2
    p_prev = pts[max(0, mid - 1)]
    p_next = pts[min(len(pts) - 1, mid + 1)]
    angle = math.degrees(math.atan2(p_next[1] - p_prev[1], p_next[0] - p_prev[0]))
    return round(float(pts[mid][0]), 1), round(float(pts[mid][1]), 1), clamp_angle_readable(angle)


def extract_geo_labels(meta: dict[str, Any]) -> list[dict[str, Any]]:
    """`mega_v2_meta.json` kaynağından temiz `geo_labels` dizisini üretir."""
    labels: list[dict[str, Any]] = []
    wb = meta["water_bodies"]

    # Boğaz (DEMİRBOĞAZ)
    strait = wb["strait"]
    labels.append(
        {
            "name": tr_upper(strait["name"]),
            "kind": "strait",
            "x": round(float(strait["label_pos"][0]), 1),
            "y": round(float(strait["label_pos"][1]), 1),
            "angle": round(float(strait.get("angle", 0.0)), 1),
            "size_tier": 1,
        }
    )

    # Açık deniz
    sea = wb["sea"]
    labels.append(
        {
            "name": tr_upper(sea["name"]),
            "kind": "sea",
            "x": round(float(sea["label_pos"][0]), 1),
            "y": round(float(sea["label_pos"][1]), 1),
            "angle": 0.0,
            "size_tier": 1,
        }
    )

    # İç körfez + batı/doğu körfezleri
    for key in ("inner_bay", "west_bay", "east_bay"):
        bay = wb[key]
        labels.append(
            {
                "name": tr_upper(bay["name"]),
                "kind": "bay",
                "x": round(float(bay["label_pos"][0]), 1),
                "y": round(float(bay["label_pos"][1]), 1),
                "angle": 0.0,
                "size_tier": 2,
            }
        )

    # 2 Nehir
    for river in wb["rivers"]:
        rx, ry, rangle = compute_river_label(river["pts"])
        labels.append(
            {
                "name": river["name"],
                "kind": "river",
                "x": rx,
                "y": ry,
                "angle": rangle,
                "size_tier": 3,
            }
        )

    # 2 Göl
    for lake in wb["lakes"]:
        labels.append(
            {
                "name": lake["name"],
                "kind": "lake",
                "x": round(float(lake["cx"]), 1),
                "y": round(float(lake["cy"]), 1),
                "angle": 0.0,
                "size_tier": 3,
            }
        )

    # Yarımada (KARASU YARIMADASI)
    pen = meta["peninsula"]
    labels.append(
        {
            "name": tr_upper(pen["name"]),
            "kind": "peninsula",
            "x": round(float(pen["center"][0]), 1),
            "y": round(float(pen["center"][1]), 1),
            "angle": 0.0,
            "size_tier": 2,
        }
    )

    # 3 Ada
    island_centers: list[tuple[float, float]] = []
    for island in meta["islands"]:
        ix = round(float(island["cx"]), 1)
        iy = round(float(island["cy"]), 1)
        island_centers.append((ix, iy))
        labels.append(
            {
                "name": island["name"],
                "kind": "island",
                "x": ix,
                "y": iy,
                "angle": 0.0,
                "size_tier": 3,
            }
        )

    # Dış ormanlar (adalarla birebir aynı koordinata binen kopyaları atla)
    for forest in meta["outer_forests"]:
        fx = round(float(forest["center"][0]), 1)
        fy = round(float(forest["center"][1]), 1)
        if any(math.hypot(fx - ix, fy - iy) < 20.0 for ix, iy in island_centers):
            continue
        labels.append(
            {
                "name": forest["name"],
                "kind": "forest",
                "x": fx,
                "y": fy,
                "angle": 0.0,
                "size_tier": 3,
            }
        )

    return labels


def assert_in_bounds(name: str, x: float, y: float) -> None:
    if not (0.0 <= x <= MAP_WIDTH and 0.0 <= y <= MAP_HEIGHT):
        raise ValueError(f"Koordinat sınır dışı: {name} -> ({x}, {y})")


def assert_valid_cell(name: str, cell: str) -> None:
    if cell not in VALID_CELLS:
        raise ValueError(f"Geçersiz pafta kodu: {name} -> {cell!r}")


def validate_db(db: dict[str, Any]) -> None:
    # 1) Beklenen adetler
    assert len(db["factions"]) == 10, f"factions={len(db['factions'])}"
    assert len(db["major_pois"]) == 40, f"major_pois={len(db['major_pois'])}"
    assert len(db["remote_sites"]) == 7, f"remote_sites={len(db['remote_sites'])}"
    assert len(db["ag_parks"]) == 8, f"ag_parks={len(db['ag_parks'])}"
    assert len(db["metro_lines"]) == 5, f"metro_lines={len(db['metro_lines'])}"
    assert len(db["metro_stations"]) == 30, f"metro_stations={len(db['metro_stations'])}"
    assert len(db["micro_pois"]) == 363, f"micro_pois={len(db['micro_pois'])}"
    assert len(db["geo_labels"]) >= 12, f"geo_labels={len(db['geo_labels'])}"

    # 2) Koordinat, pafta ve benzersiz ID denetimleri
    seen_ids: set[str] = set()

    for f in db["factions"]:
        fid = f"fac_{f['number']:02d}"
        assert fid not in seen_ids, f"Çakışan ID: {fid}"
        seen_ids.add(fid)
        assert_in_bounds(fid, float(f["x"]), float(f["y"]))
        assert_valid_cell(fid, f["cell"])

    for group in ("major_pois", "remote_sites", "micro_pois"):
        for item in db[group]:
            item_id = str(item["id"])
            assert item_id not in seen_ids, f"Çakışan ID ({group}): {item_id}"
            seen_ids.add(item_id)
            assert_in_bounds(item_id, float(item["x"]), float(item["y"]))
            assert_valid_cell(item_id, item["cell"])

    for p in db["ag_parks"]:
        assert_in_bounds(p["name"], float(p["x"]), float(p["y"]))
        assert_valid_cell(p["name"], p["cell"])

    for st in db["metro_stations"]:
        assert_in_bounds(st["name"], float(st["x"]), float(st["y"]))
        assert_valid_cell(st["name"], st["cell"])

    for g in db["geo_labels"]:
        assert_in_bounds(g["name"], float(g["x"]), float(g["y"]))
        assert g["kind"] in {
            "strait",
            "bay",
            "sea",
            "peninsula",
            "island",
            "lake",
            "river",
            "forest",
        }, f"Geçersiz geo_label kind: {g}"

    # 3) Yasaklı terim taraması (büyük/küçük harf duyarsız)
    serialized_lower = json.dumps(db, ensure_ascii=False).lower()
    for term in FORBIDDEN_TERMS:
        if term.lower() in serialized_lower:
            raise AssertionError(f"Yasaklı terim tespit edildi: {term!r}")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate DB and merge geo_labels")
    parser.add_argument("--src-dir", type=Path, default=DEFAULT_SRC_DIR)
    parser.add_argument("--out", type=Path, default=OUT_DB_PATH)
    args = parser.parse_args()

    db_src = args.src_dir / "demirbogaz_v2_db.json"
    meta_src = args.src_dir / "mega_v2_meta.json"
    if not db_src.is_file() or not meta_src.is_file():
        print(f"[HATA] Kaynak dosya eksik: {db_src} veya {meta_src}", file=sys.stderr)
        return 1

    db = json.loads(db_src.read_text(encoding="utf-8"))
    meta = json.loads(meta_src.read_text(encoding="utf-8"))

    geo_labels = extract_geo_labels(meta)
    db["geo_labels"] = geo_labels

    validate_db(db)

    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(db, ensure_ascii=False, indent=2), encoding="utf-8")

    db_hash = sha256_file(args.out)

    if MANIFEST_PATH.is_file():
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        manifest["dbSha256"] = db_hash
        MANIFEST_PATH.write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
        )

    print(
        f"[OK] DB doğrulandı ve yazıldı: {args.out}\n"
        f"  factions={len(db['factions'])}, major_pois={len(db['major_pois'])}, "
        f"remote_sites={len(db['remote_sites'])}, ag_parks={len(db['ag_parks'])}, "
        f"metro_lines={len(db['metro_lines'])}, metro_stations={len(db['metro_stations'])}, "
        f"micro_pois={len(db['micro_pois'])}, geo_labels={len(db['geo_labels'])}\n"
        f"  dbSha256={db_hash}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
