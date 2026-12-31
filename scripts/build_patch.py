#!/usr/bin/env python3
"""
Build script for Trine Enchanted Edition Korean Patch (patch8.fbq).

Compiles all .lua files under src/data/ into both 32-bit (.lub) and 64-bit (.x64.lub)
Lua 5.1 bytecode using the game's bundled luac.exe and luac_x64.exe, then packages
them into release/patch8.fbq using archiver.exe.
"""

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path


def find_trine_ee_dir(cli_dir: str | None) -> Path:
    candidates = []
    if cli_dir:
        candidates.append(Path(cli_dir))
    env_dir = os.environ.get("TRINE_EE_DIR")
    if env_dir:
        candidates.append(Path(env_dir))
    candidates.extend([
        Path(r"D:\SteamLibrary\steamapps\common\Trine\_enchanted_edition_"),
        Path(r"C:\Program Files (x86)\Steam\steamapps\common\Trine\_enchanted_edition_"),
        Path(r"C:\Program Files\Steam\steamapps\common\Trine\_enchanted_edition_"),
    ])
    for c in candidates:
        if (c / "tools" / "archiver.exe").exists() and (c / "tools" / "luac_x64.exe").exists():
            return c
    raise FileNotFoundError(
        "Could not locate Trine Enchanted Edition '_enchanted_edition_' directory with tools/. "
        "Pass --game-dir <path> or set TRINE_EE_DIR."
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Build Trine Enchanted Edition Korean patch (patch8.fbq)")
    parser.add_argument("--game-dir", help="Path to Trine/_enchanted_edition_ containing tools/")
    parser.add_argument("--install", action="store_true", help="Also copy built patch8.fbq into the game directory")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    src_root = repo_root / "src"
    build_root = repo_root / "build"
    release_dir = repo_root / "release"
    output_fbq = release_dir / "patch8.fbq"

    ee_dir = find_trine_ee_dir(args.game_dir)
    luac32 = ee_dir / "tools" / "luac.exe"
    luac64 = ee_dir / "tools" / "luac_x64.exe"
    archiver = ee_dir / "tools" / "archiver.exe"

    print(f"Using Trine EE tools from: {ee_dir / 'tools'}")

    if build_root.exists():
        shutil.rmtree(build_root)
    build_root.mkdir(parents=True)
    release_dir.mkdir(parents=True, exist_ok=True)

    lua_files = sorted(src_root.rglob("*.lua"))
    if not lua_files:
        print("ERROR: No .lua files found under src/", file=sys.stderr)
        return 1

    compiled = 0
    for lua_path in lua_files:
        rel = lua_path.relative_to(src_root)
        out_lub32 = (build_root / rel).with_suffix(".lub")
        out_lub64 = (build_root / rel).with_suffix(".x64.lub")
        out_lub32.parent.mkdir(parents=True, exist_ok=True)

        for compiler, out_file in [(luac32, out_lub32), (luac64, out_lub64)]:
            res = subprocess.run(
                [str(compiler), "-s", "-o", str(out_file), str(lua_path)],
                capture_output=True,
                text=True,
            )
            if res.returncode != 0:
                print(f"ERROR compiling {rel} with {compiler.name}:", file=sys.stderr)
                print(res.stderr or res.stdout, file=sys.stderr)
                return 1
        compiled += 1

    print(f"Compiled {compiled} Lua files into {compiled * 2} bytecode files (.lub + .x64.lub).")

    if output_fbq.exists():
        output_fbq.unlink()

    res = subprocess.run(
        [str(archiver), f"-create={output_fbq}", str(build_root)],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0 or not output_fbq.exists():
        print("ERROR packaging patch8.fbq:", file=sys.stderr)
        print(res.stdout, res.stderr, file=sys.stderr)
        return 1

    size_kb = output_fbq.stat().st_size / 1024
    print(f"Built {output_fbq} ({size_kb:.1f} KB)")

    if args.install:
        dest = ee_dir / "patch8.fbq"
        shutil.copy2(output_fbq, dest)
        print(f"Installed to {dest}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
