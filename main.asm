
; main.asm
; =========================================================
 .area PROG (REL)
 
fin      .equ 0xFF01
pantalla .equ 0xFF00
pilaS    .equ 0xFF00
matriz   .equ 0xE000
pilaU    .equ 0xF000
       
        .globl programa
        .globl imprimeCadena, imprimeDecimal, leeDecimal

; cadenas
msg_dim:  .asciz "Dimension: "
msg_dat:  .asciz "Dato: "
msg_col:  .asciz "Columna del primer repetido:\n"
msg_nor:  .asciz "No hay elementos repetidos\n"
msg_pri:  .asciz "\nDiagonal principal: \n"
msg_sec:  .asciz "\n\nDiagonal secundaria: \n"
msg_dom:  .asciz "\n\nEs Diagonal Dominante\n"       
msg_nodom:.asciz "\n\nNo es Diagonal Dominante\n"   
msg_fila: .asciz "\nFila diag/max: "                

; variables
dim:      .byte 0       ; dimension de la matriz (hasta 99)
total:    .word 0       ; total de elementos = dim * dim
fila_cnt: .byte 0   	 ; contador de filas al imprimir la matriz
col_cnt:  .byte 0   	 ; contador de columnas al imprimir la matriz
ptr:      .word 0    	 ; puntero de lectura/escritura sobre la matriz

idx_i:    .word 0       ; indice externo (0..total-1)
idx_j:    .word 0       ; indice interno (0..i-1)
elem:     .word 0       ; elemento i que se esta comparando
col_rep:  .byte 0       ; columna del primer elemento repetido
paso:     .word 0       ; dim*2: salto en bytes entre filas de la misma columna
dim16:    .word 0       ; dim como palabra de 16 bits (para cmpd y subd)

diag_elem:.word 0   ; elemento diagonal de la fila actual
max_fila: .word 0   ; maximo de los NO-diagonales de la fila
es_dom:   .byte 0   ; 1=dominante hasta ahora, 0=no
fila_i:   .byte 0   ; indice de fila actual (0..dim-1)
col_j:    .byte 0   ; indice de columna al recorrer la fila

; APARTADO 1 - Almacenar una matriz cuadrada en memoria
programa:
        lds #pilaS

        ; pedimos la dimensión
        ldx #msg_dim
        jsr imprimeCadena
        jsr leeDecimal
        stb dim

        ; calculamos el total de elementos (dim * dim)
        lda dim
        ldb dim
        MUL
        std total
	
        ; inicializamos matriz
        ldx #matriz 
        stx ptr
        

        ; bucle para guardar datos
sgte_dato:
        ldd total ;total=dim*dim
        beq pre_imprimir
        
        ldx #msg_dat
        jsr imprimeCadena
        jsr leeDecimal
        
        ldx ptr
        std ,x++
        stx ptr
                     
        ldd total
        subd #1
        std total
        bra sgte_dato


; APARTADO 2 - Mostrar la matriz por pantalla, por filas

pre_imprimir:
        ldb #'\n
        stb pantalla
        
        ldy #matriz ;ya no necesitamos ptr porque tenemos 2 registros        
        
        lda dim
        sta fila_cnt

        ; bucle de filas
sgte_fila:
        lda fila_cnt
        beq buscar_rep
        lda dim
        sta col_cnt

        ; bucle de columnas
sgte_col:
        lda col_cnt
        beq fin_fila
        
        ldd ,y++
        
        jsr imprimeDecimal
        
        ldb #'\t
        stb pantalla
        
        dec col_cnt
        bra sgte_col

fin_fila:
        ldb #'\n
        stb pantalla
        dec fila_cnt
        bra sgte_fila


; APARTADO 3 - Mostrar la columna del primer elemento repetido

buscar_rep:
        ldb #'\n
        stb pantalla

        clra
        ldb dim
        std dim16
        
        ; Recalcular total (fue decrementado en el paso sgte_dato)
        lda dim
        ldb dim
        MUL
        std total
 
        ; i = 0
        clra
        clrb
        std idx_i
 
bucle_i:
        ldd idx_i
        cmpd total
        beq no_repetido         ; i == total: no hay repetidos
 
        ; elem = matriz[i]
        ldx #matriz
        ldd idx_i
        addd idx_i              ; D = i*2  PARA TENER LOS BYTES
        ldd d,x                 ; D = matriz[i]  (X+DESPLAZAMIENTO D)
        std elem
 
        ; j = 0
        clra
        clrb
        std idx_j
 
bucle_j:
        ldd idx_j
        cmpd idx_i
        beq sig_i               ; j == i: pasar al siguiente i
 
        ; Cargar matriz[j]
        ldx #matriz
        ldd idx_j
        addd idx_j              ; D = j*2 PARA TENER LOS BYTES
        ldd d,x                 ; D = matriz[j] (X+DESPLAZAMIENTO D)
 
        cmpd elem               ; Comparar con el elemento i
        beq encontrado
 
 	;Incrementar j (j++)
        ldd idx_j
        addd #1
        std idx_j
        bra bucle_j
 
sig_i:  ;Incrementar i (i++)
        ldd idx_i
        addd #1
        std idx_i
        bra bucle_i
 
;No hay elementos repetidos
no_repetido:
        ldx #msg_nor
        jsr imprimeCadena
        bra diagonal
 
