PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT   code, abs
   
Sens equ 0x20
Max equ 0x21
   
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
    call config_LED0
    call config_PWM3
    call config_TMR2
    bcf Sens, 0     ; Met le sens a 0
    movlw 0xff
    movwf Max        ; Met Max a 255
    banksel PIR4
    goto loop

loop: ; Boucle infinie
    goto loop

config_PWM3:
    banksel PWM3CON
    clrf PWM3CON
    banksel T2PR
    movlw 249
    movwf T2PR
    banksel PWM3DCH
    clrf PWM3DCH
    clrf PWM3DCL
    banksel T2CLKCON
    movlw 0x01
    movwf T2CLKCON
    movlw 0xf2
    movwf T2CON
    banksel PWM3CON
    bsf PWM3CON, 7
    banksel RC0PPS
    movlw 0x07     ; PWM3
    movwf RC0PPS
    return

config_LED0:
    banksel TRISC
    bcf TRISC, 0
    ; Pour tester
    bcf TRISC, 1
    bsf LATC, 1
    return

config_TMR2:
    clrf T2HLT     ; Clear HLT
    movlw 0x06
    movwf T2RST
    banksel INTCON
    movlw 0xa7     ; 0b10100111
    movwf INTCON   ; IPEN = 1, GIE/GIEH = 1, PEIE/GIEL = 0
    banksel PIE4
    movlw 0x02     ; 0b00000010
    movwf PIE4     ; TMR2IE = 1
    return

breathing:
    btfss Sens, 0  ; Si Sens = 0
    call Sens_0
    btfsc Sens, 0  ; Si Sens = 1
    call Sens_1
    return

Sens_0:
    banksel PWM3DCH
    incf PWM3DCH
    cpfslt PWM3DCH
    btg Sens, 0
    return

Sens_1:
    banksel PWM3DCH
    dcfsnz PWM3DCH
    btg Sens, 0
    return

; Routines d'interruption ======================================================    
High_ISR:
    btfsc PIR4, 1
    call breathing
    banksel PIR4
    bcf PIR4, 1    ; Remet TMR2IF ? 0
    retfie
    
Low_ISR:  
    retfie
     
end