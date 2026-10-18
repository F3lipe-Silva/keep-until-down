#!/usr/bin/env python3
"""Seed the Appwrite exercise media bucket with two frames per built-in exercise.

Most frames come from yuhonas/free-exercise-db (public domain). A handful of
calisthenics movements that are missing there use small locally generated
schematics. The script is idempotent: files that already exist are skipped.

The Appwrite API key is read from .env.appwrite.local and is never printed.
"""

from __future__ import annotations

import json
import os
import subprocess
import tempfile
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ENV_FILE = ROOT / ".env.appwrite.local"
SOURCE_INDEX = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json"
SOURCE_IMAGE_ROOT = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises"


SOURCE_MAP: dict[str, str | None] = {
    "def_sup_reto": "Barbell_Bench_Press_-_Medium_Grip",
    "def_sup_inc": "Incline_Dumbbell_Press",
    "def_crossover": "Cable_Crossover",
    "def_pec_deck": "Butterfly",
    "def_puxada_alta": "Wide-Grip_Lat_Pulldown",
    "def_remada_curv": "Bent_Over_Barbell_Row",
    "def_remada_baixa": "Seated_Cable_Rows",
    "def_barra_fixa": "Pullups",
    "def_agachamento": "Barbell_Squat",
    "def_leg_press": "Leg_Press",
    "def_extensora": "Leg_Extensions",
    "def_flexora": "Lying_Leg_Curls",
    "def_panturrilha": "Seated_Calf_Raise",
    "def_desenv_halt": "Dumbbell_Shoulder_Press",
    "def_elev_lateral": "Side_Lateral_Raise",
    "def_elev_frontal": "Front_Dumbbell_Raise",
    "def_rosca_direta": "Barbell_Curl",
    "def_rosca_alt": "Dumbbell_Alternate_Bicep_Curl",
    "def_rosca_mart": "Hammer_Curls",
    "def_triceps_pulley": "Triceps_Pushdown",
    "def_triceps_testa": "EZ-Bar_Skullcrusher",
    "def_triceps_corda": "Triceps_Pushdown_-_Rope_Attachment",
    "def_abs_supra": "Crunches",
    "def_abs_infra": "Reverse_Crunch",
    "def_sup_declinado": "Decline_Barbell_Bench_Press",
    "def_sup_maquina": "Machine_Bench_Press",
    "def_crucifixo_halt": "Dumbbell_Flyes",
    "def_crossover_baixo": "Low_Cable_Crossover",
    "def_remada_unilateral": "One-Arm_Dumbbell_Row",
    "def_remada_cavalinho": "T-Bar_Row_with_Handle",
    "def_puxada_neutra": "Close-Grip_Front_Lat_Pulldown",
    "def_pullover_polia": "Straight-Arm_Pulldown",
    "def_stiff": "Stiff-Legged_Barbell_Deadlift",
    "def_terra_romeno": "Romanian_Deadlift",
    "def_afundo_halt": "Dumbbell_Lunges",
    "def_bulgaro": "Split_Squat_with_Dumbbells",
    "def_hack_squat": "Hack_Squat",
    "def_hip_thrust": "Barbell_Hip_Thrust",
    "def_adutora": "Thigh_Adductor",
    "def_abdutora": "Thigh_Abductor",
    "def_panturrilha_em_pe": "Standing_Calf_Raises",
    "def_desenv_militar": "Standing_Military_Press",
    "def_arnold": "Arnold_Dumbbell_Press",
    "def_crucifixo_inverso": "Reverse_Flyes",
    "def_face_pull": "Face_Pull",
    "def_rosca_scott": "Preacher_Curl",
    "def_rosca_inclinada": "Incline_Dumbbell_Curl",
    "def_rosca_polia": "Standing_Biceps_Cable_Curl",
    "def_triceps_frances": "Standing_Dumbbell_Triceps_Extension",
    "def_triceps_coice": "Tricep_Dumbbell_Kickback",
    "def_triceps_barra_v": "Triceps_Pushdown_-_V-Bar_Attachment",
    "def_crunch_polia": "Cable_Crunch",
    "def_elev_pernas_barra": "Hanging_Leg_Raise",
    "def_russian_twist": "Russian_Twist",
    "def_dead_bug": "Dead_Bug",
    "def_pushup": "Pushups",
    "def_pullup": "Pullups",
    "def_chinup": "Chin-Up",
    "def_dips": "Dips_-_Triceps_Version",
    "def_muscleup": "Muscle_Up",
    "def_pistol": None,
    "def_lsit": None,
    "def_plank": "Plank",
    "def_dec_pushup": "Decline_Push-Up",
    "def_handstand_pushup": "Handstand_Push-Ups",
    "def_australian_row": "Inverted_Row",
    "def_body_squat": "Bodyweight_Squat",
    "def_body_lunge": "Bodyweight_Walking_Lunge",
    "def_pike_pushup": None,
    "def_mountain_climber": "Mountain_Climbers",
    "def_hollow_hold": None,
}

