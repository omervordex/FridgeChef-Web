#!/usr/bin/env python3
"""Generate original FridgeChef GLB food prototypes.

These meshes are authored for this project. They are not third-party scans
and are not loaded from external URLs.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "recipe_3d" / "models"


def _align4(n: int) -> int:
    return (n + 3) & ~3


def _pack_glb(gltf: dict, binary: bytes) -> bytes:
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * (_align4(len(json_bytes)) - len(json_bytes))
    binary += b"\x00" * (_align4(len(binary)) - len(binary))
    total = 12 + 8 + len(json_bytes) + 8 + len(binary)
    header = struct.pack("<4sII", b"glTF", 2, total)
    json_chunk = struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes
    bin_chunk = struct.pack("<I4s", len(binary), b"BIN\x00") + binary
    return header + json_chunk + bin_chunk


class MeshBuilder:
    def __init__(self) -> None:
        self.positions: list[float] = []
        self.normals: list[float] = []
        self.indices: list[int] = []

    def add_vertex(self, p: tuple[float, float, float], n: tuple[float, float, float]) -> int:
        idx = len(self.positions) // 3
        self.positions.extend(p)
        length = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1.0
        self.normals.extend((n[0] / length, n[1] / length, n[2] / length))
        return idx

    def add_triangle(self, a: int, b: int, c: int) -> None:
        # glTF / Three.js front faces use counter-clockwise winding.
        self.indices.extend((a, c, b))


def cylinder(
    radius: float,
    height: float,
    y: float,
    segments: int = 48,
    top_radius: float | None = None,
) -> MeshBuilder:
    mesh = MeshBuilder()
    top_r = radius if top_radius is None else top_radius
    half = height / 2
    # side
    for i in range(segments):
        a0 = (i / segments) * math.tau
        a1 = ((i + 1) / segments) * math.tau
        x0, z0 = math.cos(a0), math.sin(a0)
        x1, z1 = math.cos(a1), math.sin(a1)
        n0 = (x0, 0.0, z0)
        n1 = (x1, 0.0, z1)
        v0 = mesh.add_vertex((x0 * radius, y - half, z0 * radius), n0)
        v1 = mesh.add_vertex((x1 * radius, y - half, z1 * radius), n1)
        v2 = mesh.add_vertex((x1 * top_r, y + half, z1 * top_r), n1)
        v3 = mesh.add_vertex((x0 * top_r, y + half, z0 * top_r), n0)
        mesh.add_triangle(v0, v1, v2)
        mesh.add_triangle(v0, v2, v3)
    # top cap
    center_top = mesh.add_vertex((0.0, y + half, 0.0), (0.0, 1.0, 0.0))
    ring = []
    for i in range(segments):
        a = (i / segments) * math.tau
        ring.append(
            mesh.add_vertex(
                (math.cos(a) * top_r, y + half, math.sin(a) * top_r),
                (0.0, 1.0, 0.0),
            )
        )
    for i in range(segments):
        mesh.add_triangle(center_top, ring[i], ring[(i + 1) % segments])
    # bottom cap
    center_bot = mesh.add_vertex((0.0, y - half, 0.0), (0.0, -1.0, 0.0))
    ring_b = []
    for i in range(segments):
        a = (i / segments) * math.tau
        ring_b.append(
            mesh.add_vertex(
                (math.cos(a) * radius, y - half, math.sin(a) * radius),
                (0.0, -1.0, 0.0),
            )
        )
    for i in range(segments):
        mesh.add_triangle(center_bot, ring_b[(i + 1) % segments], ring_b[i])
    return mesh


def sphere(
    radius: float,
    center: tuple[float, float, float],
    stacks: int = 18,
    slices: int = 28,
    scale: tuple[float, float, float] = (1.0, 1.0, 1.0),
) -> MeshBuilder:
    mesh = MeshBuilder()
    grid: list[list[int]] = []
    for i in range(stacks + 1):
        v = i / stacks
        phi = v * math.pi
        row = []
        for j in range(slices + 1):
            u = j / slices
            theta = u * math.tau
            nx = math.sin(phi) * math.cos(theta)
            ny = math.cos(phi)
            nz = math.sin(phi) * math.sin(theta)
            px = center[0] + nx * radius * scale[0]
            py = center[1] + ny * radius * scale[1]
            pz = center[2] + nz * radius * scale[2]
            row.append(mesh.add_vertex((px, py, pz), (nx / scale[0], ny / scale[1], nz / scale[2])))
        grid.append(row)
    for i in range(stacks):
        for j in range(slices):
            a = grid[i][j]
            b = grid[i][j + 1]
            c = grid[i + 1][j]
            d = grid[i + 1][j + 1]
            mesh.add_triangle(a, c, b)
            mesh.add_triangle(b, c, d)
    return mesh


def torus(
    radius: float,
    tube: float,
    y: float,
    radial: int = 36,
    tubular: int = 18,
) -> MeshBuilder:
    mesh = MeshBuilder()
    grid: list[list[int]] = []
    for i in range(radial + 1):
        u = (i / radial) * math.tau
        row = []
        for j in range(tubular + 1):
            v = (j / tubular) * math.tau
            cx, cz = math.cos(u), math.sin(u)
            px = (radius + tube * math.cos(v)) * cx
            py = y + tube * math.sin(v)
            pz = (radius + tube * math.cos(v)) * cz
            nx = math.cos(v) * cx
            ny = math.sin(v)
            nz = math.cos(v) * cz
            row.append(mesh.add_vertex((px, py, pz), (nx, ny, nz)))
        grid.append(row)
    for i in range(radial):
        for j in range(tubular):
            a = grid[i][j]
            b = grid[i + 1][j]
            c = grid[i][j + 1]
            d = grid[i + 1][j + 1]
            mesh.add_triangle(a, b, c)
            mesh.add_triangle(c, b, d)
    return mesh


def merge(meshes: list[tuple[MeshBuilder, int]]) -> tuple[MeshBuilder, list[tuple[int, int, int]]]:
    """Return a combined mesh plus (indexStart, indexCount, materialIndex) ranges."""
    combined = MeshBuilder()
    ranges: list[tuple[int, int, int]] = []
    for mesh, material in meshes:
        vertex_offset = len(combined.positions) // 3
        index_start = len(combined.indices)
        combined.positions.extend(mesh.positions)
        combined.normals.extend(mesh.normals)
        combined.indices.extend(i + vertex_offset for i in mesh.indices)
        ranges.append((index_start, len(mesh.indices), material))
    return combined, ranges


def build_glb(meshes: list[tuple[MeshBuilder, int]], materials: list[dict]) -> bytes:
    combined, ranges = merge(meshes)
    pos = struct.pack(f"<{len(combined.positions)}f", *combined.positions)
    nrm = struct.pack(f"<{len(combined.normals)}f", *combined.normals)
    xs = combined.positions[0::3]
    ys = combined.positions[1::3]
    zs = combined.positions[2::3]

    binary = bytearray()

    def append_blob(data: bytes) -> int:
        pad = _align4(len(binary)) - len(binary)
        binary.extend(b"\x00" * pad)
        offset = len(binary)
        binary.extend(data)
        return offset

    pos_off = append_blob(pos)
    nrm_off = append_blob(nrm)
    buffer_views = [
        {"buffer": 0, "byteOffset": pos_off, "byteLength": len(pos), "target": 34962},
        {"buffer": 0, "byteOffset": nrm_off, "byteLength": len(nrm), "target": 34962},
    ]
    accessors = [
        {
            "bufferView": 0,
            "componentType": 5126,
            "count": len(combined.positions) // 3,
            "type": "VEC3",
            "min": [min(xs), min(ys), min(zs)],
            "max": [max(xs), max(ys), max(zs)],
        },
        {
            "bufferView": 1,
            "componentType": 5126,
            "count": len(combined.normals) // 3,
            "type": "VEC3",
        },
    ]
    primitives = []
    for start, count, material in ranges:
        slice_idx = combined.indices[start : start + count]
        packed = struct.pack(f"<{len(slice_idx)}I", *slice_idx)
        off = append_blob(packed)
        accessors.append(
            {
                "bufferView": len(buffer_views),
                "componentType": 5125,
                "count": len(slice_idx),
                "type": "SCALAR",
            }
        )
        buffer_views.append(
            {"buffer": 0, "byteOffset": off, "byteLength": len(packed), "target": 34963}
        )
        primitives.append(
            {
                "attributes": {"POSITION": 0, "NORMAL": 1},
                "indices": len(accessors) - 1,
                "material": material,
            }
        )

    gltf = {
        "asset": {"version": "2.0", "generator": "FridgeChef original prototype"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0}],
        "meshes": [{"primitives": primitives}],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(binary)}],
    }
    return _pack_glb(gltf, bytes(binary))


def pbr(name: str, color: list[float], roughness: float, metalness: float = 0.0) -> dict:
    return {
        "name": name,
        "pbrMetallicRoughness": {
            "baseColorFactor": color,
            "metallicFactor": metalness,
            "roughnessFactor": roughness,
        },
    }


def plated_dish() -> bytes:
    plate = cylinder(1.15, 0.08, 0.04, segments=56, top_radius=1.22)
    rim = torus(1.12, 0.045, 0.09)
    rice = sphere(0.42, (0.0, 0.28, 0.0), scale=(1.15, 0.55, 1.05))
    protein = sphere(0.28, (0.18, 0.42, 0.05), scale=(1.2, 0.7, 0.9))
    garnish = sphere(0.08, (-0.22, 0.46, 0.16), scale=(1.4, 0.4, 1.0))
    materials = [
        pbr("ceramic", [0.93, 0.90, 0.84, 1.0], 0.38),
        pbr("rim", [0.78, 0.74, 0.66, 1.0], 0.32),
        pbr("rice", [0.93, 0.88, 0.74, 1.0], 0.72),
        pbr("protein", [0.62, 0.38, 0.22, 1.0], 0.55),
        pbr("herb", [0.42, 0.52, 0.34, 1.0], 0.6),
    ]
    return build_glb(
        [(plate, 0), (rim, 1), (rice, 2), (protein, 3), (garnish, 4)],
        materials,
    )


def bowl_meal() -> bytes:
    bowl = cylinder(0.72, 0.42, 0.28, segments=48, top_radius=0.95)
    soup = cylinder(0.78, 0.04, 0.46, segments=40)
    dumpling_a = sphere(0.16, (-0.18, 0.52, 0.08), scale=(1.1, 0.8, 1.0))
    dumpling_b = sphere(0.15, (0.2, 0.51, -0.1), scale=(1.0, 0.75, 1.15))
    herb = sphere(0.07, (0.02, 0.58, 0.18), scale=(1.5, 0.35, 1.0))
    materials = [
        pbr("bowl", [0.55, 0.42, 0.32, 1.0], 0.45),
        pbr("broth", [0.72, 0.48, 0.22, 1.0], 0.28),
        pbr("dumpling", [0.90, 0.82, 0.64, 1.0], 0.5),
        pbr("dumpling2", [0.86, 0.76, 0.58, 1.0], 0.52),
        pbr("herb", [0.38, 0.50, 0.32, 1.0], 0.58),
    ]
    return build_glb(
        [(bowl, 0), (soup, 1), (dumpling_a, 2), (dumpling_b, 3), (herb, 4)],
        materials,
    )


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    plated = OUT / "plated_dish.glb"
    bowl = OUT / "bowl_meal.glb"
    plated.write_bytes(plated_dish())
    bowl.write_bytes(bowl_meal())
    print(f"wrote {plated} ({plated.stat().st_size} bytes)")
    print(f"wrote {bowl} ({bowl.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
