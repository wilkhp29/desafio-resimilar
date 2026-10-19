#!/usr/bin/env python3
"""Generate Flutter design constants from the supplied DTCG token files."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOKEN_DIR = ROOT / "assets" / "design-tokens"


def read(name):
    return json.loads((TOKEN_DIR / name).read_text())


def flatten(node, prefix=""):
    for key, value in node.items():
        path = f"{prefix}/{key}" if prefix else key
        if not isinstance(value, dict):
            continue
        if "$value" in value:
            yield path, value
        else:
            yield from flatten(value, path)


def camel(value):
    parts = re.split(r"[-_]", value)
    return parts[0] + "".join(part.title() for part in parts[1:])


def dart_double(value):
    rendered = f"{float(value):g}"
    return rendered if "." in rendered else rendered + ".0"


primitives = read("Tokens_Primitives_Value_2026-10-16.json")
semantic = read("Tokens_Semantic_Light_2026-10-16.json")
text_styles = read("text-styles.json")["text"]
font_values = {
    camel(path.split("/")[-1]): str(token["$value"])
    for path, token in flatten(primitives)
    if path.startswith("font/")
}
colors = [(camel(path.split("/")[-1]), token["$value"]["hex"].lstrip("#"))
          for path, token in flatten(semantic) if path.startswith("color/")]
spaces = [(camel(path.split("/")[-1]), token["$value"])
          for path, token in flatten(semantic) if path.startswith("space/")]
radii = [(camel(path.split("/")[-1]), token["$value"])
         for path, token in flatten(semantic) if path.startswith("radius/")]
sizes = [(camel(path.split("/")[-1]), token["$value"])
        for path, token in flatten(semantic) if path.startswith("size/")]
border_widths = [(camel(path.split("/")[-1]), token["$value"])
                 for path, token in flatten(semantic) if path.startswith("border/")]
opacities = [(camel(path.split("/")[-1]), token["$value"] / 100)
             for path, token in flatten(semantic) if path.startswith("opacity/")]

out = ["// GENERATED FILE. Run python3 tool/generate_tokens.py.",
       "import 'package:flutter/material.dart';", "", "abstract final class AppColors {"]
out.extend(f"  static const {name} = Color(0xFF{color});" for name, color in colors)
out.extend(["}", "", "abstract final class AppSpace {"])
out.extend(f"  static const {name} = {dart_double(value)};" for name, value in spaces)
out.extend(["}", "", "abstract final class AppRadius {"])
out.extend(f"  static const {name} = {dart_double(value)};" for name, value in radii)
out.extend(["}", "", "abstract final class AppSize {"])
out.extend(f"  static const {name} = {dart_double(value)};" for name, value in sizes)
out.extend(["}", "", "abstract final class AppBorder {"])
out.extend(f"  static const {name} = {dart_double(value)};" for name, value in border_widths)
out.extend(["}", "", "abstract final class AppOpacity {"])
out.extend(f"  static const {name} = {value:g};" for name, value in opacities)
out.extend(["}", "", "abstract final class AppType {"])
for name, value in font_values.items():
    if name.startswith("fontFamily"):
        out.append(f"  static const {name} = '{value}';")
out.extend(["  static const Map<String, TextStyle> styles = {"])
for name, entry in text_styles.items():
    value = entry["$value"]
    size_key = camel(value["fontSize"].strip("{}").split(".")[-1])
    line_key = camel(value["lineHeight"].strip("{}").split(".")[-1])
    family_ref = value["fontFamily"].strip("{}").split(".")[-1]
    weight_ref = value["fontWeight"].strip("{}").split(".")[-1]
    size = float(font_values[size_key])
    line_height = float(font_values[line_key])
    weight = {"font-weight-regular": "w400", "font-weight-semibold": "w600"}.get(weight_ref, "w700")
    family = "Literata" if "letter" in family_ref else "Figtree"
    out.append(f"    '{name}': TextStyle(fontFamily: '{family}', fontSize: {dart_double(size)}, height: {dart_double(line_height / size)}, fontWeight: FontWeight.{weight}),")
out.extend(["  };", "}", ""])
target = ROOT / "lib" / "core" / "design" / "app_tokens.g.dart"
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text("\n".join(out))
print(f"Generated {len(colors)} semantic colors, {len(spaces)} spacing tokens, {len(text_styles)} text styles, radii, sizes and opacities.")
