# Ensamblador 6809 — Computadores II
**Universidad de Salamanca · Grado en Ingeniería Informática · Curso 2025-2026**

Proyecto de programación en **ensamblador MC6809** desarrollado en la asignatura Computadores II (1º Ingeniería Informática). Implementa el tratamiento completo de una matriz cuadrada de enteros de 16 bits en memoria, incluyendo entrada de datos, visualización, búsqueda de repetidos, diagonales y comprobación de dominancia diagonal.

---

## 📁 Estructura del repositorio

```
ensamblador-6809/
├── main.asm       # Programa principal — los 5 apartados
├── rutinas.asm    # Rutinas auxiliares de E/S
└── README.md
```

---

## 📋 Descripción del programa

### Mapa de memoria

| Dirección | Uso |
|-----------|-----|
| `0xFF00`  | Pantalla / Pila S |
| `0xFF01`  | Fin del programa |
| `0xFF02`  | Teclado |
| `0xE000`  | Base de la matriz |
| `0xF000`  | Pila U |

---

### Apartado 1 — Almacenar una matriz cuadrada en memoria

El programa solicita la dimensión N y lee N×N datos enteros por teclado, almacenándolos en memoria a partir de `0xE000`. Cada elemento ocupa **2 bytes** (word de 16 bits).

```asm
; Solicita dimensión
ldx #msg_dim
jsr imprimeCadena
jsr leeDecimal
stb dim

; Calcula total = dim * dim
lda dim
ldb dim
MUL             ; D = A * B (sin signo)
std total

; Bucle de lectura y almacenamiento
sgte_dato:
    ldd total
    beq pre_imprimir
    jsr leeDecimal
    ldx ptr
    std ,x++    ; almacena D en [ptr] y avanza ptr
    stx ptr
    subd #1
    bra sgte_dato
```

---

### Apartado 2 — Mostrar la matriz por filas

Recorre la matriz con dos contadores anidados (`fila_cnt`, `col_cnt`) usando Y como puntero. Imprime cada elemento en decimal separado por tabuladores y salto de línea al final de cada fila.

```asm
sgte_col:
    ldd ,y++           ; carga elemento y avanza Y (post-incremento)
    jsr imprimeDecimal
    ldb #'\t
    stb pantalla
    dec col_cnt
    bra sgte_col
```

---

### Apartado 3 — Columna del primer elemento repetido

Búsqueda O(n²): para cada elemento `i` compara con todos los anteriores `j < i`. Al encontrar coincidencia calcula la columna como `idx_i mod dim` por restas sucesivas e imprime toda esa columna con salto de `dim×2` bytes entre filas.

```asm
; Dirección del elemento i: base + i*2
ldx #matriz
ldd idx_i
addd idx_i      ; D = i*2 (cada elemento ocupa 2 bytes)
ldd d,x         ; D = matriz[i]  (indexado por D)

; Cálculo de columna: idx_i mod dim (restas sucesivas)
calc_mod:
    cmpd dim16
    blo fin_mod     ; Branch if Lower (sin signo)
    subd dim16
    bra calc_mod

; Impresión de la columna (salto de dim*2 bytes entre filas)
imp_col:
    ldx ptr
    ldd ,x
    jsr imprimeDecimal
    ldd ptr
    addd paso       ; ptr += dim*2
    std ptr
    dec fila_cnt
    bra imp_col
```

---

### Apartado 4 — Diagonal principal y secundaria con pila U

Usa la **pila U** (`pshu`/`pulu`) para invertir el orden de impresión de ambas diagonales.

**Diagonal principal** — salto entre elementos: `(dim+1)×2` bytes
```asm
clra
ldb dim
addb #1         ; D = dim+1
std paso
addd paso
std paso        ; paso = (dim+1)*2

psh_pri:
    ldd ,y          ; carga elemento diagonal
    pshu d          ; push en pila U (equivale a std ,--u)
    ldd paso
    leay d,y        ; Y += paso (avanza al siguiente diagonal)
    dec fila_cnt
    bra psh_pri

pul_pri:
    pulu d          ; pop de pila U (equivale a ldd ,u++)
    jsr imprimeDecimal
```

**Diagonal secundaria** — empieza en `matriz + (dim-1)×2`, mismo mecanismo con `pshu`/`pulu`.

