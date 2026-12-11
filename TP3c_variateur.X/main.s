PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT code, abs

E000 equ 0
E025 equ 64
E050 equ 128
E075 equ 192
E100 equ 255
   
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
    call config_LEDS
    call config_BP
    call config_interrupt
    call config_CCP1
    call config_TMR0
    
    banksel CCPR1H
    movlw E025
    movwf CCPR1H
    
    goto loop

loop: ; Boucle infinie
    goto loop

; Configs ======================================================================

config_interrupt:
    banksel INTCON
    movlw 0x87     ; 0b10000111
    movwf INTCON   ; GIE/GIEH = 1, PEIE/GIEL = 0, IPEN = 0
    return

config_CCP1:
    banksel RB4PPS   ; On branche CCP1 sur RB4 (LED_M1)
    movlw 0x05
    movwf RB4PPS
	
    banksel T2PR     ; Timer2 compte jusqu'à 249
    movlw 249
    movwf T2PR
    
    banksel CCP1CON
    movlw 0x9C       ; 0b10011100 (EN = 1; FMT = 1; MODE = 1100)
    movwf CCP1CON
    
    clrf CCPR1H       ; On met CCPR1H a 0
    clrf CCPR1L       ; On met CCPR1L a 0
    ; DC = 1020 / 1024
	
    call config_TMR2
	
    call config_LED_M1
    return

config_LED_M1:
    banksel TRISB
    bcf TRISB, 4
    bcf LATB, 4
    return

config_LEDS:
    banksel TRISC
    clrf TRISC
    clrf LATC
    return

config_BP:
    banksel TRISA
    bsf TRISA, 7      ; RA7 en entree (BP0)
    banksel ANSELA
    bcf ANSELA, 7     ; numerique
    banksel WPUA
    bsf WPUA, 7       ; pull-up interne (inutile si pull-up externe)
    
    banksel TRISA
    bsf TRISA, 6      ; RA6 en entree (BP1)
    banksel ANSELA
    bcf ANSELA, 6     ; numerique
    banksel WPUA
    bsf WPUA, 6       ; pull-up interne (inutile si pull-up externe)

    banksel IOCAP
    clrf IOCAP
    banksel IOCAN
    bsf IOCAN, 7      ; Front descendant sur RA7
    bsf IOCAN, 6      ; Front descendant sur RA7
    banksel IOCAF
    clrf IOCAF        ; efface les drapeaux
    return

config_TMR2:
    banksel T2CLKCON ; CLK par défaut
    movlw 0x01
    movwf T2CLKCON
    movlw 0xf2       ; Configuaration de base Timer2 (Enable, prescaler 128)
    movwf T2CON
    clrf T2HLT       ; Clear HLT
    clrf T2RST
    return

config_TMR0:
    banksel T0CON0
    movlw 0x8f       ; 8 bits, postscaler 1:10
    movwf T0CON0
    movlw 0x69       ; prescaler 1:512
    movwf T0CON1
    movlw 195
    movwf TMR0H
    clrf TMR0L

    banksel PIR0
    bcf PIR0, 5      ; TMR0IF = 0
    banksel PIE0
    bsf PIE0, 5      ; TMR0IE = 1
    return

augmenter_LED_M1:
    banksel CCPR1H
    movf CCPR1H, f
    addlw 64
    call passage_DU
    return

passage_DU:
    cpfseq CCPR1H
    call inc_CCPR1H
    return

inc_CCPR1H:
    incf CCPR1H
    nop
    nop
    nop
    nop
    nop
    goto passage_DU
    

; Routines d'interruption ======================================================
High_ISR:
    banksel PIR0
    btfss PIR0, 5     ; TMR0IF = 1
    goto test_ioc
    bcf PIR0, 5       ; Remet TMROIF a 0
    banksel PIE0
    btfsc PIE0, 4     ; Si IOCIE = 0, sauter pour la réactiver
    goto test_ioc
    banksel IOCAF
    clrf IOCAF        ; oublie les rebonds memorises
    banksel PIE0
    bsf PIE0, 4       ; reactive l'IOC

test_ioc:
    banksel PIE0
    btfss PIE0, 4     ; Si IOC desactivé, quitte
    goto fin_isr
    banksel IOCAF
    btfss IOCAF, 7
    goto fin_isr
    bcf IOCAF, 7      ; efface le drapeau
    call augmenter_LED_M1
    banksel PIE0
    bcf PIE0, 4       ; coupe l'IOC pendant l'antirebond
    banksel TMR0L
    clrf TMR0L        ; relance le delai d'antirebond
fin_isr:
    retfie f
    
Low_ISR:  
    retfie
     
end