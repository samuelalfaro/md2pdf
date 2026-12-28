---
title: "Laboratorio de enlaces"
lang: es-ES
toc: true
---

# Enlaces en el cuerpo

Un [enlace sencillo](https://example.org) entre palabras, otro [con varias palabras y descendentes: jugar, página, ypsilon](https://example.org/ruta?x=1&y=2), y dos [enlaces](https://example.org/a) [consecutivos](https://example.org/b).

Un enlace **[en negrita](https://example.org/negrita)**, uno *[en cursiva](https://example.org/cursiva)*, uno [con **negrita** y *cursiva* mezcladas](https://example.org/mixto) y otro con [texto ~~tachado~~](https://example.org/tachado).

Enlace [con caracteres: áéíóú, ñ, αβγ, ሰላም](https://example.org/unicode), [con emoji 🔗](https://example.org/emoji) y [con `código inline`](https://example.org/code).

Un enlace largo, pensado para romperse entre líneas en A4: [este es un enlace deliberadamente extenso, con bastantes palabras y varios descendentes, para comprobar si el subrayado continúa cuando el texto salta de una línea a otra sin alterar la composición](https://example.org/enlace-muy-largo).

URL automática: <https://example.org/ruta/larga?uno=1&dos=2>.

Correo automático: <correo@example.org>.

URL literal sin sintaxis de enlace: https://example.org/no-autolink.

# Referencias y títulos

Enlace [por referencia][ref-general], [por referencia abreviada][] y [por referencia implícita].

[ref-general]: https://example.org/referencia "Título del enlace de referencia"
[por referencia abreviada]: https://example.org/abreviada
[por referencia implícita]: https://example.org/implicita

Enlace [con título emergente](https://example.org/titulo "Título opcional") y [con fragmento](#encabezado-con-enlace).

## Encabezado con [enlace](https://example.org/en-titulo)

Enlace interno al [encabezado con enlace](#encabezado-con-enlace) y [volver al inicio](#enlaces-en-el-cuerpo).

# Bloques y estructuras

- Lista con [enlace](https://example.org/lista).
- Lista con **[enlace destacado](https://example.org/lista-negrita)** y texto posterior.

1. Numerada con [enlace](https://example.org/numerada).
2. Numerada con [referencia][ref-general].

Término con [enlace](https://example.org/termino)
:   Definición que incluye [otro enlace](https://example.org/definicion).

> Cita con [enlace](https://example.org/cita), incluso **[destacado](https://example.org/cita-negrita)**.

| Contexto | Enlace |
|:--|:--|
| Tabla simple | [Abrir](https://example.org/tabla) |
| Unicode | [Café, ñ, α](https://example.org/tabla-unicode) |
| URL larga | [Enlace de varias palabras que puede envolver dentro de la celda](https://example.org/tabla-larga) |

# Casos que NO deben subrayarse

Código inline: `https://example.org` y `` `[enlace](https://example.org)` ``.

```markdown
[Enlace que es código](https://example.org)
<https://example.org>
```

Texto normal con *cursiva*, **negrita** y ~~tachado~~: ninguno debería adquirir subrayado.

---

Después de la regla horizontal: [último enlace](https://example.org/final).
