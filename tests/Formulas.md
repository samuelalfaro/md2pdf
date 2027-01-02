---
title: Prueba de estrés de fórmulas
lang: es-ES
---

# Fórmulas: prueba de estrés

Documento para comprobar cómo se componen, se cortan y se copian las fórmulas.
Cada sección aísla un caso; los fallos esperados se marcan como **(límite conocido)**.

## 1. En línea, sencillas

La identidad $e^{i\pi}+1=0$ une cinco constantes; el teorema de Pitágoras es $a^2+b^2=c^2$
y la media es $\bar{x}=\frac{1}{n}\sum_{i=1}^{n}x_i$ (la fracción y el sumatorio fuerzan la altura de línea).

Una línea con índices y exponentes altos: $x_{i_j}^{k^2}$, $\sqrt[3]{\frac{a+b}{c-d}}$ y $\binom{n}{k}$ seguidas de texto normal para ver si se rompe el interlineado.

## 2. En línea, que se parten entre líneas

Esta fórmula es larga y está en medio de una frase que debería poder partirse por un signo: $a_1+a_2+a_3+a_4+a_5+a_6+a_7+a_8+a_9+a_{10}+a_{11}+a_{12}+a_{13}+a_{14}+a_{15}=S$ y aquí sigue el texto.

Y una sin puntos de corte posibles (desborda el margen si no hay solución): $\frac{\partial^2 u}{\partial x^2}\cdot\frac{\partial^2 u}{\partial y^2}\cdot\frac{\partial^2 u}{\partial z^2}\cdot\frac{\partial^2 u}{\partial t^2}\cdot\frac{\partial^2 u}{\partial w^2}$ **(límite conocido)**.

## 3. En bloque

$$\int_{-\infty}^{\infty} e^{-x^2}\,dx=\sqrt{\pi}$$

$$\sum_{n=1}^{\infty}\frac{1}{n^2}=\frac{\pi^2}{6}\qquad\prod_{p\ \mathrm{primo}}\frac{1}{1-p^{-s}}=\zeta(s)$$

$$\lim_{h\to 0}\frac{f(x+h)-f(x)}{h}=f'(x)$$

### 3.1 Alineadas y con casos

$$\begin{aligned}
(a+b)^2 &= a^2+2ab+b^2\\
(a-b)^2 &= a^2-2ab+b^2\\
(a+b)(a-b) &= a^2-b^2
\end{aligned}$$

$$|x|=\begin{cases}
x & \text{si } x\ge 0\\
-x & \text{si } x<0
\end{cases}$$

### 3.2 Matrices

$$A=\begin{pmatrix}1&2&3\\4&5&6\\7&8&9\end{pmatrix},\qquad
\det\begin{vmatrix}a&b\\c&d\end{vmatrix}=ad-bc$$

$$\mathbf{M}=\begin{bmatrix}
m_{11}&m_{12}&\cdots&m_{1n}\\
m_{21}&m_{22}&\cdots&m_{2n}\\
\vdots&\vdots&\ddots&\vdots\\
m_{n1}&m_{n2}&\cdots&m_{nn}
\end{bmatrix}$$

### 3.3 Una fórmula más ancha que la página

$$a_1+a_2+a_3+a_4+a_5+a_6+a_7+a_8+a_9+a_{10}+a_{11}+a_{12}+a_{13}+a_{14}+a_{15}+a_{16}+a_{17}+a_{18}+a_{19}+a_{20}+a_{21}+a_{22}$$

Debe desbordar el margen o dar aviso; lo que no debe hacer es desaparecer **(límite conocido)**.

### 3.4 Muy alta

$$\left(\frac{\displaystyle\sum_{i=1}^{n}\frac{x_i}{1+\frac{1}{1+\frac{1}{1+x_i}}}}{\displaystyle\prod_{j=1}^{m}\left(1+\frac{y_j}{2}\right)}\right)^{\!2}$$

## 4. Símbolos y alfabetos

Letras: $\alpha,\beta,\gamma,\Gamma,\Delta,\Omega$; caligráficas $\mathcal{L},\mathcal{F}$; dobles $\mathbb{R},\mathbb{N},\mathbb{Z},\mathbb{Q},\mathbb{C}$; góticas $\mathfrak{g}$; negrita $\boldsymbol{\nabla}\times\mathbf{E}$.

Relaciones: $\le\ge\ne\approx\equiv\subset\subseteq\in\notin\forall\exists\nexists\Rightarrow\iff\to\mapsto$.

Unicode directo, sin comandos: ∑ ∫ ≤ ≥ ≠ ∞ ∂ ∇ √ ± × ÷ → ⇒ ∈ ∉ ∪ ∩ α β γ π.

Texto dentro de fórmulas con tildes: $v_{\text{máx}}=\sqrt{2gh}$ y $\text{área}=\pi r^2$, $\operatorname{sen}x$, $\operatorname{tg}x$.

## 5. Fórmulas en contextos

- En una lista: $E=mc^2$
- Con ecuación en bloque dentro de un elemento:

  $$F=G\frac{m_1m_2}{r^2}$$

- Y otra vez texto.

> En una cita: $\nabla\cdot\mathbf{E}=\frac{\rho}{\varepsilon_0}$ y la fórmula de bloque:
>
> $$\oint_{\partial S}\mathbf{B}\cdot d\mathbf{l}=\mu_0 I$$

| Magnitud | Fórmula | Unidad |
|---|:---:|---|
| Energía cinética | $\frac{1}{2}mv^2$ | J |
| Potencial | $V=\frac{kQ}{r}$ | V |
| Frecuencia | $f=\frac{1}{T}$ | Hz |

Término
:   Definición con fórmula: $\sigma=\sqrt{\frac{1}{N}\sum(x_i-\mu)^2}$

Un [enlace con $x^2$ dentro](https://example.org/formulas) y un **texto en negrita con $\alpha+\beta$**.

### Fórmula en un título: $E=mc^2$

## 6. Ambigüedades con el dólar

Cuesta $20 y también $30 (son dos precios, no una fórmula). El importe es \$5 y \$6.
Pero $20 + $30 = $50 no debería interpretarse como fórmula.

## 7. Fin

Párrafo final con fórmula $\Phi=\frac{1+\sqrt5}{2}$ para comprobar que el documento termina bien.
