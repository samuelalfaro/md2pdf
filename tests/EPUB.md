---
title: "Cuaderno digital"
lang: es-ES
---

# Lectura en movimiento

Un documento que conserva su voz al cambiar de pantalla. El mismo Markdown
sirve para imprimir en papel y para leer en un libro electrónico, sin
sacrificar la **estructura** ni el *ritmo tipográfico*.

## El club tipográfico

- Abyssinica SIL para los títulos.
- Fira Sans para el cuerpo, con negritas y cursivas.
- Ubuntu Mono para código.
- OpenMoji y UnifontEx para ampliar la cobertura.

Una pequeña prueba de cobertura: griego αβγ, cirílico Привет,
etiópico ሰላም, CJK 漢字, y un emoji 🛠️.

[Ir a la prueba de código](#codigo) o consultar la [documentación de Pandoc](https://pandoc.org/).

# Tablas

| Material | Cantidad | Estado |
|:--|--:|:--|
| Papel verjurado | 250 | Disponible |
| Tinta negra | 4 | Reservada |
| Tipos de plomo | 36 | En uso |
| Cuaderno | 12 | Disponible |

La tabla debe adaptarse al ancho del lector: una misma página puede ocupar una
pantalla pequeña, una tableta o un monitor de sobremesa.

# Código {#codigo}

El texto técnico también tiene que ser legible al aumentar la fuente del
lector. El código en línea `System.out.println()` conserva su familia propia.

```java
// Una pequeña prueba del lexer JAVA.
public class Cuaderno {
    public static void main(String[] args) {
        String mensaje = "Una línea deliberadamente larga que se reajusta a la pantalla sin perder su texto original.";
        System.out.println(mensaje);
    }
}
```

[Volver a la introducción](#lectura-en-movimiento).
