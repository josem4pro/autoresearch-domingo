# autoresearch × OpenClaw-Domingo — La Conexión

**Para qué sirve este documento:** Entender qué es autoresearch, por qué importa, y cómo conecta con tu instancia de OpenClaw (Domingo).

---

## Las tres capas que Jon explica en el video

```
┌─────────────────────────────────────────────────────────┐
│  CAPA 1: autoresearch (Karpathy)                        │
│  → Un agente de IA modifica código cada 5 min          │
│  → Entrena, mide si mejoró, guarda o descarta          │
│  → Loop infinito = "científico autónomo"               │
│  → Repo: /home/jose/Repositorios/autoresearch          │
├─────────────────────────────────────────────────────────┤
│  CAPA 2: OpenClaw = "plataforma de agentes"            │
│  → Agente que vive en tu computadora                   │
│  → Se controla desde Telegram/WhatsApp                 │
│  → Tiene "skills" instalables                          │
│  → Tu instancia = Domingo (@Domingo_Noviembre_bot)     │
├─────────────────────────────────────────────────────────┤
│  CAPA 3: La conexión (lo que hace Jon con "Clippy")    │
│  → Clippy = nombre del agente personal de Jon          │
│  → Jon le instaló la "skill de automejora"             │
│  → Ahora Clippy mejora sus propias skills cada noche   │
│  → Toby Lutke hizo lo mismo con la skill QMD → +19%   │
└─────────────────────────────────────────────────────────┘
```

**Frase de Jon:**
> "Si tenéis un OpenClaw o un Manus podéis mandar el link de Karpathy y decirle que lo adapte a vuestro proceso."

Eso es exactamente lo que podemos hacer con Domingo.

---

## Qué es autoresearch en palabras simples

Imagina que tienes un científico que:
1. Hace un experimento (modifica el código de entrenamiento de un modelo)
2. Mide el resultado (¿el modelo mejoró o empeoró?)
3. Si mejoró → guarda el cambio
4. Si empeoró → lo descarta y prueba otra cosa
5. Vuelve al paso 1... para siempre, mientras tú duermes

El repo de Karpathy hace esto literalmente con modelos de lenguaje pequeños. Cada experimento tarda 5 minutos. En 8 horas de sueño → ~96 experimentos. Toby Lutke lo ejecutó y su agente hizo 37 experimentos, logró +19% de calidad con un modelo que es la mitad de tamaño.

**La clave no es el ML.** La clave es el patrón:
- `modificar → medir → keep/discard → repetir`

Este patrón funciona para CUALQUIER proceso mejorable.

---

## La analogía con Domingo

| autoresearch (Karpathy) | Nuestro ejercicio con Domingo |
|------------------------|-------------------------------|
| `train.py` | `SOUL.md` de Domingo |
| `val_bpb` (métrica) | Calidad de respuesta en tarea concreta |
| Agente modifica código | Claude Code modifica `SOUL.md` |
| 5 min de entrenamiento | Test: enviar mensaje y medir respuesta |
| Keep si mejora | Commit, discard → git reset |
| `results.tsv` | `results.tsv` en el workspace |

**SOUL.md** es el "alma" de Domingo: define su personalidad, cómo habla, cómo piensa. Es literalmente el equivalente al `train.py` de Karpathy — el único archivo que se modifica en los experimentos.

---

## Por qué este ejercicio y no el autoresearch "real"

El autoresearch original requiere GPU CUDA para entrenar modelos (Ubuntu tiene la RTX 3090 ocupada con Qwen 35B, el cerebro de Domingo). No queremos interferir.

Pero el concepto aplica perfectamente a mejorar el workspace de Domingo:
- El workspace es su "modelo"
- SOUL.md es su `train.py`
- Una tarea de prueba concreta es su `evaluate_bpb`
- El loop keep/discard es idéntico

---

## El loop de mejora aplicado a Domingo

```
LOOP:
  1. Leer SOUL.md actual
  2. Proponer mejora concreta (un párrafo, un cambio de tono, una regla nueva)
  3. Aplicar el cambio
  4. Test: enviar mensaje a Domingo por Telegram y observar respuesta
  5. ¿Mejor? → git commit (keep)
     ¿Igual o peor? → git reset HEAD~1 (discard)
  6. Registrar en results.tsv
  7. Volver al paso 1
```

Los experimentos están en: `/home/jose/.openclaw/workspace/results.tsv`

---

## Archivos clave

| Archivo | Rol |
|---------|-----|
| `/home/jose/Repositorios/autoresearch/train.py` | Referencia: el único archivo modificable en el loop original |
| `/home/jose/Repositorios/autoresearch/program.md` | Referencia: instrucciones para el agente autónomo |
| `/home/jose/.openclaw/workspace/SOUL.md` | Target: lo que mejoramos iterativamente (≡ train.py) |
| `/home/jose/.openclaw/workspace/results.tsv` | Log de experimentos |
| `/home/jose/.openclaw/openclaw.json` | Config de Domingo (modelo, canal Telegram, etc.) |

---

## Estado actual de Domingo

- **Corriendo:** Lenovo (gateway) ↔ Ubuntu RTX 3090 (Qwen 3.5 35B)
- **Canal:** Telegram @Domingo_Noviembre_bot
- **Skills instaladas:** audio, LLM, Telegram (built-in)
- **Sin skills personalizadas aún** — este ejercicio es el primer paso

---

*Creado: 2026-03-11*
*Contexto: Video de Jon Hernández sobre autoresearch de Karpathy*
