PROCESSOR 18F25K40
#include <xc.inc>
    
; 3) Branchement des LED :
;   LED0 -> RC0
;   LED1 -> RC1
;   LED2 -> RC2
;   LED3 -> RC3
;   LED4 -> RC4
;   LED5 -> RC5
;   LED6 -> RC6
;   LED7 -> RC7
;
; 6) Cette opération lui demande un certain temps donc il fonctionne comme une temporistaion

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT code, abs
 
Int0 equ 0x20
Int1 equ 0x21
   
; Vecteur de reset =============================================================
org     0x000
goto init 
   
; Vecteur d'interruption haute priorite ========================================
org     0x008
goto High_ISR 

; Vecteur d'interruption basse priorite ========================================
org     0x018
goto Low_ISR 

; Programme principal ==========================================================
org 0x100   

init: ; Initialisation
    movlw 0x00   ; Met 0x00 dans WREG
    movwf TRISC  ; Met WREG dans TRISC pour configuere toutes les led en écriture
    movwf LATC   ; Met WREG dans LATC pour eteindre toute les led
    movwf Int0   ; Met WREG dans Int0 pour le mettre à 0
    movwf Int1   ; Met WREG dans Int1 pour le mettre à 0
    goto loop

loop: ; Boucle infinie
    incf Int0         ; Incrémante Int0
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    btfsc STATUS, 0   ; Saute si overflow de Int0
    incf Int1         ; Incrémante Int1 saut si sauté par l'instruction précédente
    movff Int1, WREG  ; Met Int1 dans Wreg
    movwf LATC        ; Met WREG dans les LED
    goto loop

; Routines d'interruption ======================================================    
High_ISR:
    retfie
    
Low_ISR:  
    retfie
     
end