FALLBACK_NAMES = {
    "def_pistol": "Agachamento Pistol",
    "def_lsit": "L-Sit",
    "def_pike_pushup": "Flexão Pike",
    "def_hollow_hold": "Hollow Hold",
}


def read_env() -> dict[str, str]:
    if not ENV_FILE.exists():
        raise SystemExit(f"Arquivo ausente: {ENV_FILE}")
    result: dict[str, str] = {}
    for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        result[key.strip()] = value.strip()
    required = [
        "APPWRITE_ENDPOINT",
        "APPWRITE_PROJECT_ID",
        "APPWRITE_API_KEY",
        "APPWRITE_EXERCISE_IMAGES_BUCKET_ID",
    ]
    missing = [key for key in required if not result.get(key)]
    if missing:
        raise SystemExit(f"Configuração Appwrite incompleta: {', '.join(missing)}")
    return result


def run_curl(args: list[str], *, capture: bool = False) -> str:
    completed = subprocess.run(
        ["curl", "-sS", *args],
        check=False,
        text=True,
        stdout=subprocess.PIPE if capture else subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )
    if completed.returncode != 0:
        raise RuntimeError(completed.stderr.strip() or "curl falhou")
    return completed.stdout.strip() if capture else ""


def api_headers(config: dict[str, str]) -> list[str]:
    return [
        "-H",
        f"X-Appwrite-Project: {config['APPWRITE_PROJECT_ID']}",
        "-H",
        f"X-Appwrite-Key: {config['APPWRITE_API_KEY']}",
    ]


def ensure_bucket(config: dict[str, str]) -> None:
    endpoint = config["APPWRITE_ENDPOINT"].rstrip("/")
    bucket = config["APPWRITE_EXERCISE_IMAGES_BUCKET_ID"]
    status = run_curl(
        [
            *api_headers(config),
            "-o",
            os.devnull,
            "-w",
            "%{http_code}",
            f"{endpoint}/storage/buckets/{bucket}",
        ],
        capture=True,
    )
    if status == "200":
        return
    payload = json.dumps(
        {
            "bucketId": bucket,
            "name": "Exercise Images",
            "permissions": ['read("any")'],
            "fileSecurity": False,
            "enabled": True,
            "maximumFileSize": 10485760,
            "allowedFileExtensions": ["jpg", "jpeg", "png", "webp", "gif", "mp4"],
            "compression": "none",
            "encryption": False,
            "antivirus": False,
        }
    )
    status = run_curl(
        [
            "-X",
            "POST",
            *api_headers(config),
            "-H",
            "Content-Type: application/json",
            "--data",
            payload,
            "-o",
            os.devnull,
            "-w",
            "%{http_code}",
            f"{endpoint}/storage/buckets",
        ],
        capture=True,
    )
    if status not in {"201", "409"}:
        raise RuntimeError(f"Falha ao criar bucket Appwrite: HTTP {status}")


def download(url: str, destination: Path) -> None:
    if destination.exists() and destination.stat().st_size > 0:
        return
    request = urllib.request.Request(url, headers={"User-Agent": "KeepUntilDown-media-seeder/1.0"})
    with urllib.request.urlopen(request, timeout=30) as response:
        destination.write_bytes(response.read())


