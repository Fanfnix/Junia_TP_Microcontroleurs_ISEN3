PROCESSOR 18F25K40
#include <xc.inc>
    
; 4) Calcul pour les valeur pre/postscaler
; prescaler = 1/2 / 256 * 64e6/4
; presacler = 31250
; On a prit la valeur la plus proche pour le prescaler soit 32768
; On a aussi mis le postscaler à 2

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
    banksel TRISB
    bcf TRISB, 4   ; Met le port B4 en écriture
    
    banksel T0CON0
    movlw 0x81     ; Valeur pour T0CON0
    movwf T0CON0   ; T0EN = 1, T016BIT = 0, T0OUTPS = 0b0001
                   ; postscaler = 1:2
    movlw 0x6f     ; Valeur pour T0CON1
    movwf T0CON1   ; TOCS = 0b011, T0ASYNC = 0, T0CKPS = 0b1111
		   ; prescaler = 1:32768
    movlw 0xff     ; Valeur pour TMR0L
    movwf TMR0L    ; TMROL = 256
    
    bsf LATB4      ; Allume la led_m
    
    banksel PIR0
    goto loop

loop: ; Boucle infinie
    btfsc PIR0, 5  ; Si TMROIF = 1
    call inverser_LEDM
    goto loop

inverser_LEDM:
    bcf PIR0, 5    ; Remet TMR0IF à 0
    btg TRISB, 4   ; NOT sur le bit TRISB4
    return

; Routines d'interruption ======================================================    
High_ISR:
    retfie
    
Low_ISR:  
    retfie
     
end
