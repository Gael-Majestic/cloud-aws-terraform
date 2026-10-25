"""Regenerate the inputs/outputs tables in each module README from variables.tf and outputs.tf.

The tables sit between <!-- BEGIN_TF_DOCS --> and <!-- END_TF_DOCS --> markers; CI checks that
running this script changes nothing, so the documentation cannot drift from the code.
"""

import re
import sys
from pathlib import Path

BLOCK = re.compile(r'^(variable|output) "([^"]+)" \{\n(.*?)^\}', re.S | re.M)


def field(body: str, name: str) -> str | None:
    match = re.search(rf"^  {name}\s*=\s*(.+)$", body, re.M)
    return match.group(1).strip() if match else None


def table(module: Path) -> str:
    rows_in, rows_out = [], []
    for kind, name, body in BLOCK.findall((module / "variables.tf").read_text(encoding="utf8")):
        desc = (field(body, "description") or "").strip('"').replace("\\\"", '"')
        default = field(body, "default")
        required = "yes" if default is None else "no"
        rows_in.append(f"| `{name}` | {desc} | `{field(body, 'type')}` | {'' if default is None else f'`{default}`'} | {required} |")
    for kind, name, body in BLOCK.findall((module / "outputs.tf").read_text(encoding="utf8")):
        rows_out.append(f"| `{name}` | {(field(body, 'description') or '').strip(chr(34))} |")
    return "\n".join(
        ["## Inputs", "", "| Name | Description | Type | Default | Required |", "|---|---|---|---|---|", *rows_in,
         "", "## Outputs", "", "| Name | Description |", "|---|---|", *rows_out]
    )


def main() -> int:
    changed = []
    for module in sorted(Path("modules").iterdir()):
        readme = module / "README.md"
        text = readme.read_text(encoding="utf8")
        new = re.sub(r"<!-- BEGIN_TF_DOCS -->.*<!-- END_TF_DOCS -->",
                     f"<!-- BEGIN_TF_DOCS -->\n{table(module)}\n<!-- END_TF_DOCS -->", text, flags=re.S)
        if new != text:
            readme.write_text(new, encoding="utf8")
            changed.append(str(readme))
    if changed and "--check" in sys.argv:
        print("documentation was out of date:", *changed, sep="\n  ")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