;Repetido encontrado en posicion lineal idx_i 
encontrado:
        ; col = idx_i mod dim  (restamos dim16 hasta que D < dim)
        ldd idx_i
calc_mod:
        cmpd dim16
        blo fin_mod
        subd dim16
        bra calc_mod
fin_mod:
        stb col_rep             ; B = columna 
 	;Imprimir encabezado de la columna
        ldx #msg_col
        jsr imprimeCadena
 
        ; paso = dim*2  (distancia en bytes hasta columna)
        clra
        ldb dim
        addb dim                ; B = 2*dim
        std paso
 
        ; ptr = matriz + col_rep*2
        clra
        ldb col_rep
        addb col_rep            ; B = col_rep*2, sin overflow
        addd #matriz
        std ptr
 	; prepara para imprimir columna
        lda dim
        sta fila_cnt
 
imp_col:
        lda fila_cnt
        beq diagonal
 
        ldx ptr
        ldd ,x                  ; leer elemento (sin avanzar ptr)
        jsr imprimeDecimal
        ldb #'\n
        stb pantalla
 
        ldd ptr
        addd paso               ; ptr += dim*2 (avanzar a la siguiente fila)
        std ptr
 
        dec fila_cnt
        bra imp_col
        
; APARTADO 4 - Diagonal principal y secundaria con pila U

diagonal:
	ldu #pilaU
	
	clra
	ldb dim
	addb #1 ; D=dim+1
	std paso
	addd paso
	std paso ; paso= (dim+1)*2 es para saltar el numero de bytes de toda una fila + una columna y llegar al siguiente elemento
	
	ldx #msg_pri
	jsr imprimeCadena	
	ldy #matriz ;apunta a matriz[0][0]
	
	lda dim
	sta fila_cnt 
	
psh_pri:
	lda fila_cnt
	beq pul_pri_in
	
	ldd ,y ;saca lo que tiene en y a d
	pshu d ; std ,--u
	
	ldd paso
	leay d,y
	
	dec fila_cnt
	bra psh_pri
	
;REINICIAMOS EL CONTADOR
pul_pri_in:
	lda dim
	sta fila_cnt
	
pul_pri:
	lda fila_cnt
	beq psh_sec_in
	
	pulu d ; std ,u++
	jsr imprimeDecimal
	ldb #'\t
	stb pantalla
	
	dec fila_cnt
	bra pul_pri
	
psh_sec_in:
	ldx #msg_sec
	jsr imprimeCadena
	
	;SALTO DE (dim-1)*2 bytes
	clra
	ldb dim
	subb #1
	std paso
	addd paso
	std paso
	
	ldy #matriz
	leay d,y
	
	lda dim
	sta fila_cnt
psh_sec:
	lda fila_cnt
	beq pul_sec_ini
	
	ldd ,y ;lee el elemento
	pshu d ; std ,--u

	ldd paso
	leay d,y
	
	dec fila_cnt
	bra psh_sec
	
pul_sec_ini:
	lda dim
	sta fila_cnt
pul_sec:
	lda fila_cnt
	beq diag_dom
	
	pulu d ; std ,u++
	jsr imprimeDecimal
	ldb #'\t
	stb pantalla
	
	dec fila_cnt
	bra pul_sec
	
; APARTADO 5 - Comprobar si es Diagonal Dominante
diag_dom:
	ldb #'\n
        stb pantalla
        
	ldb #1
        stb es_dom              ; asumimos dominante
        clr fila_i              ; i = 0
        ldy #matriz             ; Y apunta a fila 0
	
sig_fila_dom:

        lda fila_i
        cmpa dim
        beq fin_dom 
 
        ldd #0
        std max_fila            ; max_fila = 0
 
        clr col_j               ; j = 0

sig_col_dom:
        lda col_j
        cmpa dim
        beq fin_fila_dom
 
        ;Primero comprobamos si es la diagonal
        lda col_j
        cmpa fila_i
        bne no_es_diag       ; Si no es la diagonal, saltamos

        ;Si ES diagonal, leemos y guardamos
        ldd ,y++               ; Leemos el valor en D
        std diag_elem        ; Lo guardamos correctamente
        bra avanza_col       ; Y avanzamos

no_es_diag:
	ldd ,y++
	cmpd max_fila
	bls avanza_col ;si es menor o igual pasamos
	std max_fila ; nuevo maximo 

avanza_col:
	inc col_j
	bra sig_col_dom
	; Al salir: Y ya apunta al inicio de la siguiente fila (avanzo dim*2 bytes)

fin_fila_dom:
	ldx #msg_fila
	jsr imprimeCadena
	
	ldd diag_elem
	jsr imprimeDecimal
	
	ldb #'\t
	stb pantalla
	
	ldd max_fila
	jsr imprimeDecimal
	
	ldd diag_elem
	cmpd max_fila
	bhi sig_fila_ok
	clr es_dom

sig_fila_ok:
	inc fila_i
	bra sig_fila_dom ; Y ya esta en la fila siguiente, sin leay d,y

fin_dom:
	lda es_dom
	beq no_dominante
	
	ldx #msg_dom
	jsr imprimeCadena
	
	bra acabar

no_dominante:
	ldx #msg_nodom
	jsr imprimeCadena

acabar:
        ldb #'\n
        stb pantalla
        clra
        sta fin

.area RESET (ABS)
    .org 0xFFFE
    .word programa
