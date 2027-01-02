---
title: Fórmulas que deberían fallar con elegancia
lang: es-ES
---

# Fórmulas con errores

Cada caso está aislado para ver qué ocurre con el documento cuando LaTeX no entiende la fórmula.
Si esta prueba aborta, el fallo debe decir **qué fórmula** lo causó.

## Paquetes que no están cargados

Química con mhchem: $\ce{H2O}$.

Unidades con siunitx: $\SI{9.81}{m/s^2}$.

## Comando inexistente

Antes de la fórmula rota.

$\noexiste{x}$

Después de la fórmula rota: este párrafo debe salir.

## Llaves sin cerrar

$\frac{1}{2$

Fin.
