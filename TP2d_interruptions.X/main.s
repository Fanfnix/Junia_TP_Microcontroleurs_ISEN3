PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT code, abs

Screen equ 0x20
Int equ 0x21
   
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
    movlw 0x01          ; Motif initial : seule LD0 allumée
    movwf Screen        ; Met WREG dans Screen
    clrf Int            ; Met Int a 0
    call config_LED_0_7
    call config_LED_M
    call config_TMR_0_2
    banksel PIR4
    goto loop

loop: ; Boucle infinie
    goto loop

config_LED_0_7:
    banksel TRISC
    clrf TRISC
    clrf LATC
    return

config_LED_M:
    banksel TRISB
    bcf TRISB, 4   ; Met le port B4 en écriture
    bsf LATB, 4
    return

config_TMR_0_2:
    banksel T2CON
    movlw 0xc3     ; 0b11000011
    movwf T2CON    ; ON = 1
    movlw 0x01     ; 0b00000001
    movwf T2CLKCON ; CLK de base
    movlw 249      ; 249
    movwf T2PR     ; T2PR = 249
    clrf T2HLT     ; Clear HLT
    clrf T2RST     ; Clear RST
    banksel INTCON
    movlw 0xa7     ; 0b10100111
    movwf INTCON   ; IPEN = 1, GIE/GIEH = 1, PEIE/GIEL = 0
    
    banksel T0CON0
    movlw 0x89     ; Valeur pour T0CON0
    movwf T0CON0   ; T0EN = 1, T016BIT = 0, T0OUTPS = 0b1001
                   ; postscaler = 1:10
    movlw 0x4d     ; Valeur pour T0CON1
    movwf T0CON1   ; TOCS = 0b010, T0ASYNC = 0, T0CKPS = 0b1101
		   ; prescaler = 1:8192
    movlw 0xf9     ; Valeur pour TMR0L
    movwf TMR0L    ; TMROL = 249
    
    banksel PIE4
    bsf PIE4, 1    ; TMR2IE = 1
    bsf PIE0, 5    ; TMR0IE = 1
    banksel IPR0
    bcf IPR0, 5    ; TMR0IP = 0 (Low priority)
    return

inverser_LEDM:
    btg LATB, 4    ; NOT sur le bit LATB4
    return

compteur_chenillard:
    movlw 125
    incf Int
    cpfslt Int
    call chenillard
    return

chenillard:
    clrf Int
    rlncf Screen, f     ; Rotation vers la gauche
    movff Screen, LATC  ; Met le motif sur les LEDs

; Routines d'interruption ======================================================    
High_ISR:
    btfsc PIR4, 1  ; Si TMR2IF = 1
    call compteur_chenillard
    bcf PIR4, 1    ; Remet TMR2IF a 0
    retfie
    
Low_ISR:
    btfsc PIR0, 5  ; Si TMR0IF = 1
    call inverser_LEDM
    bcf PIR0, 5    ; Remet TMR0IF a 0
    retfie
     
end