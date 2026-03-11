# autoresearch-domingo

**Un fork aplicado del experimento de Karpathy — adaptado a un setup doméstico real con OpenClaw-Domingo.**

---

## Qué es esto

Este repo nació de la pregunta: *¿puedo aplicar la filosofía de autoresearch de Karpathy en mi propia setup, usando mi agente OpenClaw (Domingo) como el "investigador autónomo"?*

La respuesta corta: sí, pero requiere adaptar el concepto a tu hardware y a tu flujo de trabajo concreto.

---

## Origen: el video de Jon Hernández

Jon Hernández mostró en video cómo **Toby Lutke** (CEO de Shopify) le dio a su instancia de OpenClaw el repo de Karpathy, se fue a dormir, y 8 horas después tenía:
- 37 experimentos ejecutados
- +19% de calidad en el modelo
- Modelo resultante: la mitad de tamaño

Jon llama "Clippy" a su propia instancia. La idea clave que transmite:

> "Si tenéis un OpenClaw o un Manus podéis mandar el link de Karpathy y decirle que lo adapte a vuestro proceso."

Este repo es ese proceso, documentado.

---

## Estructura

```
autoresearch-domingo/
│
├── sesiones/
│   └── 2026-03-11-automejora.txt       ← transcripción completa de la sesión de trabajo
│
├── 1-karpathy-autoresearch/            ← el repo original de Karpathy (sin modificar)
│   ├── prepare.py                      ← NO MODIFICAR: data pipeline + evaluación fija
│   ├── train.py                        ← el archivo que modifica el agente
│   ├── program.md                      ← instrucciones para el agente autónomo
│   ├── pyproject.toml                  ← dependencias (uv)
│   └── README.md                       ← readme original de Karpathy
│
├── 2-openclaw-domingo/                 ← adaptación a OpenClaw-Domingo
│   ├── 10-AUTORESEARCH-CONEXION.md    ← explicación simple: las 3 capas
│   └── workspace-experiments/
│       ├── SOUL.md                     ← versión mejorada (4 experimentos)
│       ├── USER.md                     ← contexto real de Jose
│       └── results.tsv                ← log del mini-loop (keep/discard)
│
└── 3-v2-ubuntu-rtx3090/               ← VERSIÓN EXPERIMENTAL: GPU remota
    ├── PLAN.md                         ← plan detallado + consideraciones
    ├── train-rtx3090.py               ← train.py adaptado para 24GB VRAM
    ├── run-remote.sh                   ← ejecuta el experimento en Ubuntu vía SSH
    └── cleanup-ubuntu.sh              ← limpia Ubuntu después del experimento
```

---

## Las dos versiones

### V1 — Mini-loop con el workspace de Domingo (ejecutado)

**Hardware:** Lenovo (CPU only)
**Objetivo:** Demostrar el patrón keep/discard aplicado a SOUL.md
**Resultado:** 4 experimentos, 3 kept, 1 discard — workspace mejorado

Ver: `2-openclaw-domingo/workspace-experiments/results.tsv`

### V2 — Autoresearch real con RTX 3090 (experimental, pendiente)

**Hardware:** Ubuntu con RTX 3090 (24GB VRAM) — accedida vía SSH desde Lenovo
**Objetivo:** Ejecutar el loop original de Karpathy con GPU real
**Constraint:** Todo el código vive en Lenovo. Ubuntu solo presta la GPU.

Ver: `3-v2-ubuntu-rtx3090/PLAN.md`

---

## Setup del repo original

```bash
# En la carpeta 1-karpathy-autoresearch/
uv sync
uv run prepare.py       # descarga datos y tokenizer (~2 min)
uv run train.py         # experimento manual (~5 min)
```

**Requiere:** NVIDIA GPU, Python 3.10+, uv

---

## Sesiones documentadas

| Fecha | Archivo | Qué pasó |
|-------|---------|----------|
| 2026-03-11 | `sesiones/2026-03-11-automejora.txt` | Primera sesión: explicación + mini-loop en workspace de Domingo |

---

*Basado en [karpathy/autoresearch](https://github.com/karpathy/autoresearch) — MIT License*
*Adaptación por Jose para OpenClaw-Domingo — Santa Cruz de Tenerife, 2026*
