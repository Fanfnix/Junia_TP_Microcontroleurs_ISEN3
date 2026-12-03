PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT   code, abs
   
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
    call config_LED_MATRIX
    call config_TMR2
    banksel PIR4
    goto loop

loop: ; Boucle infinie
    goto loop

config_LED_MATRIX:
    banksel TRISB
    bcf TRISB, 5   ; Met CMD_MATRIX en sortie
    return

config_TMR2:
    banksel T2CON
    movlw 0x80     ; 0b10000000
    movwf T2CON    ; ON = 1
    movlw 0x01     ; 0b00000001
    movwf T2CLKCON ; CLK de base
    movlw 159      ; 159
    movwf T2PR     ; T2PR = 159
    clrf T2HLT     ; Clear HLT
    clrf T2RST     ; Clear RST
    banksel INTCON
    movlw 0xa7     ; 0b10100111
    movwf INTCON   ; IPEN = 1, GIE/GIEH = 1, PEIE/GIEL = 0
    banksel PIE4
    movlw 0x02     ; 0b00000010
    movwf PIE4     ; TMR2IE = 1
    return

inverser_LEDM:
    btg LATB, 5    ; NOT sur le bit TRISB4
    return

; Routines d'interruption ======================================================    
High_ISR:
    btfsc PIR4, 1
    call inverser_LEDM
    bcf PIR4, 1    ; Remet TMR2IF à 0
    retfie
    
Low_ISR:  
    retfie
     
end
