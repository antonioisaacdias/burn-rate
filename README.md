# Burn Rate

Simulador infinito de empresa de tecnologia num mundo procedural hostil. Não existe vitória — existe sobreviver ao próximo ciclo.

Spec: `docs/superpowers/specs/2026-07-01-burn-rate-design.md`

## Dev

Requisitos: Godot 4.5+, gdtoolkit.

- Testes: `godot --headless -s addons/gut/gut_cmdln.gd`
- Lint: `gdformat --check sim tests scripts && gdlint sim tests scripts`
- Playtest headless: `godot --headless -s scripts/playtest.gd -- <seed>`