---

### Apartado 5 — Comprobar si es Diagonal Dominante

Para cada fila i compara `M[i][i]` con el máximo de los elementos no diagonales. Si en alguna fila el diagonal no supera al máximo, la matriz no es diagonal dominante.

```asm
sig_col_dom:
    lda col_j
    cmpa fila_i
    bne no_es_diag      ; si col != fila, no es diagonal

    ldd ,y++            ; es diagonal → guardar
    std diag_elem
    bra avanza_col

no_es_diag:
    ldd ,y++
    cmpd max_fila
    bls avanza_col      ; Branch if Lower or Same
    std max_fila        ; nuevo máximo no-diagonal

fin_fila_dom:
    ldd diag_elem
    cmpd max_fila
    bhi sig_fila_ok     ; Branch if Higher
    clr es_dom          ; fila no dominante
```

---

## 📚 Rutinas auxiliares (`rutinas.asm`)

| Rutina | Descripción | Registros afectados |
|--------|-------------|---------------------|
| `imprimeCadena` | Imprime cadena terminada en `\0` apuntada por X | X, CC |
| `imprimeDecimal` | Imprime D como entero decimal (0–999) por centenas, decenas y unidades | B, CC |
| `leeDecimal` | Lee dígitos ASCII del teclado hasta no-dígito, acumula y devuelve valor en D | D, CC |

### `leeDecimal` — acumulación de dígitos
```asm
sgte_tecla:
    ldb teclado
    cmpb #'0
    blo ret_leeDecimal   ; fin si carácter < '0'
    cmpb #'9
    bhi ret_leeDecimal   ; fin si carácter > '9'
    subb #'0             ; convierte ASCII → valor numérico
    ; acumulado = acumulado * 10 + nuevo_dígito
    ldd temp_num
    tfr b,a              ; mueve nuevo dígito a A
    ldb #10
    MUL                  ; D = A * 10
    std temp_num
    clra
    ldb temp_dig
    addd temp_num        ; D += nuevo dígito
    std temp_num
    bra sgte_tecla
```

---

## 🔧 Instrucciones 6809 utilizadas

| Instrucción | Descripción |
|-------------|-------------|
| `LDA`, `LDB`, `LDD`, `LDX`, `LDY` | Carga en registro desde memoria o inmediato |
| `STA`, `STB`, `STD`, `STX` | Almacena registro en memoria |
| `ADDA`, `ADDB`, `ADDD` | Suma a registro A, B o D |
| `SUBA`, `SUBB`, `SUBD` | Resta a registro A, B o D |
| `MUL` | Multiplicación sin signo: D = A × B |
| `CMPA`, `CMPB`, `CMPD` | Comparación (afecta flags, no modifica registro) |
| `BEQ`, `BNE` | Salto si igual / no igual (Z flag) |
| `BLO`, `BLS` | Salto si menor / menor o igual (sin signo) |
| `BHI` | Salto si mayor (sin signo) |
| `BRA` | Salto incondicional |
| `JSR`, `RTS` | Llamada a subrutina / retorno |
| `PSHS`, `PULS` | Push / Pull en pila S |
| `PSHU`, `PULU` | Push / Pull en pila U |
| `LEAY` | Carga dirección efectiva en Y (`leay d,y` → Y += D) |
| `TFR` | Transferencia entre registros |
| `INC`, `DEC`, `CLR` | Incremento, decremento, puesta a cero |
| `LDS`, `LDU` | Inicialización de pilas S y U |

---

## 🛠️ Ensamblador y entorno utilizado

- **Ensamblador y simulador 6809** de la USAL — [avellano.usal.es/~compii](http://avellano.usal.es/~compii/)
- **Instalador del entorno**: [instaladorcii.sh](http://avellano.usal.es/~compii/INSTALADOR/instaladorcii.sh)
- **Resumen de instrucciones del 6809** (modos de direccionamiento, flags, ciclos): [6809.pdf](http://avellano.usal.es/~compii/6809.pdf)

---

*Asignatura: Computadores II · Grado en Ingeniería Informática · Universidad de Salamanca · [avellano.usal.es/~compii](http://avellano.usal.es/~compii/)*
