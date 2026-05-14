
; rutinas.asm
; =========================================================
.area RUTINAS (REL)

pantalla .equ 0xFF00
teclado  .equ 0xFF02

        
        .globl imprimeCadena, imprimeDecimal, leeDecimal

; variables locales
tempb:    .byte 0
temp_num: .word 0
temp_dig: .byte 0


; imprimeCadena: Afecta a X y CC

imprimeCadena:
        pshs a ;guardamos a en la pila S
        
sgte:   lda ,x+
        beq ret_imprimeCadena
        sta pantalla
        bra sgte
        
ret_imprimeCadena:
        puls a,pc ; Restauramos A y retornamos (PC se carga con dirección de retorno)
        


; imprimeDecimal: Afecta a B y CC

imprimeDecimal:
        pshs a ; guardamos a

        ; Centenas
        clr tempb
        
sgte_100:
        cmpd #100
        blo fin_100
        subd #100
        inc tempb
        bra sgte_100
fin_100:
        lda tempb
        adda #'0
        sta pantalla

        ; Decenas
        clr tempb
sgte_10:
        cmpb #10
        blo fin_10
        subb #10
        inc tempb
        bra sgte_10
fin_10:
        lda tempb
        adda #'0
        sta pantalla

        ; Unidades
        addb #'0
        stb pantalla

ret_imprimeDecimal:
        puls a,pc
        


; leeDecimal: Afecta a D y CC 

leeDecimal:
        pshs x ;guardamos X
        clra
        clrb
        std temp_num ;acumulador a 0
        
sgte_tecla:
        ldb teclado
        
;COMPARAMOS SI TECLA ENTRE 0 Y 9
        cmpb #'0
        blo ret_leeDecimal
        cmpb #'9
        bhi ret_leeDecimal
        
	;CONVERTIMOS valor en decimal
        subb #'0    
        stb temp_dig
	
	; acumulado = (acumulado * 10) + nuevo_digito
        ldd temp_num
        tfr b,a
        ldb #10
        MUL
        std temp_num

	;SUMAMOS y volvemos a la sgte tecla
        clra
        ldb temp_dig
        addd temp_num
        std temp_num
        bra sgte_tecla

ret_leeDecimal:
	ldd temp_num
        puls x,pc
        
