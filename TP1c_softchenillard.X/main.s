PROCESSOR 18F25K40
#include <xc.inc>

; Branchement des boutons :
;   - BP0 -> RA7 : 0 si appuyé
;   - BP1 -> RA6 : 0 si appuyé

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT code, abs

Int0   equ 0x20
Int1   equ 0x21
Screen equ 0x22
Sens equ 0x23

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
    banksel TRISA
    movlw 0xc0          ; 0b11000000 : RA7 et RA6 en entrée
    movwf TRISA         ; Bouton 0 et 1 en entrée
    clrf ANSELA         ; Boutons en numérique
    banksel TRISC
    clrf TRISC          ; LEDs en sortie
    clrf LATC           ; Éteint toutes les LEDs

    clrf Int0           ; Compteurs à 0
    clrf Int1
    movlw 0x01          ; Motif initial : seule LD0 allumée
    movwf Screen        ; Met WREG dans Screen
    bsf Sens, 0
    movff Screen, LATC
    goto loop

loop: ; Boucle infinie
    call timer
    goto loop

timer:
    incf Int0, f        ; Incrémente Int0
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
    btfsc STATUS, 0     ; Saute si pas de débordement de Int0
    incf Int1, f        ; Incrémente Int1
    btfsc STATUS, 0     ; Saute si pas de débordement de Int1
    call pas            ; 65536 itérations atteintes -> on fait un pas
    return

pas:
    btfss PORTA, 7      ; B0 enfoncé
    bcf Sens, 0
    btfss PORTA, 6      ; B1 enfoncé
    bsf Sens, 0
    call affiche
    return         

affiche:
    btfss Sens, 0
    rlncf Screen, f     ; Rotation vers la gauche
    btfsc Sens, 0
    rrncf Screen, f     ; Rotation vers la droite
    movff Screen, LATC  ; Met le motif sur les LEDs
    return

; Routines d'interruption ======================================================
High_ISR:
    retfie

Low_ISR:
    retfie

end