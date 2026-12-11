PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT code, abs

; /!\ ACHTUNG /!\
; Cette version à été fait entièrement par IA est ne fait en aucun cas partie de
; notre travail. Cette version nous à juste servi à essayer de comprendre
; comment faire cet exercice.

; ------------------------------------------------------------------------------
; Principe
;  - PWM (CCP1 + Timer2) : periode = 250 x 8 us = 2 ms (500 Hz)
;    Rapport cyclique sur 10 bits, aligne a gauche (FMT = 1) dans CCPR1H:CCPR1L
;    -> 100 % = 1000 pas = 1000 << 6 = 64000
;    -> un palier (25 %) = 250 pas = 16000 (0x3E80)
;  - TMR0 genere une interruption toutes les 2 ms. A chaque tick :
;       * le rapport cyclique courant se rapproche de 1 pas (64 en aligne a
;         gauche) de la cible -> 250 ticks x 2 ms = 500 ms par palier, lineaire
;       * le compteur d'antirebond est decremente
;  - BP0 (RA7) : palier +1       BP1 (RA6) : palier -1   (bornes 0..4)
;    Chaque appui deplace la CIBLE d'un palier : plusieurs appuis rapides
;    (avant la fin de l'animation) s'additionnent donc (2, 3, 4 paliers).
;  - Antirebond : un appui est ignore s'il suit un appui accepte de moins de
;    100 ms (51 ticks de 2 ms).
; ------------------------------------------------------------------------------

STEP_L      equ 0x80    ; 16000 = 0x3E80 : un palier de 25 % (aligne a gauche)
STEP_H      equ 0x3E
PWM_STEP    equ 64      ; 1 pas de rapport cyclique 10 bits, aligne a gauche
NB_PALIERS  equ 4       ; paliers 0..4
DEBOUNCE_T  equ 51      ; 51 x 2 ms >= 100 ms

; Variables (Access RAM) -------------------------------------------------------
niveau      equ 0x00    ; palier cible 0..4
cible_L     equ 0x01    ; rapport cyclique cible (16 bits, aligne a gauche)
cible_H     equ 0x02
duty_L      equ 0x03    ; rapport cyclique courant (16 bits, aligne a gauche)
duty_H      equ 0x04
antirebond  equ 0x05    ; ticks restants avant d'accepter un nouvel appui
ioc_copie   equ 0x06    ; copie de IOCAF dans l'ISR
motif       equ 0x07    ; motif des LED temoins
cpt         equ 0x08    ; compteur temporaire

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
    clrf niveau
    clrf cible_L
    clrf cible_H
    clrf duty_L
    clrf duty_H
    clrf antirebond

    call config_LEDS
    call config_BP
    call config_CCP1
    call config_TMR0
    call config_interrupt     ; en dernier : active les interruptions

loop: ; Boucle infinie : tout est gere par interruption
    goto loop

; Configs ======================================================================

config_interrupt:
    banksel PIR0
    bcf PIR0, 5               ; TMR0IF = 0
    banksel IOCAF
    clrf IOCAF                ; efface les drapeaux IOC
    banksel PIE0
    movlw 0x30                ; TMR0IE (bit 5) = 1 ; IOCIE (bit 4) = 1
    movwf PIE0
    banksel INTCON
    movlw 0x80                ; GIE = 1, IPEN = 0
    movwf INTCON
    return

config_CCP1:
    banksel RB4PPS            ; On branche CCP1 sur RB4 (LED_M1)
    movlw 0x05
    movwf RB4PPS

    banksel T2PR              ; Timer2 compte jusqu'a 249
    movlw 249
    movwf T2PR

    banksel CCP1CON
    movlw 0x9C                ; 0b10011100 (EN = 1; FMT = 1; MODE = 1100)
    movwf CCP1CON

    clrf CCPR1H               ; Rapport cyclique initial = 0 %
    clrf CCPR1L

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
    banksel LATC
    clrf LATC                 ; palier 0 : aucune LED allumee
    return

config_BP:
    banksel TRISA
    bsf TRISA, 7              ; RA7 en entree (BP0)
    bsf TRISA, 6              ; RA6 en entree (BP1)
    banksel ANSELA
    bcf ANSELA, 7             ; numerique
    bcf ANSELA, 6
    banksel WPUA
    bsf WPUA, 7               ; pull-up interne (inutile si pull-up externe)
    bsf WPUA, 6

    banksel IOCAP
    clrf IOCAP
    banksel IOCAN
    clrf IOCAN
    bsf IOCAN, 7              ; Front descendant sur RA7
    bsf IOCAN, 6              ; Front descendant sur RA6
    banksel IOCAF
    clrf IOCAF                ; efface les drapeaux
    return

config_TMR2:
    banksel T2CLKCON
    movlw 0x01                ; Horloge Fosc/4 = 16 MHz
    movwf T2CLKCON
    movlw 0xf2                ; Enable, prescaler 1:128 -> 125 kHz
    movwf T2CON
    clrf T2HLT
    clrf T2RST
    return

config_TMR0:                  ; Interruption toutes les 2 ms
    banksel T0CON1
    movlw 0x69                ; Horloge HFINTOSC (64 MHz), prescaler 1:512 -> 125 kHz
    movwf T0CON1
    movlw 249                 ; 8 bits : periode = 250 coups x 8 us = 2 ms
    movwf TMR0H
    clrf TMR0L
    movlw 0x80                ; EN = 1, 8 bits, postscaler 1:1
    movwf T0CON0
    return

; Sous-programmes ==============================================================

; Appele toutes les 2 ms : antirebond + animation du rapport cyclique
tick:
    movf antirebond, f
    bz tick_anim
    decf antirebond, f        ; decompte des 100 ms d'antirebond

tick_anim:
    movf cible_L, w           ; courant == cible ? alors rien a faire
    xorwf duty_L, w
    bnz tick_move
    movf cible_H, w
    xorwf duty_H, w
    bz tick_end

tick_move:
    movf cible_L, w           ; comparaison 16 bits : C = 1 si courant >= cible
    subwf duty_L, w
    movf cible_H, w
    subwfb duty_H, w
    bc tick_down

tick_up:                      ; courant < cible : on monte d'un pas
    movlw PWM_STEP
    addwf duty_L, f
    movlw 0
    addwfc duty_H, f
    bra tick_write

tick_down:                    ; courant > cible : on descend d'un pas
    movlw PWM_STEP
    subwf duty_L, f
    movlw 0
    subwfb duty_H, f

tick_write:
    movff duty_H, CCPR1H
    movff duty_L, CCPR1L
tick_end:
    return

; Traite les appuis boutons (IOC) avec filtre anti-rebond
handle_buttons:
    banksel IOCAF
    movf IOCAF, w
    movwf ioc_copie
    xorwf IOCAF, f            ; efface uniquement les drapeaux lus
    movf antirebond, f
    bnz hb_end                ; moins de 100 ms depuis le dernier appui : ignore
    btfsc ioc_copie, 7
    bra btn_up
    btfsc ioc_copie, 6
    bra btn_down
hb_end:
    return

btn_up:                       ; BP0 : palier suivant
    movlw NB_PALIERS
    cpfslt niveau             ; saute si niveau < 4
    bra start_antirebond      ; deja a 100 %
    incf niveau, f
    movlw STEP_L
    addwf cible_L, f
    movlw STEP_H
    addwfc cible_H, f
    bra refresh

btn_down:                     ; BP1 : palier precedent
    movf niveau, f
    bz start_antirebond       ; deja a 0 %
    decf niveau, f
    movlw STEP_L
    subwf cible_L, f
    movlw STEP_H
    subwfb cible_H, f

refresh:
    call update_leds
start_antirebond:
    movlw DEBOUNCE_T
    movwf antirebond
    return

; LD0..LD7 : 2 LED par palier (0, 2, 4, 6, 8 LED allumees)
update_leds:
    clrf motif
    movf niveau, w
    movwf cpt
ul_loop:
    movf cpt, f
    bz ul_done
    rlncf motif, f            ; motif = (motif << 2) + 3
    rlncf motif, f
    movlw 3
    addwf motif, f
    decf cpt, f
    bra ul_loop
ul_done:
    movf motif, w
    banksel LATC
    movwf LATC
    return

; Routines d'interruption ======================================================
High_ISR:
    banksel PIR0
    btfss PIR0, 5             ; TMR0IF = 1 ?
    bra isr_ioc
    bcf PIR0, 5               ; Remet TMR0IF a 0
    call tick

isr_ioc:
    banksel PIR0
    btfss PIR0, 4             ; IOCIF = 1 ?
    bra isr_end
    call handle_buttons

isr_end:
    retfie f

Low_ISR:
    retfie

end