def svg_for(exercise_id: str, name: str, frame: int) -> str:
    # Minimal movement schematics for exercises not represented in the public dataset.
    # Coordinates intentionally exaggerate the movement so the two-frame animation is clear.
    if exercise_id == "def_pistol":
        body = (
            '<circle cx="300" cy="105" r="30"/><path d="M300 135 L300 255 M300 175 L240 220 M300 180 L370 180 '
            'M300 255 L290 385 M300 255 L405 275"/>'
            if frame == 0
            else '<circle cx="260" cy="170" r="30"/><path d="M270 195 L335 245 M300 215 L230 250 M335 245 L285 330 '
            'M335 245 L430 245 M285 330 L330 395"/>'
        )
    elif exercise_id == "def_lsit":
        body = (
            '<circle cx="300" cy="115" r="30"/><path d="M300 145 L300 260 M300 190 L245 285 M300 190 L355 285 '
            'M300 260 L275 370 M300 260 L325 370"/><path class="bar" d="M220 295 L370 295"/>'
            if frame == 0
            else '<circle cx="285" cy="125" r="30"/><path d="M285 155 L285 255 M285 185 L235 295 M285 185 L340 295 '
            'M285 255 L395 255 M285 255 L395 280"/><path class="bar" d="M210 300 L370 300"/>'
        )
    elif exercise_id == "def_pike_pushup":
        body = (
            '<circle cx="255" cy="265" r="27"/><path d="M280 265 L365 165 L465 330 M365 165 L250 330"/>'
            if frame == 0
            else '<circle cx="235" cy="320" r="27"/><path d="M260 300 L350 185 L455 330 M350 185 L250 330"/>'
        )
    else:  # hollow hold
        body = (
            '<circle cx="235" cy="280" r="27"/><path d="M260 280 L350 300 M350 300 L430 335 M285 288 L195 250"/>'
            if frame == 0
            else '<circle cx="230" cy="245" r="27"/><path d="M255 260 Q335 315 410 270 M295 278 L185 205 M390 280 L480 230"/>'
        )

    phase = "INÍCIO" if frame == 0 else "MOVIMENTO"
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480" viewBox="0 0 640 480">
      <rect width="640" height="480" rx="32" fill="#15191d"/>
      <text x="32" y="48" fill="#c5f467" font-family="sans-serif" font-size="20" font-weight="700">{name}</text>
      <text x="32" y="78" fill="#9ca5ad" font-family="sans-serif" font-size="13" font-weight="700">{phase}</text>
      <g fill="none" stroke="#f3f6f8" stroke-width="18" stroke-linecap="round" stroke-linejoin="round">{body}</g>
      <path d="M120 408 H520" stroke="#46505a" stroke-width="4" stroke-linecap="round"/>
      <path d="M505 397 L525 408 L505 419" fill="none" stroke="#c5f467" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>'''


def render_fallback(exercise_id: str, frame: int, destination: Path) -> None:
    name = FALLBACK_NAMES[exercise_id]
    svg_path = destination.with_suffix(".svg")
    svg_path.write_text(svg_for(exercise_id, name, frame), encoding="utf-8")
    subprocess.run(
        ["rsvg-convert", "-w", "640", "-h", "480", "-o", str(destination), str(svg_path)],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )


def upload_file(config: dict[str, str], file_id: str, path: Path) -> str:
    endpoint = config["APPWRITE_ENDPOINT"].rstrip("/")
    bucket = config["APPWRITE_EXERCISE_IMAGES_BUCKET_ID"]
    return run_curl(
        [
            "-X",
            "POST",
            *api_headers(config),
            "-F",
            f"fileId={file_id}",
            "-F",
            f"file=@{path}",
            "-o",
            os.devnull,
            "-w",
            "%{http_code}",
            f"{endpoint}/storage/buckets/{bucket}/files",
        ],
        capture=True,
    )


def main() -> None:
    config = read_env()
    ensure_bucket(config)

    with tempfile.TemporaryDirectory(prefix="keep-until-down-media-") as tmp_raw:
        tmp = Path(tmp_raw)
        index_path = tmp / "exercises.json"
        download(SOURCE_INDEX, index_path)
        source = {item["id"]: item for item in json.loads(index_path.read_text(encoding="utf-8"))}

        uploaded = 0
        skipped = 0
        for exercise_id, source_id in SOURCE_MAP.items():
            for frame in (0, 1):
                if source_id is None:
                    local = tmp / f"{exercise_id}_{frame}.png"
                    render_fallback(exercise_id, frame, local)
                else:
                    entry = source[source_id]
                    images = entry.get("images") or []
                    if len(images) < 2:
                        raise RuntimeError(f"Fonte sem 2 imagens: {source_id}")
                    remote = images[frame]
                    extension = Path(remote).suffix or ".jpg"
                    local = tmp / f"{exercise_id}_{frame}{extension}"
                    download(f"{SOURCE_IMAGE_ROOT}/{remote}", local)

                file_id = f"{exercise_id}_{frame}"
                status = upload_file(config, file_id, local)
                if status == "201":
                    uploaded += 1
                elif status == "409":
                    skipped += 1
                else:
                    raise RuntimeError(f"Falha no upload {file_id}: HTTP {status}")
                print(f"[{uploaded + skipped:03d}/142] {file_id}: {'ok' if status == '201' else 'já existe'}")

    print(f"Concluído: {uploaded} arquivos enviados, {skipped} preservados.")


if __name__ == "__main__":
    main()
