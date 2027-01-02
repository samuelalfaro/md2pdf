---
lang: es
---

# Solicitud de inscripción

> Ejemplo de Formulario

Escribe `[[____]]` en el Markdown y md2pdf v5 lo convierte en un campo
que se puede rellenar.
El número de guiones bajos es el máximo de caracteres y marca el ancho
de la caja.

## Datos personales

Nombre y apellidos: [[________________________________________]]

DNI: [[_________]]

Fecha de nacimiento: [[__]] / [[__]] / [[____]]

Dirección: [[__________________________________________________]]

Código postal: [[_____]] Localidad: [[_________________________]]

## Contacto

| Medio    | Dato                               | Horario           |
|----------|------------------------------------|-------------------|
| Teléfono | [[____________]]                   | [[_____________]] |
| Correo   | [[______________________________]] | [[_____________]] |

## Curso

- Curso elegido: [[____________________]]
- Turno, con una letra (M o T): [[_]]

> Firmado en [[____________________]], a [[__]] de [[__________]] de [[____]].

Observaciones:

[[________________________________________________________________________________________________________________________]]
[[________________________________________________________________________________________________________________________]]
[[________________________________________________________________________________________________________________________]]
[[________________________________________________________________________________________________________________________]]

## Lo que no es un campo

El código se queda como está: `[[____]]`, y también en bloque:

```bash
[[ $respuesta == _ ]] && echo "[[____]]"
```

Tampoco cambia un enlace de wiki: [[otra_pagina]].
