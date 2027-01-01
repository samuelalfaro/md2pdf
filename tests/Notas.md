---
title: Prueba de estrés de notas al pie
lang: es-ES
---

# Notas al pie: prueba de estrés

## 1. Lo básico

Una nota sencilla.[^simple] Otra con formato interno.[^formato] Una en línea^[Esta nota está escrita dentro del propio párrafo.] y la siguiente, pegada a la puntuación,[^coma], o antes de un punto.[^punto]

[^simple]: Texto de la nota.
[^formato]: Con *cursiva*, **negrita**, `código en línea` y un [enlace](https://example.org/nota).
[^coma]: Tras una coma.
[^punto]: Antes del punto final.

## 2. Muchas notas en una misma página

La primera[^m1] la segunda[^m2] la tercera[^m3] la cuarta[^m4] la quinta[^m5] la sexta[^m6] la séptima[^m7]
la octava[^m8] la novena[^m9] la décima[^m10] la undécima[^m11] la duodécima[^m12].

[^m1]: Nota 1.
[^m2]: Nota 2.
[^m3]: Nota 3.
[^m4]: Nota 4.
[^m5]: Nota 5.
[^m6]: Nota 6.
[^m7]: Nota 7.
[^m8]: Nota 8.
[^m9]: Nota 9 (último número de una cifra).
[^m10]: Nota 10 (primer número de dos cifras).
[^m11]: Nota 11.
[^m12]: Nota 12.

## 3. Nota larga, de varios párrafos

Este párrafo lleva una nota muy larga.[^larga] Después del marcador hay más texto para comprobar que el cuerpo sigue después de la nota.

[^larga]: Primer párrafo de la nota, bastante extenso, con el fin de que ocupe varias líneas en el pie de página y se vea cómo se reparte el espacio con el cuerpo del texto cuando la nota compite por él.

    Segundo párrafo de la misma nota. Debe conservar la sangría y el interlineado propios de un pie de página.

    - un elemento de lista dentro de la nota
    - otro elemento

    Tercer párrafo, ya corto.

## 4. Con código dentro

Una nota que contiene un bloque de código.[^codigo]

[^codigo]: Ejemplo en una nota:

        def f(x):
            return x * 2   # una línea bastante larga para probar el ajuste del código dentro de un pie de página

    Y texto tras el bloque.

## 5. Con fórmulas dentro

Una nota con fórmula en línea y en bloque.[^mates]

[^mates]: Se cumple $\sum_{k=1}^{n}k=\frac{n(n+1)}{2}$ y, además,

    $$\int_0^1 x^2\,dx=\frac13$$

## 6. En contextos delicados

### Un título con nota[^titulo]

[^titulo]: Las notas en títulos suelen romper el índice y los marcadores del PDF.

Una lista con notas:

1. Primer elemento.[^lista1]
2. Segundo elemento.[^lista2]

[^lista1]: Nota desde una lista numerada.
[^lista2]: Otra nota desde la misma lista.

> Una cita con nota.[^cita] La cita sigue.

[^cita]: Nota desde una cita.

Término
:   Definición con nota.[^def]

[^def]: Nota desde una lista de definiciones.

### En una tabla

| Concepto | Detalle |
|---|---|
| Uno[^t1] | Primera celda con nota |
| Dos | Segunda celda con nota[^t2] |

[^t1]: Nota desde la primera columna.
[^t2]: Nota desde la segunda columna.

### Dentro de un enlace y de un formato

Un [enlace con nota[^enl] en medio](https://example.org/enlace) y **negrita con nota[^neg]** y `código`[^cod].

Con `MD_LINK_COPY=1` las palabras primera y última del enlace se componen en una caja:
un [enlace con nota al final[^finlink]](https://example.org/ultima), un [enlace[^primlink] con la nota en la primera palabra](https://example.org/primera)
y un [enlace[^una]](https://example.org/una-palabra) de una sola palabra.

[^finlink]: Nota en la última palabra de un enlace.
[^primlink]: Nota en la primera palabra de un enlace.
[^una]: Nota en un enlace de una sola palabra.

[^enl]: Nota dentro del texto de un enlace.
[^neg]: Nota dentro de negrita.
[^cod]: Nota pegada a código en línea.

### Con emoji y caracteres raros

Emoji en la nota.[^emoji] Y un marcador tras un emoji 🙂[^tras]

[^emoji]: La nota lleva emoji 🙂🚀 y símbolos ∑ ≤ → ñ ü.
[^tras]: Nota tras un emoji.

## 7. Notas que cruzan de página

Los párrafos siguientes empujan una nota larga hacia el final de la página.

Párrafo de relleno número 1. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 2. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 3. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 4. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 5. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 6. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 7. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 8. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 9. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 10. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 11. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 12. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 13. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Párrafo de relleno número 14. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.

Este párrafo debería quedar cerca del final de una página y lleva una nota larga.[^corte] Más texto tras la nota.

[^corte]: Esta nota es deliberadamente larga para obligar a LaTeX a partirla entre dos páginas. Sigue y sigue con frases que no dicen nada, pero que ocupan espacio: lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.

## 8. Fin

Última nota del documento.[^fin]

[^fin]: La numeración debe llegar aquí sin saltos ni repeticiones.
