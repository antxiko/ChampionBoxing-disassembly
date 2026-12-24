; ==========================================================================
; Champion Boxing - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: "AB" y la direccion de INIT, 0x4010
;   0x4000..0x4004  (4 bytes)

; ----------------------------------------------------------------------
; ===== CABECERA DEL CARTUCHO =====
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 041h,042h	; 4000
	defw 04010h	; 4002  -> init

; ----------------------------------------------------------------------
; DATOS cabecera_vacia: STATEMENT, DEVICE, TEXT y reserva: a cero
;   0x4004..0x4010  (12 bytes)
DATA_cabecera_vacia:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4004  ............

; ======================================================================
; CODIGO 0x4010..0x4071  (97 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; Se vuelve aqui al acabar un combate y al soltar STOP fuera de el: es a la vez el INIT y la vuelta a la presentacion.
; ----------------------------------------------------------------------
init:		; INIT: pone la segunda mitad en 0x8000, engancha la interrupcion y borra la memoria
	di			;4010
	ld a,(00006h)		;4011   ; el puerto del VDP, segun la BIOS
	inc a			;4014   ; el de los registros
	ld c,a			;4015
	ld a,(0f3e0h)		;4016   ; la copia del registro 1
	res 5,a		;4019   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;401b
	out (c),a		;401e   ; el valor
	ld a,081h		;4020   ; en el registro 1
	out (c),a		;4022
	call 00138h		;4024   ; BIOS RSLREG - Reads the primary slot register | en que ranura esta cada pagina
	and 00ch		;4027   ; la de la pagina 1, la del cartucho
	rrca			;4029   ; a los dos bits de abajo
	rrca			;402a
	ld h,080h		;402b   ; la pagina 2
	call 00024h		;402d   ; BIOS ENASLT - Switches to specified slot and page definitively | la segunda mitad del cartucho, a la vista. Solo sirve en una ranura sin expandir: no mira EXPTBL
	ld sp,0e200h		;4030   ; la pila, justo debajo de las marcas de 0xE200
	im 1		;4033
	ld a,0c3h		;4035   ; un "jp"
	ld (0fd9ah),a		;4037   ; H.KEYI: por ahi pasa la BIOS en cada interrupcion
	ld hl,041f3h		;403a   ; la rutina de cada cuadro
	ld (0fd9bh),hl		;403d
	ld hl,0e000h		;4040   ; 1025 bytes a cero: variables, copia de sprites, marcas y ajustes del nivel
	ld de,0e001h		;4043
	ld bc,00400h		;4046
	ld (hl),000h		;4049
	ldir		;404b   ; se copia el cero de delante
	ld a,000h		;404d
	ld (0e302h),a		;404f   ; 0: que el motor calle las voces
	call motor_de_sonido		;4052   ; el motor de sonido
	call valores_de_salida		;4055   ; valores de salida de un combate
	call 00041h		;4058   ; BIOS DISSCR - Inhibits the screen display | la pantalla, apagada mientras se prepara
	call 0013eh		;405b   ; BIOS RDVDP - Reads VDP status register
	ld b,008h		;405e   ; ocho registros
	ld c,000h		;4060   ; desde el 0
	ld hl,04071h		;4062
pone_registro:
	push bc			;4065
	ld b,(hl)			;4066   ; el valor
	call 00047h		;4067   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;406a
	inc hl			;406b
	inc c			;406c
	djnz pone_registro		;406d
	jr $+10		;406f   ; salta los ocho valores

; ----------------------------------------------------------------------
; DATOS registros_vdp: SCREEN 2: nombres en 0x3800, sprites de 16x16 en 0x3B00
;   con dibujos en 0x1800, borde negro
;   0x4071..0x4079  (8 bytes)
DATA_registros_vdp:
	defb 002h,082h,00eh,0ffh,003h,076h,003h,001h	; 4071  .....v..

; ======================================================================
; CODIGO 0x4079..0x4180  (263 bytes)
; ======================================================================


a_la_presentacion:
	ld b,00ah		;4079   ; diez vueltas de espera
	call espera		;407b
	ld iy,0e200h		;407e   ; IY = las marcas: el bit 0 de cada byte dice "esta rutina, no"
	call carga_sprites		;4082   ; los dibujos de los sprites, una sola vez
	call presentacion		;4085   ; la presentacion y la demostracion, hasta que alguien pulse 1 o 2

; ----------------------------------------------------------------------
; ===== EMPIEZA UN COMBATE =====
; ----------------------------------------------------------------------
	di			;4088
	ld a,(00006h)		;4089   ; el puerto del VDP, segun la BIOS
	inc a			;408c   ; el de los registros
	ld c,a			;408d
	ld a,(0f3e0h)		;408e   ; la copia del registro 1
	res 5,a		;4091   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;4093
	out (c),a		;4096   ; el valor
	ld a,081h		;4098   ; en el registro 1
	out (c),a		;409a
	ld a,(0e000h)		;409c   ; los modos: 0 dos jugadores, 1 jugando, 2 descanso, 3 se acabo, 5 primer descanso, 6 menu, 7 pausa
	bit 0,a		;409f   ; bit 0: dos jugadores
	res 0,(iy+014h)		;40a1   ; uno: que el programa lleve al boxeador de la derecha
	jr z,prepara_combate		;40a5
	set 0,(iy+014h)		;40a7   ; dos: que no lo lleve
prepara_combate:
	call carga_letras		;40ab   ; las letras y el decorado
	call borra_pantalla		;40ae   ; la pantalla, en blanco
	ld a,(0e000h)		;40b1   ; los modos: 0 dos jugadores, 1 jugando, 2 descanso, 3 se acabo, 5 primer descanso, 6 menu, 7 pausa
	and 001h		;40b4
	jr z,uno_solo		;40b6   ; un jugador: a elegir nivel
	ld a,004h		;40b8   ; a dos se juega con las cifras del nivel 4...
	ld (0e061h),a		;40ba   ; el nivel
	call carga_nivel		;40bd   ; (los 26 bytes)
	ld a,020h		;40c0   ; ...menos lo que duran los golpes: 32 cuadros los de los dos
	ld (0e280h),a		;40c2   ; lo que dura un golpe del 1
	ld (0e281h),a		;40c5   ; lo que dura un golpe del 2
	jr pinta_combate		;40c8
uno_solo:
	call menu_de_niveles		;40ca   ; SELECT LEVEL
pinta_combate:
	call carga_ring		;40cd   ; el ring, de nuevo: el menu lo habia pisado
	call decorado		;40d0   ; marcador, ring y suelo
	ld a,(0e061h)		;40d3   ; el nivel sobrevive a la vuelta a los valores de salida
	call valores_de_salida		;40d6
	ld (0e061h),a		;40d9   ; el nivel
	ld a,(0e000h)		;40dc   ; los modos
	bit 0,a		;40df
	jr nz,suena_la_campana		;40e1   ; a dos jugadores no hay nivel que ensenar
	ld hl,0381ah		;40e3   ; encima del "2UP"...
	ld de,06d91h		;40e6   ; ..."CPU"
	ld bc,00003h		;40e9
	call a_la_vram		;40ec
	ld hl,03828h		;40ef   ; debajo de "LEVEL"
	ld de,0e061h		;40f2   ; el nivel
	call pinta_numero		;40f5
suena_la_campana:
	set 0,(iy+019h)		;40f8   ; hay combate
	ld hl,0e000h		;40fc   ; los modos
	set 1,(hl)		;40ff   ; bit 1: jugando
	set 2,(hl)		;4101   ; bit 2: se empieza por un descanso, el de antes del primer asalto
	set 5,(hl)		;4103   ; bit 5: que no se ensenen los puntos de un asalto que no ha habido
	ld a,081h		;4105   ; la musica de antes del combate
	ld (0e302h),a		;4107   ; el sonido pedido
	di			;410a
	ld a,(00006h)		;410b   ; el puerto del VDP, segun la BIOS
	inc a			;410e   ; el de los registros
	ld c,a			;410f
	ld a,(0f3e0h)		;4110   ; la copia del registro 1
	set 5,a		;4113   ; abre la interrupcion de cuadro
	ld (0f3e0h),a		;4115
	out (c),a		;4118   ; el valor
	ld a,081h		;411a   ; en el registro 1
	out (c),a		;411c
	ei			;411e

; ----------------------------------------------------------------------
; ===== EL BUCLE DEL COMBATE: UNA VUELTA POR CUADRO =====
; Con la interrupcion del VDP cerrada corren las reglas; luego se abre y se espera (halt). Lo que pinta lo hace la interrupcion (0x41F3).
; ----------------------------------------------------------------------
bucle_combate:
	di			;411f
	ld a,(00006h)		;4120   ; el puerto del VDP, segun la BIOS
	inc a			;4123   ; el de los registros
	ld c,a			;4124
	ld a,(0f3e0h)		;4125   ; la copia del registro 1
	res 5,a		;4128   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;412a
	out (c),a		;412d   ; el valor
	ld a,081h		;412f   ; en el registro 1
	out (c),a		;4131
	ld hl,0e000h		;4133   ; los modos
	bit 7,(hl)		;4136   ; en pausa no se mueve nada
	jp nz,abre_y_espera		;4138
	call reparte		;413b   ; que rutinas tocan ahora
	call lee_mandos		;413e   ; teclado y mandos
	call rival		;4141   ; lo que "pulsa" el rival
	call golpes		;4144   ; golpes nuevos y cambio de golpe
	call postura_1		;4147   ; el dibujo del boxeador 1
	call postura_2		;414a   ; el del 2
	call anda		;414d   ; andar
	call mira_golpes		;4150   ; si un golpe llega
	call guantes		;4153   ; los guantes
	call cuenta		;4156   ; caidas y cuenta
	call motor_de_sonido		;4159   ; el motor de sonido
abre_y_espera:
	di			;415c
	ld a,(00006h)		;415d   ; el puerto del VDP, segun la BIOS
	inc a			;4160   ; el de los registros
	ld c,a			;4161
	ld a,(0f3e0h)		;4162   ; la copia del registro 1
	set 5,a		;4165   ; abre la interrupcion de cuadro
	ld (0f3e0h),a		;4167
	out (c),a		;416a   ; el valor
	ld a,081h		;416c   ; en el registro 1
	out (c),a		;416e
	ei			;4170
	halt			;4171   ; hasta la interrupcion
	jr bucle_combate		;4172
valores_de_salida:		; Copia los 110 bytes de 0x4185 a 0xE005
	ld hl,04185h		;4174
	ld de,0e005h		;4177   ; los cuadros del segundo
	ld bc,0006eh		;417a
	ldir		;417d
	ret			;417f

; ----------------------------------------------------------------------
; DATOS relleno
;   0x4180..0x4185  (5 bytes)
DATA_relleno:
	defb 000h,000h,000h,000h,000h	; 4180

; ----------------------------------------------------------------------
; DATOS salida_del_combate: reloj 48 y 90; energia 0x7F los dos; boxeadores en
;   0x14 y 0x62; descanso 8; aguante 12; publico cada 10 cuadros
;   0x4185..0x41f3  (110 bytes)

; ----------------------------------------------------------------------
; Los 110 valores de salida de 0xE005 a 0xE072. En los huecos que se escriben antes de leerse (0xE007-0xE00A, 0xE011-0xE020, 0xE043-0xE058) hay restos
; de otra cosa: a trozos se leen como instrucciones (inc hl / inc de / dec b / jp nz...), lo que hubiera en la memoria donde se monto.
; ----------------------------------------------------------------------
DATA_salida_del_combate:
	defb 030h,05ah	; 4185
	defb 0cfh,03dh,021h,042h	; 4187
	defb 0ffh,0ffh,0ffh,0ffh	; 418b
	defb 07fh,07fh	; 418f
	defb 004h,01ah,077h,023h,013h,005h,0c2h,066h	; 4191  ..w#...f
	defb 02ch,070h,0c9h,0cdh,0b6h,02ch,0cdh,0c2h	; 4199  ,p...,..
	defb 014h,062h	; 41a1
	defw 03905h,03905h	; 41a3
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 41a7  ................
	defb 000h,000h,001h,0e6h,0d0h,0c2h,008h,028h,00ch,00ch,0f6h,024h,077h,0cdh,017h,027h	; 41b7  .......(...$w..'
	defb 0e1h,02bh,022h,0bfh,03dh,03eh,003h,032h,0b6h,03dh,021h,001h,000h,022h,000h,000h	; 41c7  .+".=>.2.=!.."..
	defb 000h,000h,000h,0f5h,014h,014h,014h,014h,000h,000h,001h,000h,000h,000h,000h,000h	; 41d7  ................
	defb 000h,000h,0ffh,00ah,00ah,000h,000h,000h,000h,000h,000h,000h	; 41e7  ............

; ======================================================================
; CODIGO 0x41f3..0x4cc9  (2774 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA RUTINA DE CADA CUADRO =====
; Tira la vuelta a la BIOS y acaba sacando ella los registros: la BIOS no llega a leer el teclado por su cuenta. Todo lo que se pinta jugando sale de aqui.
; ----------------------------------------------------------------------
cada_cuadro:
	pop af			;41f3   ; no se vuelve a la BIOS
	call 0013eh		;41f4   ; BIOS RDVDP - Reads VDP status register | quita el aviso del VDP
	di			;41f7
	ld a,(00006h)		;41f8   ; el puerto del VDP, segun la BIOS
	inc a			;41fb   ; el de los registros
	ld c,a			;41fc
	ld a,(0f3e0h)		;41fd   ; la copia del registro 1
	res 5,a		;4200   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;4202
	out (c),a		;4205   ; el valor
	ld a,081h		;4207   ; en el registro 1
	out (c),a		;4209
	call tecla_stop		;420b   ; la tecla STOP
	ld a,(0e000h)		;420e   ; los modos
	bit 6,a		;4211   ; bit 6: estamos en el menu de niveles, que pinta por su cuenta
	res 6,a		;4213
	ld (0e000h),a		;4215   ; los modos
	jr nz,cuadro_hecho		;4218
	bit 7,a		;421a   ; bit 7: pausa
	jp z,pinta_el_cuadro		;421c
	ld hl,0e003h		;421f   ; el parpadeo de PAUSE
	dec (hl)			;4222   ; cuenta para que PAUSE parpadee
	bit 4,(hl)		;4223   ; 16 cuadros si y 16 no
	ld de,06d87h		;4225   ; "PAUSE"
	jr z,rotulo_de_pausa		;4228
	ld de,06d8ch		;422a   ; cinco casillas de lona
rotulo_de_pausa:
	ld hl,03a0dh		;422d   ; fila 16, columna 13
	ld bc,00005h		;4230
	call a_la_vram		;4233
	jp cuadro_hecho		;4236
pinta_el_cuadro:
	call reloj		;4239   ; el reloj
	call pinta_boxeadores		;423c   ; los boxeadores
	call sube_sprites		;423f   ; los sprites
	call pinta_caido		;4242   ; el arbitro contando y el caido
	call pinta_publico		;4245   ; el publico
	call pinta_nota		;4248   ; los puntos del asalto
	call pinta_tiempo		;424b   ; el tiempo
	call pinta_golpes		;424e   ; el nombre del golpe
	call barras		;4251   ; las barras de energia
	call pinta_barras		;4254   ; y sus casillas
	call pinta_puntos		;4257   ; los puntos
	call pinta_asalto		;425a   ; el asalto
	call pinta_la_cuenta		;425d   ; la cuenta de diez
	call final_del_combate		;4260   ; el final del combate
	ld a,(0e000h)		;4263   ; los modos
	bit 1,a		;4266
	jr z,cuadro_hecho		;4268   ; si se juega...
	ld de,06d8ch		;426a   ; ...una vez por segundo se tapa donde sale PAUSE
	ld a,(0e005h)		;426d   ; los cuadros del segundo
	cp 001h		;4270
	jr z,rotulo_de_pausa		;4272
cuadro_hecho:
	ld a,001h		;4274
	ld (0e004h),a		;4276   ; aviso de cuadro; nadie lo mira
	pop ix		;4279   ; lo que guardo la BIOS, en su orden
	pop iy		;427b
	pop af			;427d
	pop bc			;427e
	pop de			;427f
	pop hl			;4280
	ex af,af'			;4281
	exx			;4282
	pop af			;4283
	pop bc			;4284
	pop de			;4285
	pop hl			;4286   ; sin ei: la abre el bucle
	ret			;4287
tecla_stop:		; Al soltar STOP, sola: en un combate, pausa; fuera, vuelta a empezar
	ld a,007h		;4288   ; fila 7 del teclado
	call 00141h		;428a   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;428d   ; pulsada = 1
	ld hl,0e074h		;428e   ; la fila de STOP en el cuadro anterior
	ld c,(hl)			;4291   ; lo que habia el cuadro anterior
	ld (hl),a			;4292
	ex af,af'			;4293
	ld a,c			;4294
	cp 010h		;4295   ; era STOP y nada mas de su fila
	jr nz,stop_no		;4297
	ex af,af'			;4299
	or a			;429a   ; y ahora no hay ninguna
	jr nz,stop_no		;429b
	ld a,(0e000h)		;429d   ; los modos
	xor 080h		;42a0   ; pausa si o no
	ld (0e000h),a		;42a2   ; los modos
	bit 1,a		;42a5   ; no se esta jugando:
	jp z,init		;42a7   ; desde INIT; la pila se rehace alli
	bit 7,a		;42aa
	jr z,stop_no		;42ac
	ld a,000h		;42ae   ; al entrar en pausa, silencio
	ld (0e302h),a		;42b0   ; el sonido pedido
	call motor_de_sonido		;42b3
stop_no:
	ret			;42b6

; ----------------------------------------------------------------------
; ===== LA PRESENTACION Y LA DEMOSTRACION =====
; ----------------------------------------------------------------------
presentacion:		; El mismo bucle del combate, con unas teclas al azar para el boxeador 1. Vuelve con un 1 o un 2
	di			;42b7
	ld a,(00006h)		;42b8   ; el puerto del VDP, segun la BIOS
	inc a			;42bb   ; el de los registros
	ld c,a			;42bc
	ld a,(0f3e0h)		;42bd   ; la copia del registro 1
	res 5,a		;42c0   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;42c2
	out (c),a		;42c5   ; el valor
	ld a,081h		;42c7   ; en el registro 1
	out (c),a		;42c9
	call guion_presentacion		;42cb   ; que toca y si se ha pulsado algo
	ret c			;42ce
	call teclas_de_mentira		;42cf   ; las teclas inventadas del 1
	call rival		;42d2
	call golpes		;42d5
	call postura_1		;42d8
	call postura_2		;42db
	call anda		;42de
	call mira_golpes		;42e1
	call guantes		;42e4
	call cuenta		;42e7
	di			;42ea
	ld a,(00006h)		;42eb   ; el puerto del VDP, segun la BIOS
	inc a			;42ee   ; el de los registros
	ld c,a			;42ef
	ld a,(0f3e0h)		;42f0   ; la copia del registro 1
	set 5,a		;42f3   ; abre la interrupcion de cuadro
	ld (0f3e0h),a		;42f5
	out (c),a		;42f8   ; el valor
	ld a,081h		;42fa   ; en el registro 1
	out (c),a		;42fc
	ei			;42fe
	halt			;42ff
	jr presentacion		;4300   ; otra vuelta
teclas_de_mentira:		; La demostracion: el boxeador 1 pulsa al azar, cada tecla por su cuenta
	bit 0,(iy+000h)		;4302   ; toca los mandos?
	ret nz			;4306
	bit 1,(iy+000h)		;4307   ; esta dando o le han dado
	ret nz			;430b
	ld hl,0e00bh		;430c   ; los mandos del 1
	ld (hl),0ffh		;430f   ; nada pulsado
	call azar		;4311
	cp 008h		;4314   ; 8 de 256: abajo
	jr nc,mentira_arriba		;4316
	set 0,(hl)		;4318
	res 1,(hl)		;431a
mentira_arriba:
	call azar		;431c
	cp 008h		;431f   ; 8 de 256: arriba, y entonces abajo no
	jr nc,mentira_derecha		;4321
	res 0,(hl)		;4323
	set 1,(hl)		;4325
mentira_derecha:
	call azar		;4327
	cp 014h		;432a   ; 20 de 256: a la derecha
	jr nc,mentira_golpe		;432c
	res 3,(hl)		;432e
mentira_golpe:
	call azar		;4330
	cp 008h		;4333   ; 8 de 256: golpe
	jr nc,mentira_cambio		;4335
	res 4,(hl)		;4337
mentira_cambio:
	call azar		;4339
	cp 008h		;433c   ; 8 de 256: cambio de golpe
	ret nc			;433e
	res 5,(hl)		;433f
	ret			;4341

; ----------------------------------------------------------------------
; ===== QUE RUTINAS TOCAN EN CADA MOMENTO =====
; Cada rutina tiene en 0xE200-0xE219 un byte: con el bit 0 puesto, no hace nada. Aqui se ponen y se quitan segun se pelee, se descanse o haya uno en el suelo.
; ----------------------------------------------------------------------
reparte:
	ld ix,0e000h		;4342   ; los modos
	res 0,(iy+000h)		;4346   ; si: los mandos
	call toca_publico		;434a   ; el publico, cuando le toque
	bit 0,(iy+019h)		;434d   ; bit 0: hay combate
	jr z,reparte_final		;4351
	call quien_no_manda		;4353   ; a quien no se le leen las teclas
	call sonidos_del_combate		;4356   ; los sonidos de los golpes
	res 0,(iy+002h)		;4359   ; si: la postura del 1
	res 0,(iy+003h)		;435d   ; si: la postura del 2
	set 0,(iy+017h)		;4361   ; no: los puntos del asalto
	set 0,(iy+011h)		;4365   ; no: la cuenta
	set 0,(iy+010h)		;4369   ; no: pintar al caido
	set 0,(iy+013h)		;436d   ; no: el numero de la cuenta
	res 0,(iy+001h)		;4371   ; si: lanzar golpes
	res 0,(iy+004h)		;4375   ; si: andar
	res 0,(iy+005h)		;4379   ; si: mirar si dan
	res 0,(iy+006h)		;437d   ; si: los guantes
	res 0,(iy+007h)		;4381   ; si: el reloj
	res 0,(iy+008h)		;4385   ; si: pintar el tiempo
	res 0,(iy+009h)		;4389   ; si: pintar el nombre del golpe
	res 0,(iy+00eh)		;438d   ; si: pintar los puntos
	res 0,(iy+00fh)		;4391   ; si: pintar el asalto
	res 0,(iy+00dh)		;4395   ; si: las casillas de las barras
	res 0,(iy+00ch)		;4399   ; si: las barras
	res 0,(iy+00ah)		;439d   ; si: pintar los boxeadores
	res 0,(iy+00bh)		;43a1   ; si: subir los sprites
	call si_es_descanso		;43a5   ; si es descanso
	call si_hay_caido		;43a8   ; si hay alguien en el suelo
	call a_los_puntos		;43ab   ; si se han acabado los ocho asaltos
	call tres_caidas		;43ae   ; tres caidas en un asalto
	call fuera_de_combate		;43b1   ; fuera de combate
reparte_final:
	call si_se_ha_acabado		;43b4   ; si se ha acabado
	call campana_del_final		;43b7   ; la campana
	ret			;43ba
toca_publico:
	ld a,(0e06bh)		;43bb   ; cada tantos cuadros
	or a			;43be
	ret nz			;43bf
	res 0,(iy+015h)		;43c0   ; que se mueva
	ret			;43c4
quien_no_manda:		; Quien esta dando un golpe o lo acaba de recibir no puede moverse ni cubrirse
	call bloquea_1		;43c5
	jp bloquea_2		;43c8

; ----------------------------------------------------------------------
; Falta una instruccion: antes del cpl tendria que leer 0xE036, como hace 0x4423 con el boxeador 2. Aqui A vale siempre 0, asi que la distancia no cuenta: al
; boxeador 1 solo lo clava la segunda mitad de un STRAIGHT, y a cualquier distancia; un JAB o un UPPER, nunca.
; ----------------------------------------------------------------------
bloquea_1:
	ld a,(0e034h)		;43cb   ; esta dando
	or a			;43ce
	jr nz,no_manda_1		;43cf
	ld a,(0e05fh)		;43d1   ; le han dado
	or a			;43d4
	jr nz,no_manda_1		;43d5
	cpl			;43d7   ; A = 0xFF: siempre "a tiro"
	and 0c0h		;43d8
	jr z,manda_1		;43da   ; no se cumple nunca
	bit 7,a		;43dc   ; siempre 1
	jr z,bloquea_1_golpe		;43de   ; no se cumple nunca
	ld a,(0e029h)		;43e0   ; que golpe tiene el 2
	cp 002h		;43e3   ; solo el STRAIGHT
	jr nz,manda_1		;43e5
bloquea_1_golpe:
	ld a,(0e035h)		;43e7   ; lo que le queda al golpe del 2
	or a			;43ea   ; el otro no esta dando
	jr z,manda_1		;43eb
	ld a,(0e029h)		;43ed   ; que golpe tiene el 2
	or a			;43f0
	jr nz,bloquea_1_largo		;43f1   ; UPPER o STRAIGHT
	ld a,(0e281h)		;43f3   ; lo que dura un golpe del 2
	sub 00ch		;43f6   ; JAB: desde el cuadro 12
	ld c,a			;43f8
	ld a,(0e035h)		;43f9   ; lo que le queda al golpe del 2
	cp c			;43fc   ; aun no
	jr nc,manda_1		;43fd
	jr no_manda_1		;43ff
bloquea_1_largo:
	ld a,(0e281h)		;4401   ; lo que dura un golpe del 2
	ld c,a			;4404
	srl c		;4405   ; pasada la mitad
	ld a,(0e035h)		;4407   ; lo que le queda al golpe del 2
	cp c			;440a
	jr c,no_manda_1		;440b
manda_1:
	res 1,(iy+000h)		;440d   ; quita: el 1 no manda
	ret			;4411
no_manda_1:
	set 1,(iy+000h)		;4412   ; el 1 no manda
	ret			;4416
bloquea_2:		; Lo mismo para el 2, y aqui si se mira la distancia
	ld a,(0e035h)		;4417   ; lo que le queda al golpe del 2
	or a			;441a   ; esta dando
	jr nz,no_manda_2		;441b
	ld a,(0e060h)		;441d   ; el 2, tocado
	or a			;4420   ; le han dado
	jr nz,no_manda_2		;4421
	ld a,(0e036h)		;4423   ; las distancias
	cpl			;4426   ; 1 = a tiro
	and 0c0h		;4427
	jr z,manda_2		;4429   ; lejos: que haga lo que quiera
	bit 7,a		;442b   ; a media distancia...
	jr z,bloquea_2_golpe		;442d
	ld a,(0e028h)		;442f   ; que golpe tiene el 1
	cp 002h		;4432   ; ...solo llega el STRAIGHT
	jr nz,manda_2		;4434
bloquea_2_golpe:
	ld a,(0e034h)		;4436   ; lo que le queda al golpe del 1
	or a			;4439   ; el otro no esta dando
	jr z,manda_2		;443a
	ld a,(0e028h)		;443c   ; que golpe tiene el 1
	or a			;443f
	jr nz,bloquea_2_largo		;4440   ; UPPER o STRAIGHT
	ld a,(0e280h)		;4442   ; lo que dura un golpe del 1
	sub 00ch		;4445   ; JAB: desde el cuadro 12
	ld c,a			;4447
	ld a,(0e034h)		;4448   ; lo que le queda al golpe del 1
	cp c			;444b   ; aun no
	jr nc,manda_2		;444c
	jr no_manda_2		;444e
bloquea_2_largo:
	ld a,(0e280h)		;4450   ; lo que dura un golpe del 1
	ld c,a			;4453   ; pasada la mitad
	srl c		;4454
	ld a,(0e034h)		;4456   ; lo que le queda al golpe del 1
	cp c			;4459
	jr c,no_manda_2		;445a
manda_2:
	res 2,(iy+000h)		;445c   ; quita: el 2 no manda
	ret			;4460
no_manda_2:
	set 2,(iy+000h)		;4461   ; el 2 no manda
	ret			;4465
si_hay_caido:
	ld hl,0e02ah		;4466   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld a,(0e02bh)		;4469   ; el estado del 2
	or (hl)			;446c
	and 001h		;446d   ; bit 0: en el suelo
	ret z			;446f
	ld a,(0e043h)		;4470   ; la cuenta
	cp 001h		;4473   ; al decir uno...
	jr nz,para_el_combate		;4475
	ld a,(0e005h)		;4477   ; los cuadros del segundo
	cp 030h		;447a   ; ...justo al empezar el segundo
	jr nz,para_el_combate		;447c
	ld hl,0e302h		;447e   ; el sonido pedido
	ld (hl),085h		;4481   ; el "uno" suena distinto
para_el_combate:
	set 0,(iy+000h)		;4483   ; no: los mandos
	ld a,(0e035h)		;4487   ; lo que le queda al golpe del 2
	ld hl,0e034h		;448a   ; lo que le queda al golpe del 1
	or (hl)			;448d   ; si queda un golpe por terminar, que termine
	ret nz			;448e
	set 0,(iy+001h)		;448f   ; no: lanzar golpes
	set 0,(iy+009h)		;4493   ; no: pintar el nombre del golpe
	set 0,(iy+005h)		;4497   ; no: mirar si dan
	set 0,(iy+002h)		;449b   ; no: la postura del 1
	set 0,(iy+003h)		;449f   ; no: la postura del 2
	set 0,(iy+00ah)		;44a3   ; no: pintar los boxeadores
	res 0,(iy+011h)		;44a7   ; si: la cuenta
	res 0,(iy+010h)		;44ab   ; si: pintar al caido
	res 0,(iy+013h)		;44af   ; si: el numero de la cuenta
	ret			;44b3

; ----------------------------------------------------------------------
; ===== EL DESCANSO: OCHO SEGUNDOS DEL JUEGO =====
; ----------------------------------------------------------------------
si_es_descanso:
	bit 2,(ix+000h)		;44b4   ; bit 2: descanso
	ret z			;44b8
	set 0,(iy+000h)		;44b9   ; no: los mandos
	set 0,(iy+00fh)		;44bd   ; no: pintar el asalto
	set 0,(iy+005h)		;44c1   ; no: mirar si dan
	set 0,(iy+011h)		;44c5   ; no: la cuenta
	set 0,(iy+013h)		;44c9   ; no: el numero de la cuenta
	ld a,(0e039h)		;44cd   ; el asalto
	cp 001h		;44d0   ; en el descanso de antes del primer asalto no hay puntos que ensenar
	jr z,descanso_empieza		;44d2
	res 0,(iy+017h)		;44d4   ; si: los puntos del asalto
descanso_empieza:
	ld a,(0e03dh)		;44d8   ; los segundos de descanso
	cp 008h		;44db   ; el primer segundo,
	jr nz,arbitro_descanso		;44dd
	ld a,(0e005h)		;44df   ; los cuadros del segundo
	cp 001h		;44e2   ; en su ultimo cuadro:
	jr nz,arbitro_descanso		;44e4
	call pinta_lona		;44e6   ; la lona limpia
	call carga_ring		;44e9   ; los dibujos de pie
	ld a,010h		;44ec   ; el publico se calma: cada 16 cuadros
	ld (0e06ah),a		;44ee   ; cada cuanto se mueve el publico
	ld a,001h		;44f1   ; la cuenta, a uno
	ld (0e043h),a		;44f3   ; la cuenta
	ld hl,0e02ah		;44f6   ; nadie en el suelo
	res 0,(hl)		;44f9
	ld hl,0e02bh		;44fb   ; el estado del 2
	res 0,(hl)		;44fe
	ld a,(0e021h)		;4500   ; x del 1
	cp 014h		;4503   ; el 1 no puede quedarse mas alla de las cuerdas
	ret nc			;4505
	ld a,014h		;4506
	ld (0e021h),a		;4508   ; x del 1
	ret			;450b
arbitro_descanso:
	ld a,(0e03dh)		;450c   ; los segundos de descanso
	ld c,a			;450f
	cp 008h		;4510   ; en el primer segundo no hay arbitro
	jr z,anda_el_descanso		;4512
	cp 003h		;4514
	jr c,descanso_2		;4516   ; en los dos ultimos, otras posturas
	ld a,(0e05ah)		;4518   ; el contador de cuadros
	bit 4,a		;451b   ; cada 16 cuadros...
	ld de,0b516h		;451d   ; ...los brazos arriba, con la boca cerrada
	jr z,pinta_arbitro		;4520
	ld de,0b53eh		;4522   ; ...o abierta
pinta_arbitro:
	ld hl,0390dh		;4525   ; fila 8, columna 13
	ld bc,00805h		;4528   ; ocho filas de cinco
	call bloque		;452b
	jr anda_el_descanso		;452e
descanso_2:
	ld a,c			;4530
	cp 002h		;4531
	jr nz,descanso_2_fin		;4533
	ld a,(0e005h)		;4535   ; los cuadros del segundo
	cp 018h		;4538   ; a mitad del penultimo segundo
	jr nz,descanso_2_fin		;453a
	ld hl,0390dh		;453c
	ld de,0b4eeh		;453f   ; baja los brazos
	ld bc,00805h		;4542
	call bloque		;4545
	jr anda_el_descanso		;4548
descanso_2_fin:
	ld a,c			;454a
	cp 002h		;454b
	jr nz,descanso_1		;454d
	ld a,(0e005h)		;454f   ; los cuadros del segundo
	cp 001h		;4552   ; al acabar ese segundo
	jr nz,anda_el_descanso		;4554
	ld hl,0390dh		;4556
	ld de,0b516h		;4559   ; los vuelve a levantar
	ld bc,00805h		;455c
	call bloque		;455f
	jr anda_el_descanso		;4562
descanso_1:
	ld a,c			;4564
	cp 001h		;4565
	jr nz,anda_el_descanso		;4567
	ld a,(0e005h)		;4569   ; los cuadros del segundo
	cp 001h		;456c   ; acaba el descanso:
	jr nz,anda_el_descanso		;456e
	ld hl,0390dh		;4570
	ld de,0b4c6h		;4573   ; se va el arbitro
	ld bc,00805h		;4576
	call bloque		;4579
	xor a			;457c
	ld (0e056h),a		;457d   ; las caidas se cuentan por asalto
	ld (0e057h),a		;4580   ; las caidas del 2
anda_el_descanso:
	ld a,(0e03dh)		;4583   ; los segundos de descanso
	cp 007h		;4586   ; los dos primeros segundos
	jr c,calienta		;4588
	ld a,0fbh		;458a   ; el 1, a su rincon: izquierda
	ld (0e00bh),a		;458c   ; los mandos del 1
	ld a,0f7h		;458f   ; el 2, al suyo: derecha
	ld (0e00ch),a		;4591   ; los del 2
	jr campana_descanso		;4594
calienta:
	ld hl,0e03eh		;4596   ; para calentar
	dec (hl)			;4599   ; cada 40 cuadros
	jr nz,campana_descanso		;459a
	ld a,028h		;459c
	ld (0e03eh),a		;459e   ; para calentar
	call tecla_de_calentar		;45a1   ; una tecla al azar para el 1
	ld (0e00bh),a		;45a4   ; los mandos del 1
	call tecla_de_calentar		;45a7   ; y otra para el 2
	ld (0e00ch),a		;45aa   ; los del 2
campana_descanso:
	ld a,(0e03dh)		;45ad   ; los segundos de descanso
	cp 003h		;45b0
	jr nc,campana_quieta		;45b2
	cp 002h		;45b4
	jr nz,campana_1		;45b6   ; un segundo y pico antes de empezar
	ld a,(0e005h)		;45b8   ; los cuadros del segundo
	cp 018h		;45bb   ; suena
	jr z,campanada		;45bd
	ld a,(0e03dh)		;45bf   ; los segundos de descanso
campana_1:
	cp 001h		;45c2
	jr nz,campana_vibra		;45c4
	ld a,(0e005h)		;45c6   ; los cuadros del segundo
	cp 001h		;45c9
	ret z			;45cb
campana_vibra:
	ld hl,0e05ah		;45cc   ; el contador de cuadros
	bit 3,(hl)		;45cf   ; ocho cuadros con cada dibujo
	jr z,campana_a		;45d1
	jr campana_b		;45d3
campana_quieta:
	ld de,0b1a0h		;45d5
	jr pinta_campana		;45d8
campanada:
	ld hl,0e302h		;45da   ; el sonido pedido
	ld (hl),083h		;45dd   ; la campana, por el altavoz
	ld de,0b1ach		;45df   ; el mazo, en la campana
	jr pinta_campana		;45e2
campana_a:
	ld de,0b1a0h		;45e4
	jr pinta_campana		;45e7
campana_b:
	ld de,0b1b8h		;45e9
pinta_campana:
	ld hl,03a8dh		;45ec   ; fila 20, columna 13
	ld bc,00206h		;45ef
	jp bloque		;45f2
campana_del_final:		; Los tres ultimos segundos del asalto
	ld a,(0e006h)		;45f5   ; los segundos
	cp 003h		;45f8   ; menos de tres
	ret nc			;45fa
	set 0,(iy+013h)		;45fb   ; no: el numero de la cuenta
	cp 002h		;45ff   ; en el segundo 2, quieta
	jr z,campana_quieta		;4601
	cp 001h		;4603
	ret nz			;4605
	ld a,(0e005h)		;4606   ; los cuadros del segundo
	cp 018h		;4609   ; en el 1: el golpe
	jr z,campanada		;460b
	cp 010h		;460d   ; y luego vibra
	jr c,campana_vibra		;460f
	ret			;4611
tecla_de_calentar:		; Arriba (80 de 256), abajo (80) o golpe (96)
	call azar		;4612
	sub 050h		;4615
	ld c,0feh		;4617
	jr c,calentar_hecho		;4619
	sub 050h		;461b
	ld c,0fdh		;461d
	jr c,calentar_hecho		;461f
	ld c,0efh		;4621
calentar_hecho:
	ld a,c			;4623
	ret			;4624

; ----------------------------------------------------------------------
; ===== COMO SE ACABA UN COMBATE =====
; Tres maneras. En 0xE219 queda quien gana: bit 1, el boxeador 1; bit 2, el 2; bit 3, empate; bit 4, los dos fuera de combate.
; ----------------------------------------------------------------------
a_los_puntos:		; Acabado el octavo asalto, gana quien tenga mas puntos
	bit 3,(ix+000h)		;4625   ; bit 3: ya van ocho asaltos
	ret z			;4629
	bit 0,(iy+019h)		;462a   ; sigue el combate?
	ret z			;462e
	res 0,(iy+019h)		;462f   ; quita: sigue el combate
	set 7,(iy+019h)		;4633   ; se acaba de decidir
	ld a,008h		;4637   ; el marcador, en 8
	ld (0e039h),a		;4639   ; el asalto
	ld a,(0e037h)		;463c   ; los puntos del 1
	ld hl,0e038h		;463f   ; los puntos del 2
	cp (hl)			;4642   ; los del 1 contra los del 2
	jr z,empate		;4643
	jr c,gana_el_2		;4645
gana_el_1:
	set 1,(iy+019h)		;4647   ; gana el 1
	ret			;464b
gana_el_2:
	set 2,(iy+019h)		;464c   ; gana el 2
	ret			;4650
empate:
	set 3,(iy+019h)		;4651   ; empate
	ret			;4655
tres_caidas:		; Tres caidas en el mismo asalto: gana el otro
	bit 0,(iy+019h)		;4656   ; sigue el combate?
	ret z			;465a
	ld a,(0e043h)		;465b   ; la cuenta
	cp 002h		;465e   ; en el "dos" de la cuenta
	ret nz			;4660
	ld a,(0e056h)		;4661   ; las caidas del 1 en el asalto
	cp 003h		;4664   ; el 1 se ha caido tres veces
	jr z,pierde_el_1		;4666
	ld a,(0e057h)		;4668   ; las caidas del 2
	cp 003h		;466b   ; el 2, tres veces
	ret nz			;466d
	res 0,(iy+019h)		;466e   ; quita: sigue el combate
	set 7,(iy+019h)		;4672   ; se acaba de decidir
	set 1,(iy+019h)		;4676   ; gana el 1
	ret			;467a
pierde_el_1:
	res 0,(iy+019h)		;467b   ; quita: sigue el combate
	set 7,(iy+019h)		;467f   ; se acaba de decidir
	set 2,(iy+019h)		;4683   ; gana el 2
	ret			;4687
fuera_de_combate:		; Uno ha oido el diez
	bit 0,(iy+019h)		;4688   ; sigue el combate?
	ret z			;468c
	ld a,(0e02ah)		;468d   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld c,a			;4690
	ld a,(0e02bh)		;4691   ; el estado del 2
	ld b,a			;4694
	or c			;4695
	and 002h		;4696   ; bit 1: no se ha levantado
	ret z			;4698
	res 0,(iy+019h)		;4699   ; quita: sigue el combate
	set 7,(iy+019h)		;469d   ; se acaba de decidir
	ld a,(0e02ah)		;46a1   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld c,a			;46a4
	ld a,(0e02bh)		;46a5   ; el estado del 2
	and c			;46a8   ; los dos?
	and 002h		;46a9
	jr nz,los_dos_fuera		;46ab
	bit 1,c		;46ad   ; ha sido el 1
	jr nz,gana_el_2		;46af
	jr gana_el_1		;46b1

; ----------------------------------------------------------------------
; Aqui no se llega: los dos no pueden caer a la vez. En un cuadro, el golpe del 1 (0x68C6) anula el del 2 antes de que se mire (0x6A29).
; ----------------------------------------------------------------------
los_dos_fuera:
	set 4,(iy+019h)		;46b3   ; fuera los dos
	ret			;46b7
si_se_ha_acabado:
	bit 0,(iy+019h)		;46b8   ; sigue el combate?
	ret nz			;46bc
	bit 1,(iy+017h)		;46bd   ; si se acabo a los puntos, aun hay que ensenar los del asalto
	res 0,(iy+017h)		;46c1   ; si: los puntos del asalto
	jr nz,todo_parado		;46c5
	set 0,(iy+017h)		;46c7   ; no: los puntos del asalto
todo_parado:
	set 0,(iy+000h)		;46cb   ; no: los mandos
	set 0,(iy+002h)		;46cf   ; no: la postura del 1
	set 0,(iy+003h)		;46d3   ; no: la postura del 2
	set 0,(iy+011h)		;46d7   ; no: la cuenta
	set 0,(iy+010h)		;46db   ; no: pintar al caido
	set 0,(iy+013h)		;46df   ; no: el numero de la cuenta
	set 0,(iy+001h)		;46e3   ; no: lanzar golpes
	set 0,(iy+004h)		;46e7   ; no: andar
	set 0,(iy+005h)		;46eb   ; no: mirar si dan
	set 0,(iy+006h)		;46ef   ; no: los guantes
	set 0,(iy+008h)		;46f3   ; no: pintar el tiempo
	set 0,(iy+009h)		;46f7   ; no: pintar el nombre del golpe
	set 0,(iy+00eh)		;46fb   ; no: pintar los puntos
	set 0,(iy+00fh)		;46ff   ; no: pintar el asalto
	set 0,(iy+00dh)		;4703   ; no: las casillas de las barras
	set 0,(iy+00ch)		;4707   ; no: las barras
	set 0,(iy+00ah)		;470b   ; no: pintar los boxeadores
	set 0,(iy+00bh)		;470f   ; no: subir los sprites
	ret			;4713

; ----------------------------------------------------------------------
; ===== EL GUION DE LA PRESENTACION =====
; El reloj del combate hace de guion: de 90 a 80, el titulo; de 79 para abajo, un combate de muestra con el rival del nivel 5.
; ----------------------------------------------------------------------
guion_presentacion:		; Con acarreo a la vuelta, alguien ha pulsado 1 o 2
	ld ix,0e000h		;4714   ; los modos
	res 0,(iy+000h)		;4718   ; si: los mandos
	call mira_1_y_2		;471c
	jr c,guion_titulo		;471f   ; nadie ha pulsado
	scf			;4721
	ret			;4722
guion_titulo:
	ld a,(0e006h)		;4723   ; los segundos
	cp 05ah		;4726   ; segundo 90,
	jr nz,guion_tiempo		;4728
	ld a,(0e005h)		;472a   ; los cuadros del segundo
	cp 030h		;472d   ; primer cuadro:
	jr nz,guion_tiempo		;472f
	call carga_letras		;4731   ; letras
	call borra_pantalla		;4734   ; pantalla en blanco
	call pinta_titulo		;4737   ; el titulo
	call valores_de_salida		;473a   ; valores de salida
	ld a,005h		;473d   ; el rival, el del nivel 5
	ld (0e061h),a		;473f   ; el nivel
	call carga_nivel		;4742
	ld a,00ch		;4745   ; pero en la demostracion los UPPER y los STRAIGHT quitan 12 en vez de 5, 7 o 9, para que haya caidas pronto
	ld (0e28bh),a		;4747   ; energia que quita el UPPER del 2
	ld (0e28ch),a		;474a   ; energia que quita el STRAIGHT del 2
	ld (0e28eh),a		;474d   ; aguante que quita el UPPER del 2
	ld (0e28fh),a		;4750   ; aguante que quita el STRAIGHT del 2
	ld (0e291h),a		;4753   ; energia que quita el UPPER del 1
	ld (0e292h),a		;4756   ; energia que quita el STRAIGHT del 1
	ld (0e294h),a		;4759   ; aguante que quita el UPPER del 1
	ld (0e295h),a		;475c   ; aguante que quita el STRAIGHT del 1
	jr solo_titulo		;475f
guion_tiempo:
	ld a,(0e006h)		;4761   ; los segundos
	cp 050h		;4764   ; de 79 para abajo se pelea
	jp c,guion_combate		;4766
solo_titulo:
	set 0,(iy+000h)		;4769   ; no: los mandos
	set 0,(iy+002h)		;476d   ; no: la postura del 1
	set 0,(iy+003h)		;4771   ; no: la postura del 2
	set 0,(iy+017h)		;4775   ; no: los puntos del asalto
	set 0,(iy+011h)		;4779   ; no: la cuenta
	set 0,(iy+010h)		;477d   ; no: pintar al caido
	set 0,(iy+013h)		;4781   ; no: el numero de la cuenta
	set 0,(iy+001h)		;4785   ; no: lanzar golpes
	set 0,(iy+004h)		;4789   ; no: andar
	set 0,(iy+005h)		;478d   ; no: mirar si dan
	set 0,(iy+006h)		;4791   ; no: los guantes
	res 0,(iy+007h)		;4795   ; si: el reloj
	set 0,(iy+008h)		;4799   ; no: pintar el tiempo
	set 0,(iy+009h)		;479d   ; no: pintar el nombre del golpe
	set 0,(iy+00eh)		;47a1   ; no: pintar los puntos
	set 0,(iy+00fh)		;47a5   ; no: pintar el asalto
	set 0,(iy+00dh)		;47a9   ; no: las casillas de las barras
	set 0,(iy+00ch)		;47ad   ; no: las barras
	set 0,(iy+00ah)		;47b1   ; no: pintar los boxeadores
	set 0,(iy+00bh)		;47b5   ; no: subir los sprites
	set 0,(iy+015h)		;47b9   ; no: el publico
	ld a,(0e005h)		;47bd   ; los cuadros del segundo
	cp 018h		;47c0   ; dos veces por segundo del juego
	jr z,cambia_colores		;47c2
	cp 001h		;47c4
	jr nz,sigue_guion		;47c6
cambia_colores:
	call color_al_azar		;47c8   ; un color al azar
	ld hl,023e0h		;47cb   ; los de CHAMPION, 26 caracteres del tercio de arriba
	ld bc,000d0h		;47ce
	call 00056h		;47d1   ; BIOS FILVRM - Fills VRAM with value
	call color_al_azar		;47d4   ; otro
	ld hl,024b0h		;47d7   ; los de BOXING
	ld bc,00118h		;47da
	call 00056h		;47dd   ; BIOS FILVRM - Fills VRAM with value
sigue_guion:
	or a			;47e0
	ret			;47e1
guion_combate:
	ld a,(0e006h)		;47e2   ; los segundos
	cp 04fh		;47e5   ; segundo 79,
	jr nz,guion_caido		;47e7
	ld a,(0e005h)		;47e9   ; los cuadros del segundo
	cp 030h		;47ec   ; primer cuadro:
	jr nz,guion_caido		;47ee
	call 00041h		;47f0   ; BIOS DISSCR - Inhibits the screen display
	call carga_ring		;47f3   ; el ring
	call decorado		;47f6   ; y el decorado
	call 00044h		;47f9   ; BIOS ENASCR - Displays the screen
	res 0,(iy+015h)		;47fc   ; si: el publico
guion_caido:
	ld a,(0e043h)		;4800   ; la cuenta
	cp 003h		;4803   ; si uno se ha caido, al llegar a tres
	jr nz,pelea_de_muestra		;4805
	ld a,05ah		;4807   ; otra vez al titulo
	ld (0e006h),a		;4809   ; los segundos
	ld a,031h		;480c   ; un cuadro antes del primero
	ld (0e005h),a		;480e   ; los cuadros del segundo
	jp solo_titulo		;4811
pelea_de_muestra:
	call quien_no_manda		;4814
	call toca_publico		;4817
	res 0,(iy+000h)		;481a   ; si: los mandos
	res 0,(iy+002h)		;481e   ; si: la postura del 1
	res 0,(iy+003h)		;4822   ; si: la postura del 2
	set 0,(iy+017h)		;4826   ; no: los puntos del asalto
	set 0,(iy+011h)		;482a   ; no: la cuenta
	set 0,(iy+010h)		;482e   ; no: pintar al caido
	set 0,(iy+013h)		;4832   ; no: el numero de la cuenta
	res 0,(iy+001h)		;4836   ; si: lanzar golpes
	res 0,(iy+004h)		;483a   ; si: andar
	res 0,(iy+005h)		;483e   ; si: mirar si dan
	res 0,(iy+006h)		;4842   ; si: los guantes
	res 0,(iy+007h)		;4846   ; si: el reloj
	res 0,(iy+008h)		;484a   ; si: pintar el tiempo
	res 0,(iy+009h)		;484e   ; si: pintar el nombre del golpe
	res 0,(iy+00eh)		;4852   ; si: pintar los puntos
	res 0,(iy+00fh)		;4856   ; si: pintar el asalto
	res 0,(iy+00dh)		;485a   ; si: las casillas de las barras
	res 0,(iy+00ch)		;485e   ; si: las barras
	res 0,(iy+00ah)		;4862   ; si: pintar los boxeadores
	res 0,(iy+00bh)		;4866   ; si: subir los sprites
	call campana_del_final		;486a   ; la campana
	call si_es_descanso		;486d
	call si_hay_caido		;4870
	or a			;4873
	ret			;4874
mira_1_y_2:		; Con NC, alguien ha elegido: bit 0 de 0xE000, dos jugadores
	ld hl,0e000h		;4875   ; los modos
	ld a,000h		;4878   ; fila 0 del teclado
	call 00141h		;487a   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;487d   ; el 1
	jr z,un_jugador		;487f
	bit 2,a		;4881   ; el 2
	jr z,dos_jugadores		;4883
	call mando_1		;4885   ; un boton del mando 1: un jugador
	and 030h		;4888
	xor 030h		;488a
	jr nz,un_jugador		;488c
	call mando_2		;488e   ; un boton del mando 2: dos
	and 030h		;4891
	xor 030h		;4893
	jr nz,dos_jugadores		;4895
	scf			;4897   ; nadie
	ret			;4898
un_jugador:
	res 0,(hl)		;4899
	jr elegido		;489b
dos_jugadores:
	set 0,(hl)		;489d
elegido:
	or a			;489f
	ret			;48a0
color_al_azar:		; A = un color distinto del transparente, en la mitad alta. Con el 14 sale 0, y entonces 11
	call azar		;48a1
	and 0f0h		;48a4   ; el color de la tinta; el 15 da el 1, negro sobre negro
	add a,020h		;48a6
	or a			;48a8
	ret nz			;48a9
	ld a,0b0h		;48aa
	ret			;48ac

; ----------------------------------------------------------------------
; ===== QUE SUENA =====
; Cada caso escribe su numero en 0xE302 y el ultimo gana. Los golpes suenan al empezar el JAB y a la mitad de los otros dos.
; ----------------------------------------------------------------------
sonidos_del_combate:
	ld hl,0e302h		;48ad   ; el sonido pedido
	ld a,(0e280h)		;48b0   ; lo que dura un golpe del 1
	dec a			;48b3   ; el segundo cuadro del golpe del 1
	ld b,a			;48b4
	ld a,(0e034h)		;48b5   ; lo que le queda al golpe del 1
	cp b			;48b8
	jr nz,golpe_largo_1		;48b9
	ld a,(0e028h)		;48bb   ; que golpe tiene el 1
	or a			;48be
	jr nz,golpe_largo_1		;48bf   ; y es un JAB
	ld (hl),086h		;48c1
	jr golpe_corto_2		;48c3
golpe_largo_1:
	ld a,(0e280h)		;48c5   ; lo que dura un golpe del 1
	srl a		;48c8
	ld c,a			;48ca
	ld a,(0e034h)		;48cb   ; lo que le queda al golpe del 1
	cp c			;48ce   ; a la mitad
	jr nz,golpe_corto_2		;48cf
	ld a,(0e028h)		;48d1   ; que golpe tiene el 1
	or a			;48d4   ; el JAB ya ha sonado
	jr z,golpe_corto_2		;48d5
	dec a			;48d7
	ld (hl),08dh		;48d8   ; UPPER
	jr z,golpe_corto_2		;48da
	ld (hl),08ch		;48dc   ; STRAIGHT
golpe_corto_2:
	ld a,(0e281h)		;48de   ; lo que dura un golpe del 2
	dec a			;48e1   ; el segundo cuadro del golpe del 2
	ld b,a			;48e2
	ld a,(0e035h)		;48e3   ; lo que le queda al golpe del 2
	cp b			;48e6
	jr nz,golpe_largo_2		;48e7
	ld a,(0e029h)		;48e9   ; que golpe tiene el 2
	or a			;48ec
	jr nz,golpe_largo_2		;48ed
	ld (hl),087h		;48ef   ; JAB
	jr suena_tocado		;48f1
golpe_largo_2:
	ld a,(0e281h)		;48f3   ; lo que dura un golpe del 2
	srl a		;48f6
	ld c,a			;48f8
	ld a,(0e035h)		;48f9   ; lo que le queda al golpe del 2
	cp c			;48fc   ; a la mitad
	jr nz,suena_tocado		;48fd
	ld a,(0e029h)		;48ff   ; que golpe tiene el 2
	or a			;4902
	jr z,suena_tocado		;4903
	dec a			;4905
	ld (hl),08fh		;4906   ; UPPER
	jr z,suena_tocado		;4908
	ld (hl),08eh		;490a   ; STRAIGHT
suena_tocado:
	ld a,(0e05fh)		;490c   ; el 1, tocado
	cp 00fh		;490f   ; a los 15 cuadros de encajar
	jr nz,suena_tocado_2		;4911
	ld (hl),089h		;4913   ; le han dado al 1
suena_tocado_2:
	ld a,(0e060h)		;4915   ; el 2, tocado
	cp 00fh		;4918
	jr nz,suena_caida		;491a
	ld (hl),088h		;491c   ; le han dado al 2
suena_caida:
	bit 0,(iy+011h)		;491e   ; solo con uno en el suelo
	jr nz,suena_segundo		;4922
	ld a,(0e043h)		;4924   ; la cuenta
	cp 001h		;4927
	jr nz,suena_segundo		;4929
	ld a,(0e005h)		;492b   ; los cuadros del segundo
	cp 001h		;492e
	jr nz,suena_segundo		;4930
	ld (hl),08ah		;4932   ; el publico, al acabar el "uno"
suena_segundo:
	bit 0,(iy+011h)		;4934   ; toca la cuenta?
	jr nz,sonidos_hechos		;4938
	ld a,(0e005h)		;493a   ; los cuadros del segundo
	cp 018h		;493d
	jr nz,sonidos_hechos		;493f
	ld (hl),084h		;4941   ; un golpe por cada numero de la cuenta
sonidos_hechos:
	ret			;4943

; ----------------------------------------------------------------------
; ===== PINTAR LOS BOXEADORES =====
; Cada uno son 8 filas de 4 casillas. Se pinta uno en cada cuadro, por turno: primero se borra donde estaba y luego se pone donde esta.
; ----------------------------------------------------------------------
pinta_boxeadores:
	bit 0,(iy+00ah)		;4944   ; toca pintar los boxeadores?
	ret nz			;4948
	ld a,(0e05ah)		;4949   ; el contador de cuadros
	bit 0,a		;494c   ; en los cuadros pares, el 1
	jr z,pinta_el_1		;494e
	jr pinta_el_2		;4950
pinta_el_1:
	bit 3,(iy+00ah)		;4952   ; se le estan cambiando los dibujos: que no se vea a medias
	ret nz			;4956
	bit 1,(iy+00ah)		;4957   ; el 1 no hace falta borrarlo?
	res 1,(iy+00ah)		;495b   ; quita: el 1 no hace falta borrarlo
	jr nz,pone_el_1		;495f   ; si se acaba de limpiar la lona no hay que borrar
	ld hl,(0e023h)		;4961   ; donde se pinto el 1
	ld de,0b1dch		;4964   ; lona vacia
	ld bc,00804h		;4967
	call bloque		;496a
pone_el_1:
	ld a,(0e021h)		;496d   ; x del 1
	srl a		;4970   ; x va de dos en dos puntos: cuatro por casilla
	srl a		;4972
	ld de,(0e030h)		;4974   ; el dibujo del 1
	ld hl,03900h		;4978   ; fila 8
	ld c,a			;497b
	ld b,000h		;497c
	add hl,bc			;497e
	ld (0e023h),hl		;497f   ; donde se pinto el 1
	ld bc,00804h		;4982
	call bloque		;4985
	ret			;4988
pinta_el_2:
	bit 4,(iy+00ah)		;4989   ; se le estan cambiando los dibujos
	ret nz			;498d
	bit 2,(iy+00ah)		;498e   ; el 2 no hace falta borrarlo?
	res 2,(iy+00ah)		;4992   ; quita: el 2 no hace falta borrarlo
	jr nz,pone_el_2		;4996   ; no hay que borrar
	ld hl,(0e025h)		;4998   ; donde se pinto el 2
	ld de,0b1dch		;499b   ; lona vacia
	ld bc,00804h		;499e
	call bloque		;49a1
pone_el_2:
	ld a,(0e022h)		;49a4   ; x del 2
	srl a		;49a7   ; a casillas
	srl a		;49a9
	ld de,(0e032h)		;49ab   ; el dibujo del 2
	ld hl,03900h		;49af   ; fila 8
	ld c,a			;49b2
	ld b,000h		;49b3
	add hl,bc			;49b5
	ld (0e025h),hl		;49b6   ; donde se pinto el 2
	ld bc,00804h		;49b9
	call bloque		;49bc
	ret			;49bf
sube_sprites:		; Los ocho sprites, de 0xE100 a la VRAM
	bit 0,(iy+00bh)		;49c0   ; toca subir los sprites?
	ret nz			;49c4
	ld hl,03b00h		;49c5
	ld de,0e100h		;49c8   ; la copia de los sprites
	ld bc,00020h		;49cb   ; ocho de cuatro bytes
	call a_la_vram		;49ce
	ret			;49d1

; ----------------------------------------------------------------------
; ===== UNO EN EL SUELO: LA CUENTA =====
; Al caer se sortea en que numeros se levanta (0x4C81, 0x4CA9). 0xE048 y 0xE049 son la etapa de cada uno: 0, tumbado; 1, de rodillas; 2, de pie.
; ----------------------------------------------------------------------
cuenta:
	bit 0,(iy+011h)		;49d2   ; toca la cuenta?
	ret nz			;49d6
	bit 1,(iy+011h)		;49d7   ; bit 1: acaba de caer
	jp z,sigue_la_cuenta		;49db
	call carga_caidos		;49de   ; los dibujos de los caidos, encima de los de pie
	ld a,004h		;49e1   ; el publico se agita: cada 4 cuadros en vez de 10 o 16
	ld (0e06ah),a		;49e3   ; cada cuanto se mueve el publico
	ld hl,0b21ch		;49e6
	ld (0e030h),hl		;49e9   ; el dibujo del 1
	ld hl,0b29ch		;49ec
	ld (0e032h),hl		;49ef   ; el dibujo del 2
	xor a			;49f2
	ld (0e05fh),a		;49f3   ; el 1, tocado
	ld (0e060h),a		;49f6   ; el 2, tocado
	ld (0e034h),a		;49f9   ; lo que le queda al golpe del 1
	ld (0e035h),a		;49fc   ; lo que le queda al golpe del 2
	ld (0e048h),a		;49ff   ; la etapa del 1
	ld (0e049h),a		;4a02   ; la etapa del 2
	ld (0e043h),a		;4a05   ; la cuenta
	res 7,(iy+011h)		;4a08   ; quita: el 1 ya se ha movido
	res 6,(iy+011h)		;4a0c   ; quita: el 2 ya se ha movido
	call pinta_lona		;4a10   ; la lona limpia
	ld hl,0e02ah		;4a13   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	bit 0,(hl)		;4a16   ; ha caido el 1
	jr z,cuenta_cae_2		;4a18
	ld a,(0e00fh)		;4a1a   ; la energia del 1
	cp 020h		;4a1d   ; con 32 o mas de energia se levanta seguro
	ld de,0e044h		;4a1f   ; cuando se levanta el 1
	jr nc,sorteo_facil_1		;4a22
	call sortea_dificil		;4a24   ; con menos, puede que no
	jr cuenta_cae_2		;4a27
sorteo_facil_1:
	call sortea_facil		;4a29
cuenta_cae_2:
	ld hl,0e02bh		;4a2c   ; el estado del 2
	bit 0,(hl)		;4a2f   ; ha caido el 2
	jr z,cuenta_empieza		;4a31
	ld a,(0e010h)		;4a33   ; la energia del 2
	cp 020h		;4a36   ; lo mismo con su energia
	ld de,0e046h		;4a38   ; cuando se levanta el 2
	jr nc,sorteo_facil_2		;4a3b
	call sortea_dificil		;4a3d
	jr cuenta_empieza		;4a40
sorteo_facil_2:
	call sortea_facil		;4a42
cuenta_empieza:
	call coloca_los_tres		;4a45   ; el sitio de cada uno y el del arbitro
	call a_casillas		;4a48   ; a casillas
	ld a,0ffh		;4a4b   ; nadie pulsa nada
	ld (0e00bh),a		;4a4d   ; los mandos del 1
	ld (0e00ch),a		;4a50   ; los del 2
	ld a,(0e048h)		;4a53   ; la etapa que habra que borrar
	ld (0e050h),a		;4a56   ; la etapa pintada del 1
	ld a,(0e049h)		;4a59   ; la etapa del 2
	ld (0e051h),a		;4a5c   ; la etapa pintada del 2
	res 1,(iy+011h)		;4a5f   ; quita: acaba de caer
	ret			;4a63
coloca_los_tres:
	res 3,(iy+011h)		;4a64   ; quita: arbitro a la derecha del caido
	res 4,(iy+011h)		;4a68   ; quita: arbitro a la izquierda
	res 5,(iy+011h)		;4a6c   ; quita: los dos en el suelo
	ld a,(0e02bh)		;4a70   ; el estado del 2
	ld c,a			;4a73
	ld a,(0e02ah)		;4a74   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	and c			;4a77
	bit 0,a		;4a78   ; los dos a la vez?
	jp nz,caen_los_dos		;4a7a
	bit 0,c		;4a7d   ; ha caido el 2
	jr nz,cae_el_2		;4a7f
	ld a,002h		;4a81   ; cae el 1: el 2 se queda de pie
	ld (0e049h),a		;4a83   ; la etapa del 2
	ld hl,04cc9h		;4a86   ; el 1, tumbado
	ld (0e04ah),hl		;4a89   ; la ficha de la etapa del 1
	ld hl,04ce7h		;4a8c   ; el 2, de pie
	ld (0e04ch),hl		;4a8f   ; la ficha de la etapa del 2
	ld a,062h		;4a92   ; y se va a su rincon
	ld (0e022h),a		;4a94   ; x del 2
	ld a,(0e021h)		;4a97   ; x del 1
	sub 010h		;4a9a   ; el caido ocupa mas sitio: empieza 32 puntos mas a la izquierda
	cp 008h		;4a9c
	jr nc,caido_1_puesto		;4a9e   ; sin salirse por la izquierda
	ld a,008h		;4aa0
	ld (0e021h),a		;4aa2   ; x del 1
	jr arbitro_del_1		;4aa5
caido_1_puesto:
	ld (0e021h),a		;4aa7   ; x del 1
arbitro_del_1:
	ld a,(0e021h)		;4aaa   ; x del 1
	cp 028h		;4aad   ; segun donde caiga, el arbitro se pone a su derecha...
	jr nc,arbitro_del_1_izq		;4aaf
	add a,020h		;4ab1
	ld (0e06ch),a		;4ab3   ; donde esta el arbitro
	set 3,(iy+011h)		;4ab6   ; arbitro a la derecha del caido
	ret			;4aba
arbitro_del_1_izq:
	sub 014h		;4abb   ; ...o a su izquierda
	ld (0e06ch),a		;4abd   ; donde esta el arbitro
	set 4,(iy+011h)		;4ac0   ; arbitro a la izquierda
	ret			;4ac4
cae_el_2:
	ld a,002h		;4ac5   ; el 1 se queda de pie
	ld (0e048h),a		;4ac7   ; la etapa del 1
	ld hl,04cd5h		;4aca   ; el 1, de pie
	ld (0e04ah),hl		;4acd   ; la ficha de la etapa del 1
	ld hl,04cdbh		;4ad0   ; el 2, tumbado
	ld (0e04ch),hl		;4ad3   ; la ficha de la etapa del 2
	ld a,014h		;4ad6   ; el 1, a su rincon
	ld (0e021h),a		;4ad8   ; x del 1
	ld a,(0e022h)		;4adb   ; x del 2
	cp 059h		;4ade   ; sin salirse por la derecha
	jr c,arbitro_del_2		;4ae0
	ld a,058h		;4ae2
	ld (0e022h),a		;4ae4   ; x del 2
arbitro_del_2:
	ld a,(0e022h)		;4ae7   ; x del 2
	cp 03ch		;4aea   ; segun donde caiga,
	jr c,arbitro_del_2_der		;4aec
	sub 014h		;4aee   ; a su izquierda...
	ld (0e06ch),a		;4af0   ; donde esta el arbitro
	set 4,(iy+011h)		;4af3   ; arbitro a la izquierda
	ret			;4af7
arbitro_del_2_der:
	add a,020h		;4af8   ; ...o a su derecha
	ld (0e06ch),a		;4afa   ; donde esta el arbitro
	set 3,(iy+011h)		;4afd   ; arbitro a la derecha del caido
	ret			;4b01

; ----------------------------------------------------------------------
; Los dos a la vez. Hay dos instrucciones cambiadas: "ld a,14h / ld a,(E021h)" y "ld a,34h / ld a,(E06Ch)" leen donde habia que escribir (3A por 32), asi que
; el boxeador 1 y el arbitro no se colocarian. No se nota porque aqui no se llega nunca (ver 0x46B3).
; ----------------------------------------------------------------------
caen_los_dos:
	ld hl,04cc9h		;4b02   ; el 1, tumbado
	ld (0e04ah),hl		;4b05   ; la ficha de la etapa del 1
	ld hl,04cdbh		;4b08   ; el 2, tumbado
	ld (0e04ch),hl		;4b0b   ; la ficha de la etapa del 2
	ld a,014h		;4b0e   ; este valor se pierde:
	ld a,(0e021h)		;4b10   ; tendria que ser ld (0xE021),a
	ld a,034h		;4b13   ; y este:
	ld a,(0e06ch)		;4b15   ; tendria que ser ld (0xE06C),a
	ld a,048h		;4b18   ; este si se guarda
	ld (0e022h),a		;4b1a   ; x del 2
	set 5,(iy+011h)		;4b1d   ; los dos en el suelo
	ret			;4b21
a_casillas:		; Las dos posiciones, de pasos de dos puntos a casillas
	ld a,(0e021h)		;4b22   ; x del 1
	srl a		;4b25
	srl a		;4b27
	ld (0e04eh),a		;4b29   ; la casilla del 1 en la cuenta
	ld (0e053h),a		;4b2c   ; la casilla pintada del 1
	ld a,(0e022h)		;4b2f   ; x del 2
	srl a		;4b32
	srl a		;4b34
	ld (0e04fh),a		;4b36   ; la casilla del 2 en la cuenta
	ld (0e054h),a		;4b39   ; la casilla pintada del 2
	ret			;4b3c
sigue_la_cuenta:
	ld a,(0e02ah)		;4b3d   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	bit 0,a		;4b40   ; esta el 1 en el suelo?
	jr z,no_es_el_1		;4b42
	call caido_1		;4b44
	jr cuenta_el_2		;4b47
no_es_el_1:
	ld hl,04cd5h		;4b49   ; de pie
	ld (0e04ah),hl		;4b4c   ; la ficha de la etapa del 1
cuenta_el_2:
	ld a,(0e02bh)		;4b4f   ; el estado del 2
	bit 0,a		;4b52   ; y el 2?
	jr z,no_es_el_2		;4b54
	call caido_2		;4b56
	jr brazo_del_arbitro		;4b59
no_es_el_2:
	ld hl,04ce7h		;4b5b   ; de pie
	ld (0e04ch),hl		;4b5e   ; la ficha de la etapa del 2
brazo_del_arbitro:
	ld hl,0b53eh		;4b61   ; la primera mitad del segundo, los dos brazos arriba y la boca abierta
	ld (0e06dh),hl		;4b64   ; la postura del arbitro
	ld a,(0e005h)		;4b67   ; los cuadros del segundo
	cp 018h		;4b6a   ; la segunda mitad,
	jr nc,se_ha_levantado		;4b6c
	bit 3,(iy+011h)		;4b6e   ; arbitro a la derecha del caido?
	jr nz,brazo_derecho		;4b72
	bit 4,(iy+011h)		;4b74   ; arbitro a la izquierda?
	jr nz,brazo_izquierdo		;4b78
	ld hl,0b4eeh		;4b7a   ; los dos abajo
	jr pone_brazo		;4b7d
brazo_derecho:
	ld hl,0b566h		;4b7f   ; abajo el de nuestra izquierda
	jr pone_brazo		;4b82
brazo_izquierdo:
	ld hl,0b58eh		;4b84   ; abajo el de nuestra derecha
pone_brazo:
	ld (0e06dh),hl		;4b87   ; la postura del arbitro
se_ha_levantado:
	ld hl,0e02ah		;4b8a   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld a,(0e02bh)		;4b8d   ; el estado del 2
	or (hl)			;4b90
	bit 0,a		;4b91   ; nadie en el suelo?
	jr z,vuelve_la_pelea		;4b93
	bit 1,a		;4b95   ; o ha oido el diez?
	ret z			;4b97
vuelve_la_pelea:
	call pinta_lona		;4b98   ; lona limpia
	call carga_ring		;4b9b   ; los dibujos de pie
	set 1,(iy+00ah)		;4b9e   ; el 1 no hace falta borrarlo
	set 2,(iy+00ah)		;4ba2   ; el 2 no hace falta borrarlo
	ld hl,03a2fh		;4ba6   ; donde sale el numero de la cuenta
	ld de,0b19ch		;4ba9   ; dos casillas por dos de suelo
	ld bc,00202h		;4bac
	call bloque		;4baf
	res 1,(iy+011h)		;4bb2   ; quita: acaba de caer
	set 0,(iy+013h)		;4bb6   ; no: el numero de la cuenta
	set 0,(iy+010h)		;4bba   ; no: pintar al caido
	ld a,010h		;4bbe   ; el publico, tranquilo
	ld (0e06ah),a		;4bc0   ; cada cuanto se mueve el publico
	ret			;4bc3

; ----------------------------------------------------------------------
; Un segundo mas en el suelo: 0xE044 apunta al siguiente numero en que cambia de postura. Un 0 en la lista es que ya pelea.
; ----------------------------------------------------------------------
caido_1:
	ld a,(0e043h)		;4bc4   ; la cuenta
	cp 00ah		;4bc7   ; diez
	jr nz,caido_1_cambia		;4bc9
	ld hl,0e02ah		;4bcb   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	res 0,(hl)		;4bce   ; ya no esta "en el suelo"...
	set 1,(hl)		;4bd0   ; ...sino fuera de combate
	ld hl,0e06fh		;4bd2   ; quien ha oido el diez: 0 el 1, 1 el 2
	set 0,(hl)		;4bd5   ; el final sabe que ha sido asi
	res 0,(iy+00eh)		;4bd7   ; si: pintar los puntos
	call apunta_el_asalto		;4bdb   ; los puntos del asalto a medias
	call pinta_puntos		;4bde   ; a la pantalla
	ret			;4be1
caido_1_cambia:
	ld hl,(0e044h)		;4be2   ; cuando se levanta el 1
	ld a,(0e043h)		;4be5   ; la cuenta
	cp (hl)			;4be8   ; le toca?
	jr nz,caido_1_dibujo		;4be9
	inc hl			;4beb   ; el siguiente
	ld (0e044h),hl		;4bec   ; cuando se levanta el 1
	ld a,(hl)			;4bef
	or a			;4bf0   ; un cero:
	jr nz,caido_1_sube		;4bf1
	ld hl,0e02ah		;4bf3   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	res 0,(hl)		;4bf6   ; a pelear
	ret			;4bf8
caido_1_sube:
	ld hl,0e048h		;4bf9   ; otra etapa: rodillas, de pie
	inc (hl)			;4bfc
caido_1_dibujo:
	ld hl,0e048h		;4bfd   ; la etapa del 1
	ld e,(hl)			;4c00
	ld l,006h		;4c01   ; seis bytes por etapa
	call multiplica		;4c03
	ld de,04cc9h		;4c06
	add hl,de			;4c09
	ld (0e04ah),hl		;4c0a   ; la ficha de la etapa del 1
	ld a,(0e048h)		;4c0d   ; la etapa del 1
	or a			;4c10   ; tumbado
	ret z			;4c11
	bit 7,(iy+011h)		;4c12   ; una sola vez:
	ret nz			;4c16
	ld a,(0e04eh)		;4c17   ; la casilla del 1 en la cuenta
	add a,003h		;4c1a   ; tres casillas a la derecha
	ld (0e04eh),a		;4c1c   ; la casilla del 1 en la cuenta
	ld a,(0e021h)		;4c1f   ; x del 1
	add a,00ch		;4c22   ; y su x, lo mismo
	ld (0e021h),a		;4c24   ; x del 1
	set 7,(iy+011h)		;4c27   ; el 1 ya se ha movido
	ret			;4c2b
caido_2:
	ld a,(0e043h)		;4c2c   ; la cuenta
	cp 00ah		;4c2f   ; diez
	jr nz,caido_2_cambia		;4c31
	ld hl,0e02bh		;4c33   ; el estado del 2
	res 0,(hl)		;4c36
	set 1,(hl)		;4c38
	ld hl,0e06fh		;4c3a   ; quien ha oido el diez: 0 el 1, 1 el 2
	set 1,(hl)		;4c3d   ; el final sabe que ha sido asi
	res 0,(iy+00eh)		;4c3f   ; si: pintar los puntos
	call apunta_el_asalto		;4c43   ; los puntos del asalto a medias
	call pinta_puntos		;4c46
	ret			;4c49
caido_2_cambia:
	ld hl,(0e046h)		;4c4a   ; cuando se levanta el 2
	cp (hl)			;4c4d   ; le toca?
	jr nz,caido_2_dibujo		;4c4e
	inc hl			;4c50
	ld (0e046h),hl		;4c51   ; cuando se levanta el 2
	ld a,(hl)			;4c54
	or a			;4c55   ; un cero:
	jr nz,caido_2_sube		;4c56
	ld hl,0e02bh		;4c58   ; el estado del 2
	res 0,(hl)		;4c5b   ; a pelear
	ret			;4c5d
caido_2_sube:
	ld hl,0e049h		;4c5e   ; la etapa del 2
	inc (hl)			;4c61
caido_2_dibujo:
	ld hl,0e049h		;4c62   ; la etapa del 2
	ld e,(hl)			;4c65
	ld l,006h		;4c66   ; seis bytes por etapa
	call multiplica		;4c68
	ld de,04cdbh		;4c6b
	add hl,de			;4c6e
	ld (0e04ch),hl		;4c6f   ; la ficha de la etapa del 2
	ld a,(0e049h)		;4c72   ; la etapa del 2
	or a			;4c75
	ret z			;4c76
	bit 6,(iy+011h)		;4c77   ; el 2 ya se ha movido?
	ret nz			;4c7b
	set 6,(iy+011h)		;4c7c   ; el 2 ya se ha movido
	ret			;4c80
sortea_dificil:		; Con menos de 32 de energia: 76 de 256 cada una de las tres primeras listas, 12 la cuarta y 16 la quinta. Las dos ultimas son no levantarse
	call sorteo_5		;4c81
	sla c		;4c84   ; cuatro bytes por lista
	sla c		;4c86
	ld b,000h		;4c88
	ld hl,04cedh		;4c8a
	add hl,bc			;4c8d   ; la lista
	ex de,hl			;4c8e
	ld (hl),e			;4c8f   ; al puntero de quien ha caido
	inc hl			;4c90
	ld (hl),d			;4c91
	ret			;4c92
sorteo_5:
	ld c,000h		;4c93
	call azar		;4c95
	sub 04ch		;4c98
	ret c			;4c9a
	inc c			;4c9b
	sub 04ch		;4c9c
	ret c			;4c9e
	inc c			;4c9f
	sub 04ch		;4ca0
	ret c			;4ca2
	inc c			;4ca3
	sub 00ch		;4ca4
	ret c			;4ca6
	inc c			;4ca7
	ret			;4ca8
sortea_facil:		; Con 32 o mas: 89, 89 y 78 de 256. Siempre se levanta
	call sorteo_3		;4ca9
	sla c		;4cac
	sla c		;4cae
	ld b,000h		;4cb0
	ld hl,04cedh		;4cb2
	add hl,bc			;4cb5   ; la lista
	ex de,hl			;4cb6
	ld (hl),e			;4cb7
	inc hl			;4cb8
	ld (hl),d			;4cb9
	ret			;4cba
sorteo_3:
	ld c,000h		;4cbb
	call azar		;4cbd
	sub 059h		;4cc0
	ret c			;4cc2
	inc c			;4cc3
	sub 059h		;4cc4
	ret c			;4cc6
	inc c			;4cc7
	ret			;4cc8

; ----------------------------------------------------------------------
; DATOS etapas_del_caido
;   0x4cc9..0x4ced  (36 bytes)

; ----------------------------------------------------------------------
; Como se pinta cada etapa: columnas, filas, dibujo y sitio en la VRAM. Tres del 1 y tres del 2.
; ----------------------------------------------------------------------
DATA_etapas_del_caido:
	defb 008h,003h	; 4cc9
	defw 0b3dch,039a0h	; 4ccb  -> DATA_caido_1_tumbado 0x39a0
	defb 005h,006h	; 4ccf
	defw 0b3f4h,03940h	; 4cd1  -> DATA_caido_1_rodillas 0x3940
	defb 003h,008h	; 4cd5
	defw 0b412h,03900h	; 4cd7  -> DATA_caido_1_de_pie 0x3900
	defb 008h,003h	; 4cdb
	defw 0b42ah,039a0h	; 4cdd  -> DATA_caido_2_tumbado 0x39a0
	defb 005h,006h	; 4ce1
	defw 0b442h,03940h	; 4ce3  -> DATA_caido_2_rodillas 0x3940
	defb 003h,008h	; 4ce7
	defw 0b460h,03900h	; 4ce9  -> DATA_caido_2_de_pie 0x3900

; ----------------------------------------------------------------------
; DATOS listas_de_levantarse: 3-5-7; 4-6-8; 5-7-9; 6 y ya no sigue; nada
;   0x4ced..0x4d01  (20 bytes)

; ----------------------------------------------------------------------
; En que numero de la cuenta se pone de rodillas, en cual de pie y en cual vuelve a pelear.
; ----------------------------------------------------------------------
DATA_listas_de_levantarse:
	defb 003h,005h,007h,000h	; 4ced
	defb 004h,006h,008h,000h	; 4cf1
	defb 005h,007h,009h,000h	; 4cf5
	defb 006h,0ffh,0ffh,0ffh	; 4cf9
	defb 0ffh,0ffh,0ffh,0ffh	; 4cfd

; ======================================================================
; CODIGO 0x4d01..0x4f18  (535 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS PUNTOS DEL ASALTO =====
; Diez para cada uno. Al que se ha caido mas veces se le quitan dos por cada caida de diferencia; y si las energias se llevan mas de 32, un punto arriba o abajo
; segun quien este mas entero. Sin diferencia de caidas, el mas cansado se queda en nueve.
; ----------------------------------------------------------------------
apunta_el_asalto:
	ld a,00ah		;4d01   ; diez cada uno
	ld (0e058h),a		;4d03   ; los puntos de este asalto, del 1
	ld (0e059h),a		;4d06   ; los del 2
	call descuentos		;4d09   ; los descuentos
	ld a,(0e037h)		;4d0c   ; los puntos del 1
	ld hl,0e058h		;4d0f   ; los puntos de este asalto, del 1
	add a,(hl)			;4d12   ; y al total
	ld (0e037h),a		;4d13   ; los puntos del 1
	ld a,(0e038h)		;4d16   ; los puntos del 2
	ld hl,0e059h		;4d19   ; los del 2
	add a,(hl)			;4d1c
	ld (0e038h),a		;4d1d   ; los puntos del 2
	ret			;4d20
descuentos:
	ld b,000h		;4d21
	ld a,(0e00fh)		;4d23   ; la energia del 1
	ld hl,0e010h		;4d26   ; la energia del 2
	sub (hl)			;4d29   ; la diferencia de energia
	jr nc,compara_caidas		;4d2a
	neg		;4d2c
	set 1,b		;4d2e   ; bit 1: el 1 esta mas cansado
compara_caidas:
	ld c,a			;4d30
	ld a,(0e056h)		;4d31   ; las caidas del 1 en el asalto
	ld hl,0e057h		;4d34   ; las caidas del 2
	sub (hl)			;4d37   ; las del 1 menos las del 2
	jr z,sin_caidas		;4d38   ; iguales
	jr nc,quita_por_caidas		;4d3a
	set 0,b		;4d3c   ; bit 0: se ha caido mas el 2
	neg		;4d3e
quita_por_caidas:
	sla a		;4d40   ; dos por caida
	sub 00ah		;4d42   ; 10 menos eso
	neg		;4d44
	bit 0,b		;4d46
	jr nz,quita_al_2		;4d48
	ld hl,0e058h		;4d4a   ; los puntos de este asalto, del 1
	ld (hl),a			;4d4d   ; al 1
	ld a,c			;4d4e
	cp 020h		;4d4f
	ret c			;4d51   ; la energia es parecida
	jr retoca_al_1		;4d52
quita_al_2:
	ld hl,0e059h		;4d54   ; los del 2
	ld (hl),a			;4d57   ; al 2
	ld a,c			;4d58
	cp 020h		;4d59
	ret c			;4d5b   ; la energia es parecida
	bit 1,b		;4d5c
	jr z,uno_menos		;4d5e
uno_mas:
	inc (hl)			;4d60
	ret			;4d61
uno_menos:
	dec (hl)			;4d62
	ret			;4d63
retoca_al_1:
	bit 1,b		;4d64
	jr nz,uno_menos		;4d66
	jr uno_mas		;4d68
sin_caidas:
	ld a,020h		;4d6a
	cp c			;4d6c
	ret nc			;4d6d   ; por 32 o menos, diez a diez
	bit 1,b		;4d6e
	ld hl,0e058h		;4d70   ; los puntos de este asalto, del 1
	jr nz,nueve		;4d73
	ld hl,0e059h		;4d75   ; los del 2
nueve:
	dec (hl)			;4d78
	ret			;4d79

; ----------------------------------------------------------------------
; ===== EL RIVAL: QUE TECLAS "PULSA" EL PROGRAMA =====
; Rellena 0xE00C, el mando del boxeador 2, como si fuera un jugador: a cero, pulsada (bits 0 a 5: arriba, abajo, izquierda, derecha, golpe, cambio). Todo sale de
; comparar un numero al azar con los 26 ajustes del nivel (0xE280-0xE299), en cuatro pasos: andar, acometer, cubrirse y pegar.
; ----------------------------------------------------------------------
rival:
	bit 0,(iy+014h)		;4d7a   ; a dos jugadores, nada
	ret nz			;4d7e
	bit 0,(iy+000h)		;4d7f   ; toca los mandos?
	ret nz			;4d83
	bit 2,(iy+000h)		;4d84   ; dando o encajando no decide
	ret nz			;4d88
	ld ix,0e00bh		;4d89   ; los mandos del 1
	ld (ix+001h),0ffh		;4d8d   ; nada pulsado
	call apunta_golpes		;4d91   ; apunta con que le pegan (nadie lo mira luego)
	call rival_anda		;4d94   ; andar
	call rival_acomete		;4d97   ; acometer
	call rival_se_cubre		;4d9a   ; cubrirse
	jp rival_pega		;4d9d   ; pegar
rival_anda:
	ld a,(0e062h)		;4da0   ; los segundos de acometida
	or a			;4da3   ; acometiendo no: ya lo lleva 0x4E3B
	ret nz			;4da4
	ld a,(0e006h)		;4da5   ; los segundos
	cp 059h		;4da8   ; el primer segundo del asalto
	jr nc,rival_saluda		;4daa
	cp 058h		;4dac   ; el segundo siguiente: adelante
	jr nc,rival_avanza		;4dae
	call azar		;4db0
	cp 014h		;4db3   ; 20 de cada 256 cuadros mueve los pies
	ret nc			;4db5
	ld a,(0e022h)		;4db6   ; x del 2
	ld hl,0e021h		;4db9   ; x del 1
	sub (hl)			;4dbc   ; los pasos que los separan
	cp 01ch		;4dbd   ; a siete casillas o mas, adelante
	jr nc,rival_avanza		;4dbf
	call azar		;4dc1
	cp 040h		;4dc4   ; mas cerca, una vez de cada cuatro, atras
	jr nc,rival_avanza		;4dc6
	res 3,(ix+001h)		;4dc8   ; a la derecha
	set 2,(ix+001h)		;4dcc   ; suelta izquierda
	ret			;4dd0
rival_saluda:
	bit 3,(ix+000h)		;4dd1   ; de salida solo se acerca si se acerca el 1
	ret nz			;4dd5
rival_avanza:
	set 3,(ix+001h)		;4dd6   ; a la izquierda
	res 2,(ix+001h)		;4dda   ; pulsa izquierda
	ret			;4dde

; ----------------------------------------------------------------------
; Aprende: cada vez que mira si se cubre de un golpe, el ajuste de ese golpe (JAB, UPPER o STRAIGHT) puede subir en uno, y se queda subido hasta que acabe el
; asalto. En las partidas medidas sube poco, porque pegando o tocado no mira. Al pasar de 255 vuelve a 0: no hay tope en el inc de 0x4E1C.
; ----------------------------------------------------------------------
rival_se_cubre:
	ld a,(0e028h)		;4ddf   ; que golpe tiene el 1
	or a			;4de2
	jr nz,cubrirse_largo		;4de3   ; el que da el 1
	ld a,(0e280h)		;4de5   ; lo que dura un golpe del 1
	sub 002h		;4de8   ; un JAB, en los dos cuadros que siguen a la salida
	ld c,a			;4dea
	ld a,(0e034h)		;4deb   ; lo que le queda al golpe del 1
	cp c			;4dee
	ld hl,0e296h		;4def   ; lo que se cubre del JAB
	jr nc,aprende		;4df2
	ret			;4df4
cubrirse_largo:
	ld a,(0e280h)		;4df5   ; lo que dura un golpe del 1
	srl a		;4df8
	add a,004h		;4dfa   ; los otros, una sola vez: cuatro cuadros antes de que lleguen
	ld c,a			;4dfc
	ld a,(0e034h)		;4dfd   ; lo que le queda al golpe del 1
	cp c			;4e00
	ret nz			;4e01
	ld a,(0e028h)		;4e02   ; que golpe tiene el 1
	dec a			;4e05
	ld hl,0e297h		;4e06   ; del UPPER
	jr z,aprende		;4e09
	dec a			;4e0b
	ld hl,0e298h		;4e0c   ; del STRAIGHT
	jr z,aprende		;4e0f
	ret			;4e11
aprende:
	ld a,(0e299h)		;4e12   ; lo deprisa que aprende
	ld c,a			;4e15
	call azar		;4e16
	cp c			;4e19
	jr nc,se_cubre_o_no		;4e1a
	inc (hl)			;4e1c   ; un poco mas para la proxima
se_cubre_o_no:
	call azar		;4e1d
	cp (hl)			;4e20
	ret nc			;4e21
	ld hl,0e02ah		;4e22   ; a que altura pega el 1
	bit 7,(hl)		;4e25
	jr z,cubre_abajo		;4e27
	res 0,(ix+001h)		;4e29   ; arriba: arriba
	set 1,(ix+001h)		;4e2d   ; suelta abajo
	ret			;4e31
cubre_abajo:
	res 1,(ix+001h)		;4e32   ; abajo: abajo
	set 0,(ix+001h)		;4e36   ; suelta arriba
	ret			;4e3a
rival_pega:
	ld a,(0e035h)		;4e3b   ; lo que le queda al golpe del 2
	or a			;4e3e   ; ya esta dando
	ret nz			;4e3f
	ld a,(0e036h)		;4e40   ; las distancias
	cpl			;4e43   ; 1 = a tiro
	and 0c0h		;4e44
	jr z,pega_de_lejos		;4e46
	ld a,(0e062h)		;4e48   ; los segundos de acometida
	or a			;4e4b   ; acometiendo:
	jr z,pega_de_cerca		;4e4c
	res 2,(ix+001h)		;4e4e   ; a por el
	set 3,(ix+001h)		;4e52   ; suelta derecha
	ld a,(0e05ah)		;4e56   ; el contador de cuadros
	bit 0,a		;4e59   ; y pega en un cuadro si y otro no
	jr z,lanza_golpe		;4e5b
	ret			;4e5d
pega_de_cerca:
	call azar		;4e5e
	ld hl,0e286h		;4e61   ; el ajuste de pegar a tiro
	cp (hl)			;4e64
	ret nc			;4e65
lanza_golpe:
	call azar		;4e66
	ld hl,0e282h		;4e69   ; el de buscar el hueco
	cp (hl)			;4e6c
	call c,busca_el_hueco		;4e6d   ; pega a la altura que el 1 no cubre
	call elige_golpe		;4e70   ; con que
	res 4,(ix+001h)		;4e73   ; golpe
	ret			;4e77
pega_de_lejos:
	ld a,(0e062h)		;4e78   ; los segundos de acometida
	or a			;4e7b   ; acometiendo:
	jr z,pega_al_aire		;4e7c
	ld a,(0e05ah)		;4e7e   ; el contador de cuadros
	bit 0,a		;4e81
	jr z,pega_al_aire		;4e83
	res 2,(ix+001h)		;4e85   ; a por el
	set 3,(ix+001h)		;4e89   ; suelta derecha
pega_al_aire:
	call azar		;4e8d
	ld hl,0e283h		;4e90   ; el ajuste de pegar sin llegar
	cp (hl)			;4e93
	ret nc			;4e94
	jr lanza_golpe		;4e95
busca_el_hueco:
	ld hl,0e02ah		;4e97   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	bit 7,(hl)		;4e9a   ; el 1 cubre arriba?
	jr z,hueco_arriba		;4e9c
	res 1,(ix+001h)		;4e9e   ; pulsa abajo
	set 0,(ix+001h)		;4ea2   ; si: abajo
	ret			;4ea6
hueco_arriba:
	res 0,(ix+001h)		;4ea7   ; pulsa arriba
	set 1,(ix+001h)		;4eab   ; no: arriba
	ret			;4eaf

; ----------------------------------------------------------------------
; Los tres ajustes de elegir suman 255 en los cinco niveles (0xE287-0xE289), pero el tercero no se lee: el STRAIGHT es lo que sobra.
; ----------------------------------------------------------------------
elige_golpe:
	call azar		;4eb0
	ld hl,0e287h		;4eb3   ; ajuste: el reparto, JAB
	sub (hl)			;4eb6   ; JAB
	ld c,000h		;4eb7
	jr c,golpe_elegido		;4eb9
	ld hl,0e288h		;4ebb   ; ajuste: el reparto, UPPER
	sub (hl)			;4ebe   ; UPPER
	inc c			;4ebf
	jr c,golpe_elegido		;4ec0
	inc c			;4ec2   ; STRAIGHT
golpe_elegido:
	ld a,c			;4ec3
	ld (0e029h),a		;4ec4   ; que golpe tiene el 2
	ret			;4ec7
rival_acomete:		; Una vez por segundo puede lanzarse a acometer, y son varios segundos
	ld a,(0e005h)		;4ec8   ; los cuadros del segundo
	cp 001h		;4ecb   ; el ultimo cuadro del segundo
	ret nz			;4ecd
	call azar		;4ece
	ld hl,0e284h		;4ed1   ; el ajuste de acometer
	cp (hl)			;4ed4
	ret nc			;4ed5
	ld a,(0e285h)		;4ed6   ; cuantos segundos
	ld (0e062h),a		;4ed9   ; los segundos de acometida
	ret			;4edc

; ----------------------------------------------------------------------
; Cuenta los golpes del 1, por clase, y guarda en tres bytes en que orden los dio. No lo lee ninguna instruccion de la ROM.
; ----------------------------------------------------------------------
apunta_golpes:
	ld a,(0e034h)		;4edd   ; lo que le queda al golpe del 1
	cp 001h		;4ee0   ; cuando acaba uno
	ret nz			;4ee2
	ld hl,0e063h		;4ee3   ; cuantos golpes de cada clase ha dado el 1
	ld a,(0e028h)		;4ee6   ; que golpe tiene el 1
	ld e,a			;4ee9
	ld d,000h		;4eea
	add hl,de			;4eec
	inc (hl)			;4eed   ; uno mas de su clase
	ld hl,0e066h		;4eee   ; el orden de los golpes del 1
	or a			;4ef1
	jr nz,apunta_upper		;4ef2
	scf			;4ef4
	rl (hl)		;4ef5   ; un 1 en la lista del JAB y un 0 en las otras
	inc hl			;4ef7
	sla (hl)		;4ef8
	inc hl			;4efa
	sla (hl)		;4efb
	jr golpes_apuntados		;4efd
apunta_upper:
	cp 001h		;4eff
	jr nz,apunta_directo		;4f01
	sla (hl)		;4f03
	inc hl			;4f05
	scf			;4f06
	rl (hl)		;4f07
	inc hl			;4f09
	sla (hl)		;4f0a
	jr golpes_apuntados		;4f0c
apunta_directo:
	sla (hl)		;4f0e
	inc hl			;4f10
	sla (hl)		;4f11
	inc hl			;4f13
	scf			;4f14
	rl (hl)		;4f15
golpes_apuntados:
	ret			;4f17

; ----------------------------------------------------------------------
; DATOS niveles
;   0x4f18..0x4f9a  (130 bytes)

; ----------------------------------------------------------------------
; ===== LOS CINCO NIVELES: 26 BYTES CADA UNO =====
; Cuadros que dura un golpe: del 1 y del 2. Luego, de 256: pegar por el hueco, pegar de lejos, acometer (y cuantos segundos), pegar a tiro; reparto de JAB, UPPER y
; STRAIGHT. Energia y aguante que quitan los golpes del 2 (JAB, UPPER, STRAIGHT cada vez) y los del 1. Cubrirse de cada golpe, y lo deprisa que aprende (de 256).
; ----------------------------------------------------------------------
DATA_niveles:
	defb 028h,038h	; 4f18
	defb 080h,014h,020h,008h,006h,05fh,050h,050h	; 4f1a  .. .._PP
	defb 004h,006h,006h	; 4f22
	defb 004h,006h,006h	; 4f25
	defb 004h,006h,006h	; 4f28
	defb 004h,006h,006h	; 4f2b
	defb 080h,080h,080h,0ffh	; 4f2e
	defb 028h,026h	; 4f32
	defb 0c0h,002h,020h,008h,010h,023h,06eh,06eh	; 4f34  .. ..#nn
	defb 004h,006h,006h	; 4f3c
	defb 004h,006h,006h	; 4f3f
	defb 004h,006h,006h	; 4f42
	defb 004h,006h,006h	; 4f45
	defb 080h,090h,090h,0ffh	; 4f48
	defb 028h,022h	; 4f4c
	defb 0c0h,006h,030h,006h,006h,037h,064h,064h	; 4f4e  ..0..7dd
	defb 004h,005h,005h	; 4f56
	defb 004h,005h,005h	; 4f59
	defb 004h,005h,005h	; 4f5c
	defb 004h,005h,005h	; 4f5f
	defb 080h,0b0h,0a0h,0ffh	; 4f62
	defb 028h,020h	; 4f66
	defb 080h,004h,01ch,008h,008h,019h,082h,064h	; 4f68  .......d
	defb 004h,005h,005h	; 4f70
	defb 004h,005h,005h	; 4f73
	defb 004h,005h,005h	; 4f76
	defb 004h,005h,005h	; 4f79
	defb 090h,0b8h,0c0h,0c0h	; 4f7c
	defb 028h,01ch	; 4f80
	defb 0c0h,002h,01dh,008h,007h,019h,028h,0beh	; 4f82  ......(.
	defb 004h,009h,005h	; 4f8a
	defb 004h,007h,005h	; 4f8d
	defb 004h,005h,005h	; 4f90
	defb 004h,005h,005h	; 4f93
	defb 0a0h,0c0h,0c0h,0b0h	; 4f96

; ======================================================================
; CODIGO 0x4f9a..0x516e  (468 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL FINAL DEL COMBATE =====
; ----------------------------------------------------------------------
final_del_combate:
	bit 0,(iy+019h)		;4f9a   ; bit 0: sigue el combate
	ret nz			;4f9e
	bit 7,(iy+019h)		;4f9f   ; bit 7: se acaba de decidir
	res 7,(iy+019h)		;4fa3   ; quita: se acaba de decidir
	jr z,final_en_marcha		;4fa7
	ld hl,0e302h		;4fa9   ; el sonido pedido
	ld (hl),082h		;4fac   ; la musica de victoria
	call esconde_guantes		;4fae   ; sin guantes sueltos
	res 0,(iy+00bh)		;4fb1   ; si: subir los sprites
	call sube_sprites		;4fb5
	ld a,(0e000h)		;4fb8   ; los modos
	bit 0,a		;4fbb   ; a dos jugadores siempre es victoria
	jr nz,saluda		;4fbd
	ld hl,0e302h		;4fbf   ; el sonido pedido
	ld (hl),08bh		;4fc2   ; la de derrota
	bit 4,(iy+019h)		;4fc4   ; los dos fuera
	jr nz,saluda		;4fc8
	ld (hl),082h		;4fca
	bit 3,(iy+019h)		;4fcc   ; empate
	jr nz,saluda		;4fd0   ; suena la de victoria
	ld (hl),08bh		;4fd2
	bit 2,(iy+019h)		;4fd4   ; ha ganado el rival
	jr nz,saluda		;4fd8
	ld (hl),082h		;4fda   ; la de victoria
	set 6,(iy+019h)		;4fdc   ; bit 6: ha ganado el jugador
	ld hl,0e073h		;4fe0   ; el paso del pinguino
	ld (hl),008h		;4fe3   ; el paso del pinguino, cada ocho cuadros
	ld hl,0e070h		;4fe5   ; x del pinguino
	ld (hl),000h		;4fe8   ; empieza en el borde izquierdo
	ld hl,0516eh		;4fea   ; sus cuatro sprites
	ld bc,00010h		;4fed
	ld de,0e100h		;4ff0   ; la copia de los sprites
	ldir		;4ff3
saluda:
	call pinta_lona		;4ff5   ; lona limpia
	call carga_ganadores		;4ff8   ; los dibujos de los que saludan
	ld a,012h		;4ffb   ; 18 segundos mas
	ld (0e006h),a		;4ffd   ; los segundos
	ret			;5000
final_en_marcha:
	call pinguino		;5001   ; el pinguino, si toca
	ld a,(0e006h)		;5004   ; los segundos
	cp 00eh		;5007   ; el segundo 14
	jr nz,final_acaba		;5009
	ld a,(0e005h)		;500b   ; los cuadros del segundo
	cp 001h		;500e
	jr nz,final_acaba		;5010
	ld a,08ah		;5012   ; el publico
	ld (0e302h),a		;5014   ; el sonido pedido
final_acaba:
	ld a,(0e006h)		;5017   ; los segundos
	cp 005h		;501a   ; en el 5, a la presentacion
	jp z,a_empezar		;501c
	ld a,(0e005h)		;501f   ; dos dibujos por segundo:
	cp 030h		;5022   ; la boca cerrada
	ld de,0b516h		;5024
	jr z,dibuja_ganador		;5027   ; al empezar
	cp 018h		;5029   ; y abierta
	ld de,0b53eh		;502b   ; a la mitad
	ret nz			;502e
dibuja_ganador:
	ld bc,00805h		;502f
	bit 4,(iy+019h)		;5032   ; los dos fuera: nada
	jr nz,no_dibuja		;5036
	bit 3,(iy+019h)		;5038   ; empate
	jr nz,saludan_los_dos		;503c
	bit 2,(iy+019h)		;503e   ; el 2
	jr nz,saluda_el_2		;5042
	bit 1,(iy+019h)		;5044   ; el 1
	jr nz,saluda_el_1		;5048
	ret			;504a
no_dibuja:
	ret			;504b
saludan_los_dos:
	ld hl,0390dh		;504c   ; el arbitro en medio
	call bloque		;504f
	ld hl,0390ah		;5052
	ld de,0b5b6h		;5055   ; el 1, brazo en alto
	ld bc,00804h		;5058
	call bloque		;505b
	ld hl,03911h		;505e
	ld de,0b5d6h		;5061   ; el 2
	ld bc,00804h		;5064
	jp bloque		;5067
saluda_el_1:
	ld hl,0390fh		;506a   ; el arbitro
	call bloque		;506d
	ld hl,0390ch		;5070
	ld de,0b5b6h		;5073   ; el 1, a su lado
	ld bc,00804h		;5076
	jp bloque		;5079
saluda_el_2:
	ld hl,0390bh		;507c   ; el arbitro
	call bloque		;507f
	ld hl,0390fh		;5082
	ld de,0b5d6h		;5085   ; el 2
	ld bc,00804h		;5088
	jp bloque		;508b
a_empezar:
	call 00041h		;508e   ; BIOS DISSCR - Inhibits the screen display
	jp init		;5091

; ----------------------------------------------------------------------
; Solo si el jugador gana al rival y con la cuenta de diez (ni a los puntos ni por tres caidas): un pinguino cruza el ring y saca un cartel de K.O.
; ----------------------------------------------------------------------
pinguino:
	bit 6,(iy+019h)		;5094   ; ha ganado el jugador
	ret z			;5098
	ld a,(0e06fh)		;5099   ; quien ha oido el diez: 0 el 1, 1 el 2
	bit 1,a		;509c   ; y el rival ha oido el diez
	ret z			;509e
	ld hl,0e073h		;509f   ; el paso del pinguino
	dec (hl)			;50a2
	jr nz,pinguino_otro_pie		;50a3
	ld (hl),008h		;50a5   ; cada ocho cuadros
	ld hl,0e072h		;50a7   ; el dibujo del pinguino
	ld (hl),0d0h		;50aa   ; un pie
	call pinguino_anda		;50ac   ; dos puntos a la derecha
	jr pinguino_cartel		;50af
pinguino_otro_pie:
	ld a,004h		;50b1
	cp (hl)			;50b3   ; a los cuatro
	jr nz,pinguino_cartel		;50b4
	ld hl,0e072h		;50b6   ; el dibujo del pinguino
	ld (hl),0c0h		;50b9   ; el otro pie
	call pinguino_anda		;50bb
pinguino_cartel:
	ld a,(0e006h)		;50be   ; los segundos
	cp 00ah		;50c1   ; los segundos 10
	jr z,saca_el_cartel		;50c3
	cp 009h		;50c5   ; y 9
	jr nz,sin_cartel		;50c7
saca_el_cartel:
	ld hl,0e072h		;50c9   ; el dibujo del pinguino
	ld (hl),0e0h		;50cc   ; de frente
	ld hl,0e071h		;50ce   ; y del pinguino
	ld (hl),064h		;50d1   ; mas arriba, que ahora es el doble de alto
	call pinguino_y		;50d3
	push bc			;50d6
	ld a,(0f3e0h)		;50d7
	set 0,a		;50da   ; bit 0 del registro 1: sprites al doble
	ld b,a			;50dc
	ld c,001h		;50dd
	call 00047h		;50df   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;50e2
	ld hl,0e110h		;50e3   ; el quinto sprite
	ld (hl),044h		;50e6   ; el cartel: letras
	ld a,(0e101h)		;50e8   ; la x del primer sprite
	sub 00ch		;50eb   ; 12 puntos a la izquierda
	inc hl			;50ed
	ld (hl),a			;50ee
	inc hl			;50ef
	ld (hl),0f0h		;50f0   ; "K.O."
	inc hl			;50f2
	ld (hl),00fh		;50f3   ; blancas
	inc hl			;50f5
	ld (hl),044h		;50f6
	inc hl			;50f8
	ld (hl),a			;50f9
	inc hl			;50fa
	ld (hl),0f4h		;50fb   ; y el cartel
	inc hl			;50fd
	ld (hl),008h		;50fe   ; rojo
	jr mueve_el_pinguino		;5100
sin_cartel:
	ld hl,0e110h		;5102   ; el quinto sprite
	ld (hl),0d0h		;5105   ; 0xD0: de aqui en adelante, ningun sprite
	ld hl,0e114h		;5107   ; el sexto
	ld (hl),0d0h		;510a
	ld hl,0e071h		;510c   ; y del pinguino
	ld (hl),074h		;510f   ; su altura
	call pinguino_y		;5111
	push bc			;5114
	ld a,(0f3e0h)		;5115
	res 0,a		;5118   ; sprites a su tamano
	ld b,a			;511a
	ld c,001h		;511b
	call 00047h		;511d   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;5120
	call 00044h		;5121   ; BIOS ENASCR - Displays the screen
mueve_el_pinguino:
	call pinguino_x		;5124   ; las x
	call pinguino_dibujo		;5127   ; los dibujos
	res 0,(iy+00bh)		;512a   ; a la VRAM ya
	call sube_sprites		;512e
	ret			;5131
pinguino_x:
	ld a,(0e070h)		;5132   ; x del pinguino
	ld c,000h		;5135   ; la misma en los cuatro
	ld hl,0e101h		;5137   ; la x del primer sprite
	jp a_los_cuatro		;513a
pinguino_y:
	ld a,(0e071h)		;513d   ; y del pinguino
	ld c,000h		;5140   ; la misma en los cuatro
	ld hl,0e100h		;5142   ; la copia de los sprites
	jp a_los_cuatro		;5145
pinguino_dibujo:
	ld a,(0e072h)		;5148   ; el dibujo del pinguino
	ld c,004h		;514b   ; de cuatro en cuatro
	ld hl,0e102h		;514d   ; el dibujo del primero
a_los_cuatro:		; Escribe A en un campo de cuatro sprites seguidos, sumandole C cada vez
	ld de,00004h		;5150   ; cuatro bytes por sprite
	ld b,004h		;5153
a_los_cuatro_otro:
	ld (hl),a			;5155
	add hl,de			;5156
	add a,c			;5157
	djnz a_los_cuatro_otro		;5158
	ret			;515a
pinguino_anda:
	ld a,(0e006h)		;515b   ; los segundos
	cp 00ah		;515e   ; con el cartel no anda
	ret z			;5160
	cp 009h		;5161
	ret z			;5163
	ld a,(0e070h)		;5164   ; x del pinguino
	add a,002h		;5167   ; dos puntos
	ret c			;5169   ; no se sale por la derecha
	ld (0e070h),a		;516a   ; x del pinguino
	ret			;516d

; ----------------------------------------------------------------------
; DATOS sprites_del_pinguino: y, x, dibujo y color: negro, blanco, amarillo y
;   rojo
;   0x516e..0x517e  (16 bytes)
DATA_sprites_del_pinguino:
	defb 074h,0ffh,000h,001h	; 516e
	defb 074h,0ffh,000h,00fh	; 5172
	defb 074h,0ffh,000h,00bh	; 5176
	defb 074h,0ffh,000h,008h	; 517a

; ======================================================================
; CODIGO 0x517e..0x534a  (460 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LAS BARRAS DE ENERGIA =====
; Cada barra son ocho casillas en el tercio de abajo: las llenas usan un caracter (0x0A, 0x0C) y la del final, otro (0x0B, 0x0D) que se dibuja a medida.
; ----------------------------------------------------------------------
barras:
	bit 0,(iy+00ch)		;517e   ; toca las barras?
	ret nz			;5182
	ld hl,0e011h		;5183   ; las casillas del 1
	ld de,01058h		;5186   ; el dibujo del caracter 0x0B
	ld c,00ah		;5189   ; el caracter lleno
	exx			;518b
	ld de,0e00fh		;518c   ; la energia del 1
	ld hl,03050h		;518f   ; sus colores
	call barra		;5192
	ld hl,0e019h		;5195   ; las del 2
	ld de,01068h		;5198   ; el dibujo del 0x0D
	ld c,00ch		;519b
	exx			;519d
	ld de,0e010h		;519e   ; la energia del 2
	ld hl,03060h		;51a1   ; sus colores
	jp barra		;51a4
barra:
	ld a,(de)			;51a7
	call tope_de_barra		;51a8
	ex af,af'			;51ab
	call color_de_barra		;51ac   ; el color, segun lo que quede
	ld a,b			;51af
	ld bc,00010h		;51b0   ; los dos caracteres
	call 00056h		;51b3   ; BIOS FILVRM - Fills VRAM with value
	ex af,af'			;51b6
	exx			;51b7
	push hl			;51b8
	ld b,008h		;51b9   ; ocho casillas vacias
barra_vacia:
	ld (hl),02fh		;51bb
	inc hl			;51bd
	djnz barra_vacia		;51be
	pop hl			;51c0
	call mide_barra		;51c1   ; B = llenas; A = columnas de la ultima
	inc b			;51c4
	dec b			;51c5
	jr z,barra_a_medias		;51c6   ; ninguna llena
barra_llena:
	ld (hl),c			;51c8
	inc hl			;51c9
	djnz barra_llena		;51ca
	or a			;51cc
	ret z			;51cd   ; justa: no hay casilla a medias
barra_a_medias:
	inc c			;51ce   ; el otro caracter
	ld (hl),c			;51cf
	ld b,a			;51d0
	ld a,0ffh		;51d1
barra_recorta:
	srl a		;51d3   ; un bit por columna
	djnz barra_recorta		;51d5
	cpl			;51d7   ; las que se ven, a la izquierda
	ex de,hl			;51d8
	ld bc,00008h		;51d9   ; las ocho lineas iguales
	jp 00056h		;51dc   ; BIOS FILVRM - Fills VRAM with value
color_de_barra:
	ld a,(de)			;51df
	sub 020h		;51e0   ; hasta 32
	ld b,080h		;51e2   ; rojo
	ret z			;51e4
	ret c			;51e5
	sub 030h		;51e6   ; hasta 80
	ld b,0b0h		;51e8   ; amarillo
	ret z			;51ea
	ret c			;51eb
	ld b,040h		;51ec   ; mas: azul
	ret			;51ee
tope_de_barra:		; Tope 0x7F. Nunca pasa: 0x57F3 ya lo pone antes
	cp 080h		;51ef
	ret c			;51f1
	ld a,07fh		;51f2

; ----------------------------------------------------------------------
; Escribe en HL, que aqui es 0x3050 o 0x3060: la BIOS, no la energia. No hace nada.
; ----------------------------------------------------------------------
	ld (hl),a			;51f4
	ret			;51f5
mide_barra:		; De 0 a 127 de energia, 64 columnas
	inc a			;51f6
	srl a		;51f7   ; dos de energia por columna
	ld b,a			;51f9
	srl b		;51fa   ; ocho columnas por casilla
	srl b		;51fc
	srl b		;51fe
	and 007h		;5200   ; las que sobran
	ret			;5202

; ----------------------------------------------------------------------
; ===== PINTAR: LO BASICO =====
; ----------------------------------------------------------------------
a_la_vram:		; LDIRVM sin perder BC, DE ni HL (y DE es el origen)
	push hl			;5203
	push de			;5204
	push bc			;5205
	ex de,hl			;5206
	call 0005ch		;5207   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop bc			;520a
	pop de			;520b
	pop hl			;520c
	ret			;520d
bloque:		; B filas de C casillas desde DE, en la tabla de nombres
	push bc			;520e
	ld b,000h		;520f   ; una fila
	call a_la_vram		;5211
	ex de,hl			;5214
	add hl,bc			;5215   ; el origen avanza lo que mide la fila
	ex de,hl			;5216
	push de			;5217
	ld de,00020h		;5218   ; y el destino, una fila entera de pantalla
	add hl,de			;521b
	pop de			;521c
	pop bc			;521d
	djnz bloque		;521e
	ret			;5220
borra_pantalla:
	ld hl,03b00h		;5221   ; 32 sprites
	ld bc,00080h		;5224
	ld a,0f0h		;5227   ; fuera de la pantalla
	call 00056h		;5229   ; BIOS FILVRM - Fills VRAM with value
	call 00041h		;522c   ; BIOS DISSCR - Inhibits the screen display
	ld hl,03800h		;522f
	ld bc,00300h		;5232   ; 768 casillas
	ld a,02fh		;5235   ; el espacio
	call 00056h		;5237   ; BIOS FILVRM - Fills VRAM with value
	call 00044h		;523a   ; BIOS ENASCR - Displays the screen
	ret			;523d

; ----------------------------------------------------------------------
; ===== ESPERA, CUENTAS Y AZAR =====
; ----------------------------------------------------------------------
espera:		; B vueltas de 14815 pasos
	ld de,0ffffh		;523e   ; menos uno
espera_vuelta:
	ld hl,039deh		;5241
espera_paso:
	add hl,de			;5244
	jr c,espera_paso		;5245
	djnz espera_vuelta		;5247
	ret			;5249
divide:		; HL entre E: cociente en DE, resto en A
	ld a,h			;524a
	or a			;524b
	jr nz,divide_largo		;524c   ; mas de un byte
	ld a,l			;524e
	sub e			;524f   ; si no cabe ni una vez
	jr nc,divide_largo		;5250
	ld a,l			;5252   ; el resto es el
	ld de,00000h		;5253
	ret			;5256
divide_largo:
	xor a			;5257
	call divide_byte		;5258   ; primero el byte alto
	ld d,h			;525b
	ld h,l			;525c
	call divide_byte		;525d   ; y luego el bajo con el resto
	ld e,h			;5260
	ret			;5261
divide_byte:
	ld b,008h		;5262   ; ocho bits
	sla h		;5264
divide_bit:
	rla			;5266
	cp e			;5267
	jr c,divide_no		;5268   ; no cabe
	sub e			;526a
divide_no:
	ccf			;526b   ; el bit del cociente
	rl h		;526c
	djnz divide_bit		;526e
	ret			;5270

; ----------------------------------------------------------------------
; Multiplicar, dividir y buena parte del motor de sonido son los mismos bytes que en Bank Panic, la otra version de Sega para MSX: 309 bytes en 11 trozos de 12 o mas.
; ----------------------------------------------------------------------
multiplica:		; HL = L por E
	ld h,l			;5271
	ld d,000h		;5272
	ld l,d			;5274
	ld b,008h		;5275
multiplica_bit:
	add hl,hl			;5277
	jr nc,multiplica_no		;5278
	add hl,de			;527a
multiplica_no:
	djnz multiplica_bit		;527b
	ret			;527d
azar:		; A = un numero al azar: la semilla de 0xE041 gira y se mezcla con R
	push hl			;527e
	ld hl,(0e041h)		;527f   ; la semilla del azar
	ld a,h			;5282
	rrca			;5283
	rrca			;5284
	xor h			;5285
	rrca			;5286
	xor l			;5287
	rrca			;5288
	rrca			;5289
	rrca			;528a
	rrca			;528b
	xor l			;528c
	rra			;528d   ; el bit nuevo
	adc hl,hl		;528e
	jr nz,azar_mezcla		;5290
	ld hl,0733ch		;5292   ; a cero se quedaria parada
azar_mezcla:
	ld a,r		;5295   ; el contador de refresco del Z80
	xor l			;5297
	ld (0e041h),hl		;5298   ; la semilla del azar
	pop hl			;529b
	ret			;529c

; ----------------------------------------------------------------------
; ===== LOS GUANTES: SPRITES QUE VAN CON EL GOLPE =====
; Cuatro sprites por boxeador, dos dibujos de alto y dos colores. Solo se ven mientras el golpe esta fuera; si no, en x = 255.
; ----------------------------------------------------------------------
guantes:
	bit 0,(iy+006h)		;529d   ; toca los guantes?
	ret nz			;52a1
	call esconde_guantes		;52a2   ; los ocho, escondidos
	ld a,(0e05fh)		;52a5   ; el 1, tocado
	or a			;52a8
	jr nz,guantes_2		;52a9   ; al que le han dado no se le ven
	ld a,(0e280h)		;52ab   ; lo que dura un golpe del 1
	ld c,a			;52ae
	ld a,(0e028h)		;52af   ; que golpe tiene el 1
	or a			;52b2   ; el JAB sale desde el principio
	jr z,guante_1		;52b3
	srl c		;52b5   ; los otros, desde la mitad
guante_1:
	exx			;52b7
	ld hl,0e034h		;52b8   ; lo que le queda al golpe del 1
	ld bc,0e02ah		;52bb   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld de,0e028h		;52be   ; que golpe tiene el 1
	xor a			;52c1   ; 0: el 1
	call guante		;52c2
guantes_2:
	ld a,(0e060h)		;52c5   ; el 2, tocado
	or a			;52c8
	ret nz			;52c9   ; al que le han dado no se le ven
	ld a,(0e281h)		;52ca   ; lo que dura un golpe del 2
	ld c,a			;52cd
	ld a,(0e029h)		;52ce   ; que golpe tiene el 2
	or a			;52d1
	jr z,guante_2		;52d2   ; el JAB sale desde el principio
	srl c		;52d4   ; los otros, desde la mitad
guante_2:
	exx			;52d6
	ld hl,0e035h		;52d7   ; lo que le queda al golpe del 2
	ld bc,0e02bh		;52da   ; el estado del 2
	ld de,0e029h		;52dd   ; que golpe tiene el 2
	ld a,001h		;52e0   ; 1: el 2
guante:
	ex af,af'			;52e2
	ld a,(hl)			;52e3
	or a			;52e4
	ret z			;52e5   ; no esta dando
	exx			;52e6
	cp c			;52e7
	ret nc			;52e8   ; todavia no
	exx			;52e9
	ex af,af'			;52ea
	ld hl,00000h		;52eb   ; los dibujos del 1
	or a			;52ee
	jr z,guante_altura		;52ef
	ld hl,00060h		;52f1   ; los del 2
guante_altura:
	ex af,af'			;52f4
	ld a,(bc)			;52f5
	bit 7,a		;52f6
	jr z,guante_clase		;52f8
	ld bc,00030h		;52fa   ; doce dibujos mas alla, los de arriba
	add hl,bc			;52fd
guante_clase:
	ld a,(de)			;52fe
	inc a			;52ff
	ld b,a			;5300
	ld de,00010h		;5301   ; cuatro dibujos por golpe
guante_busca:
	add hl,de			;5304
	djnz guante_busca		;5305
	sbc hl,de		;5307
	ex af,af'			;5309
	push hl			;530a
	or a			;530b
	ld a,(0e022h)		;530c   ; x del 2
	ld c,0f0h		;530f   ; el 2: 16 puntos a la izquierda
	ld hl,0e110h		;5311   ; el quinto sprite
	jr nz,guante_coloca		;5314
	ld a,(0e021h)		;5316   ; x del 1
	ld c,020h		;5319   ; el 1: 32 a la derecha
	ld hl,0e100h		;531b   ; la copia de los sprites
guante_coloca:
	add a,a			;531e   ; pasos de dos puntos
	and 0f8h		;531f   ; a la casilla, como el cuerpo
	add a,c			;5321
	inc hl			;5322
	push hl			;5323
	ld de,00004h		;5324
	ld b,004h		;5327
guante_x:
	ld (hl),a			;5329
	add hl,de			;532a
	djnz guante_x		;532b
	pop hl			;532d
	pop de			;532e
	ld a,e			;532f   ; el primer dibujo
	ld c,004h		;5330   ; cada uno, cuatro mas
	ld de,00004h		;5332
	inc hl			;5335
	ld b,004h		;5336
guante_dibujo:
	ld (hl),a			;5338
	add hl,de			;5339
	add a,c			;533a
	djnz guante_dibujo		;533b
	ret			;533d
esconde_guantes:
	ld hl,0534ah		;533e
	ld de,0e100h		;5341   ; la copia de los sprites
	ld bc,00020h		;5344
	ldir		;5347
	ret			;5349

; ----------------------------------------------------------------------
; DATOS guantes_escondidos: y, x (255), dibujo y color: rojo claro y amarillo
;   los del 1; negro y rojo los del 2
;   0x534a..0x536a  (32 bytes)
DATA_guantes_escondidos:
	defb 040h,0ffh,000h,008h	; 534a
	defb 050h,0ffh,000h,008h	; 534e
	defb 040h,0ffh,000h,00ah	; 5352
	defb 050h,0ffh,000h,00ah	; 5356
	defb 040h,0ffh,000h,001h	; 535a
	defb 050h,0ffh,000h,001h	; 535e
	defb 040h,0ffh,000h,006h	; 5362
	defb 050h,0ffh,000h,006h	; 5366

; ======================================================================
; CODIGO 0x536a..0x562f  (709 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CARGAR LOS DIBUJOS =====
; ----------------------------------------------------------------------
carga_letras:		; 185 caracteres iguales en los tres tercios, con sus colores
	call 00041h		;536a   ; BIOS DISSCR - Inhibits the screen display
	ld hl,00000h		;536d
	ld de,06d94h		;5370
	ld bc,005c8h		;5373   ; 185 de ocho bytes
	call a_la_vram		;5376
	ld hl,00800h		;5379   ; el segundo tercio
	call a_la_vram		;537c
	ld hl,01000h		;537f   ; el tercero
	call a_la_vram		;5382
	ld hl,02000h		;5385   ; los colores del primero
	call colores_de_letras		;5388
	ld hl,02800h		;538b
	call colores_de_letras		;538e
	ld hl,03000h		;5391
	call colores_de_letras		;5394
	ld hl,02180h		;5397   ; los de los numeros de la cuenta
	call colores_de_numeros		;539a
	ld hl,02980h		;539d
	call colores_de_numeros		;53a0
	ld hl,03180h		;53a3
	call colores_de_numeros		;53a6
	ld hl,02278h		;53a9   ; la campana y el publico
	ld de,091b4h		;53ac
	ld bc,00168h		;53af
	call a_la_vram		;53b2
	ld hl,02a78h		;53b5
	call a_la_vram		;53b8
	ld hl,03278h		;53bb
	call a_la_vram		;53be
	ld hl,023e0h		;53c1   ; CHAMPION
	ld bc,000d0h		;53c4
	ld a,040h		;53c7   ; azul
	call 00056h		;53c9   ; BIOS FILVRM - Fills VRAM with value
	ld hl,024b0h		;53cc   ; BOXING
	ld bc,00118h		;53cf
	ld a,090h		;53d2   ; rojo claro
	call 00056h		;53d4   ; BIOS FILVRM - Fills VRAM with value
	call 00044h		;53d7   ; BIOS ENASCR - Displays the screen
	ret			;53da
colores_de_letras:
	ld bc,00180h		;53db   ; 48 caracteres
	ld a,0f0h		;53de   ; blanco sobre transparente
	jp 00056h		;53e0   ; BIOS FILVRM - Fills VRAM with value
colores_de_numeros:
	ld bc,000f8h		;53e3   ; 31 caracteres
	ld a,06fh		;53e6   ; rojo sobre blanco
	jp 00056h		;53e8   ; BIOS FILVRM - Fills VRAM with value
carga_ring:		; El ring, el arbitro y los boxeadores de pie, en el tercio de en medio
	ld hl,00800h		;53eb
	ld de,0735ch		;53ee
	ld bc,00600h		;53f1   ; 192 caracteres
	call a_la_vram		;53f4
	ld hl,02800h		;53f7
	ld de,0931ch		;53fa   ; y sus colores
	ld bc,00600h		;53fd
	jp a_la_vram		;5400
carga_caidos:		; Encima de los de pie, desde el caracter 0x31
	ld hl,00988h		;5403
	ld de,0795ch		;5406
	ld bc,00478h		;5409   ; 143 caracteres
	call a_la_vram		;540c
	ld hl,02988h		;540f
	ld de,0991ch		;5412   ; y sus colores
	ld bc,00478h		;5415
	jp a_la_vram		;5418
carga_ganadores:		; Encima de los de pie, desde el caracter 0x31
	ld hl,00988h		;541b
	ld de,07dd4h		;541e
	ld bc,00200h		;5421   ; 64 caracteres
	call a_la_vram		;5424
	ld hl,02988h		;5427
	ld de,09d94h		;542a   ; y sus colores
	ld bc,00200h		;542d
	jp a_la_vram		;5430
carga_sprites:
	ld hl,01800h		;5433
	ld de,0b76bh		;5436
	ld bc,007c0h		;5439   ; 62 dibujos de 16x16
	jp a_la_vram		;543c
decorado:
	bit 0,(iy+012h)		;543f   ; toca el decorado; nadie la pone?
	ret nz			;5443
	call pinta_marcador		;5444
	call pinta_lona		;5447
	jr pinta_suelo		;544a
pinta_marcador:
	ld hl,03800h		;544c
	ld de,0b64bh		;544f   ; "1UP LEVEL ROUND TIME 2UP"
	ld bc,00020h		;5452
	call a_la_vram		;5455
	ld hl,03820h		;5458
	ld bc,000e0h		;545b   ; y siete filas vacias
	ld a,02fh		;545e
	jp 00056h		;5460   ; BIOS FILVRM - Fills VRAM with value
pinta_lona:		; Ocho filas de la 8 a la 15: cuerdas, postes y lona
	ld hl,03900h		;5463
	ld de,0b66bh		;5466
	ld bc,00100h		;5469
	jp a_la_vram		;546c
pinta_suelo:
	ld hl,03a00h		;546f
	ld bc,00060h		;5472   ; tres filas, el canto del ring
	ld a,057h		;5475
	call 00056h		;5477   ; BIOS FILVRM - Fills VRAM with value
	ld hl,03a60h		;547a
	ld bc,000a0h		;547d   ; cinco, el suelo
	ld a,058h		;5480
	jp 00056h		;5482   ; BIOS FILVRM - Fills VRAM with value

; ----------------------------------------------------------------------
; ===== EL MARCADOR =====
; ----------------------------------------------------------------------
pinta_tiempo:
	bit 0,(iy+008h)		;5485   ; toca pintar el tiempo?
	ret nz			;5489
	ld hl,0e000h		;548a   ; los modos
	bit 2,(hl)		;548d   ; en el descanso no
	ret nz			;548f
	ld hl,0e007h		;5490   ; el tiempo, en caracteres
	ld de,0e006h		;5493   ; los segundos
	call a_minutos		;5496   ; a minutos y segundos
	ld hl,03834h		;5499   ; debajo de "TIME"
	ld de,0e007h		;549c   ; el tiempo, en caracteres
	ld bc,00004h		;549f   ; m:ss
	jp a_la_vram		;54a2
pinta_golpes:		; El nombre del golpe elegido de cada uno
	bit 0,(iy+009h)		;54a5   ; toca pintar el nombre del golpe?
	ret nz			;54a9
	ld a,(0e028h)		;54aa   ; que golpe tiene el 1
	ld hl,03a84h		;54ad
	call nombre_del_golpe		;54b0
	ld a,(0e029h)		;54b3   ; que golpe tiene el 2
	ld hl,03a94h		;54b6
nombre_del_golpe:
	or a			;54b9
	ld de,06d35h		;54ba   ; "JAB"
	jr z,nombre_pinta		;54bd
	dec a			;54bf
	ld de,06d3dh		;54c0   ; "UPPER"
	jr z,nombre_pinta		;54c3
	ld de,06d45h		;54c5   ; "STRAIGHT"
nombre_pinta:
	ld bc,00008h		;54c8
	jp a_la_vram		;54cb
pinta_puntos:
	bit 0,(iy+00eh)		;54ce   ; toca pintar los puntos?
	ret nz			;54d2
	ld de,0e037h		;54d3   ; los puntos del 1
	ld hl,03823h		;54d6   ; debajo de "1UP"
	call pinta_numero		;54d9
	ld de,0e038h		;54dc   ; los puntos del 2
	ld hl,0383ah		;54df   ; debajo de "2UP"
pinta_numero:		; El byte de DE, en tres cifras en HL
	push hl			;54e2
	call a_tres_cifras		;54e3
	call quita_ceros		;54e6   ; sin ceros delante
	pop hl			;54e9
	ld de,0e03ah		;54ea   ; tres cifras
	ld bc,00003h		;54ed
	jp a_la_vram		;54f0
a_tres_cifras:
	ld a,(de)			;54f3
	ld hl,0e03ah		;54f4   ; tres cifras
	ld bc,0ff64h		;54f7   ; de cien en cien
	call resta_repetida		;54fa
	ld bc,0ff0ah		;54fd   ; de diez en diez
	call resta_repetida		;5500
	ld (hl),a			;5503   ; las unidades
	ret			;5504
resta_repetida:
	sub c			;5505
	inc b			;5506
	jr nc,resta_repetida		;5507
	add a,c			;5509   ; la que sobro
	ld (hl),b			;550a
	inc hl			;550b
	ret			;550c
quita_ceros:
	ld hl,0e03ah		;550d   ; tres cifras
	xor a			;5510
	or (hl)			;5511
	ret nz			;5512
	ld (hl),02fh		;5513   ; un espacio
	inc hl			;5515
	or (hl)			;5516
	ret nz			;5517
	ld (hl),02fh		;5518   ; otro
	ret			;551a
pinta_asalto:
	bit 0,(iy+00fh)		;551b   ; toca pintar el asalto?
	ret nz			;551f
	ld hl,0e000h		;5520   ; los modos
	bit 2,(hl)		;5523   ; en el descanso no
	ret nz			;5525
	ld de,0e039h		;5526   ; el asalto
	ld hl,0382eh		;5529   ; debajo de "ROUND"
	jp pinta_numero		;552c
pinta_la_cuenta:		; El numero de la cuenta, en rojo, en la lona
	bit 0,(iy+013h)		;552f   ; toca el numero de la cuenta?
	ret nz			;5533
	bit 1,(iy+013h)		;5534   ; se salta un cuadro si se lo piden; nadie se lo pide
	res 1,(iy+013h)		;5538   ; quita: saltarse un cuadro
	ret nz			;553c
	ld a,(0e006h)		;553d   ; los segundos
	cp 05ah		;5540   ; asalto recien empezado:
	jr nz,cuenta_numero		;5542
	ld hl,03a2fh		;5544   ; se borra
	ld de,0b19ch		;5547
	ld bc,00202h		;554a
	jp bloque		;554d
cuenta_numero:
	ld a,(0e043h)		;5550   ; la cuenta
	or a			;5553   ; sin cuenta
	ret z			;5554
	call dibujo_del_numero		;5555
	ex de,hl			;5558
	ld hl,03a2fh		;5559   ; fila 17, columna 15
	ld bc,00202h		;555c
	jp bloque		;555f
dibujo_del_numero:		; DE... HL = las cuatro casillas del numero A, de 1 a 10
	dec a			;5562   ; cuatro bytes por numero
	add a,a			;5563
	add a,a			;5564
	ld hl,0b174h		;5565
	ld e,a			;5568
	ld d,000h		;5569
	add hl,de			;556b
	ret			;556c

; ----------------------------------------------------------------------
; ===== EL CAIDO Y EL ARBITRO =====
; ----------------------------------------------------------------------
pinta_caido:		; En los cuadros impares los boxeadores; en los pares, el arbitro
	bit 0,(iy+010h)		;556d   ; toca pintar al caido?
	ret nz			;5571
	bit 1,(iy+010h)		;5572   ; se salta un cuadro si se lo piden; nadie se lo pide
	res 1,(iy+010h)		;5576   ; quita: saltarse un cuadro
	ret nz			;557a
	ld a,(0e005h)		;557b   ; los cuadros del segundo
	bit 0,a		;557e
	jp z,pinta_el_arbitro		;5580
	ld a,(0e050h)		;5583   ; lo que se pinto la ultima vez
	ld e,a			;5586
	ld l,006h		;5587
	call multiplica		;5589   ; seis bytes por etapa
	ld de,0562fh		;558c   ; con que se borra
	add hl,de			;558f
	ld c,(hl)			;5590
	inc hl			;5591
	ld b,(hl)			;5592
	inc hl			;5593
	ld e,(hl)			;5594
	inc hl			;5595
	ld d,(hl)			;5596
	inc hl			;5597
	ld a,(hl)			;5598
	inc hl			;5599
	ld h,(hl)			;559a
	ld l,a			;559b
	ld a,(0e053h)		;559c   ; la casilla de entonces
	add a,l			;559f
	jr nc,caido_borra_1		;55a0
	inc h			;55a2
caido_borra_1:
	ld l,a			;55a3
	call bloque		;55a4   ; borrado
	ld a,(0e04eh)		;55a7   ; la casilla del 1 en la cuenta
	ld (0e053h),a		;55aa   ; la casilla pintada del 1
	ld a,(0e048h)		;55ad   ; la etapa del 1
	ld (0e050h),a		;55b0   ; la etapa pintada del 1
	ld hl,(0e04ah)		;55b3   ; la etapa de ahora
	ld c,(hl)			;55b6   ; columnas, filas,
	inc hl			;55b7
	ld b,(hl)			;55b8
	inc hl			;55b9
	ld e,(hl)			;55ba   ; dibujo
	inc hl			;55bb
	ld d,(hl)			;55bc
	inc hl			;55bd
	ld a,(hl)			;55be   ; y sitio
	inc hl			;55bf
	ld h,(hl)			;55c0
	ld l,a			;55c1
	ld a,(0e04eh)		;55c2   ; su casilla
	add a,l			;55c5
	jr nc,caido_pone_1		;55c6
	inc h			;55c8
caido_pone_1:
	ld l,a			;55c9
	call bloque		;55ca
	ld a,(0e051h)		;55cd   ; lo mismo con el 2
	ld e,a			;55d0
	ld l,006h		;55d1
	call multiplica		;55d3
	ld de,0562fh		;55d6   ; con que se borra
	add hl,de			;55d9
	ld c,(hl)			;55da
	inc hl			;55db
	ld b,(hl)			;55dc
	inc hl			;55dd
	ld e,(hl)			;55de
	inc hl			;55df
	ld d,(hl)			;55e0
	inc hl			;55e1
	ld a,(hl)			;55e2
	inc hl			;55e3
	ld h,(hl)			;55e4
	ld l,a			;55e5
	ld a,(0e054h)		;55e6   ; la casilla pintada del 2
	add a,l			;55e9
	jr nc,caido_borra_2		;55ea
	inc h			;55ec
caido_borra_2:
	ld l,a			;55ed
	call bloque		;55ee
	ld a,(0e04fh)		;55f1   ; la casilla del 2 en la cuenta
	ld (0e054h),a		;55f4   ; la casilla pintada del 2
	ld a,(0e049h)		;55f7   ; la etapa del 2
	ld (0e051h),a		;55fa   ; la etapa pintada del 2
	ld hl,(0e04ch)		;55fd   ; la etapa de ahora
	ld c,(hl)			;5600
	inc hl			;5601
	ld b,(hl)			;5602
	inc hl			;5603
	ld e,(hl)			;5604
	inc hl			;5605
	ld d,(hl)			;5606
	inc hl			;5607
	ld a,(hl)			;5608
	inc hl			;5609
	ld h,(hl)			;560a
	ld l,a			;560b
	ld a,(0e04fh)		;560c   ; la casilla del 2 en la cuenta
	add a,l			;560f
	jr nc,caido_pone_2		;5610
	inc h			;5612
caido_pone_2:
	ld l,a			;5613
	jp bloque		;5614
pinta_el_arbitro:
	ld a,(0e06ch)		;5617   ; donde esta, a casillas
	srl a		;561a
	srl a		;561c
	ld e,a			;561e
	ld d,000h		;561f
	ld hl,03900h		;5621   ; fila 8
	add hl,de			;5624
	ld de,(0e06dh)		;5625   ; la postura que toque. La primera vez puede valer aun 0, y entonces pinta 40 bytes de la BIOS durante dos cuadros
	ld bc,00805h		;5629
	jp bloque		;562c

; ----------------------------------------------------------------------
; DATOS borrar_etapas: las de 0x4CC9, pero con lona vacia; hay cinco porque la
;   etapa puede seguir subiendo
;   0x562f..0x564d  (30 bytes)
DATA_borrar_etapas:
	defb 008h,003h	; 562f
	defw 0b478h,039a0h	; 5631  -> DATA_borra_tumbado 0x39a0
	defb 005h,006h	; 5635
	defw 0b490h,03940h	; 5637  -> DATA_borra_rodillas 0x3940
	defb 003h,008h	; 563b
	defw 0b1c4h,03900h	; 563d  -> DATA_borra_de_pie 0x3900
	defb 003h,008h	; 5641
	defw 0b1c4h,03900h	; 5643  -> DATA_borra_de_pie 0x3900
	defb 003h,008h	; 5647
	defw 0b1c4h,03900h	; 5649  -> DATA_borra_de_pie 0x3900

; ======================================================================
; CODIGO 0x564d..0x5932  (741 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS PUNTOS DEL ASALTO, SOBRE EL PUBLICO =====
; ----------------------------------------------------------------------
pinta_nota:		; En el descanso, dos numeros blancos y rojos entre el publico: lo que se ha llevado cada uno en el asalto
	bit 0,(iy+017h)		;564d   ; toca los puntos del asalto?
	ret nz			;5651
	ld a,(0e06ah)		;5652   ; cada cuanto se mueve el publico
	srl a		;5655   ; a mitad de lo que tarda el publico en moverse, para que no los tape
	ld hl,0e06bh		;5657   ; lo que falta para que se mueva
	cp (hl)			;565a
	ret nz			;565b
	ld hl,0e000h		;565c   ; los modos
	bit 5,(hl)		;565f   ; antes del primer asalto no hay nada
	res 5,(hl)		;5661
	ret nz			;5663
	ld a,(0e059h)		;5664   ; los del 2
	call dibujo_del_numero		;5667
	ex de,hl			;566a
	ld hl,03879h		;566b   ; fila 3, columna 25
	ld bc,00202h		;566e
	call bloque		;5671
	ld a,(0e058h)		;5674   ; los del 1
	call dibujo_del_numero		;5677
	ex de,hl			;567a
	ld hl,03865h		;567b   ; fila 3, columna 5
	ld bc,00202h		;567e
	call bloque		;5681
	set 0,(iy+017h)		;5684   ; una vez y ya
	ret			;5688

; ----------------------------------------------------------------------
; ===== EL PUBLICO =====
; ----------------------------------------------------------------------
pinta_publico:
	bit 0,(iy+015h)		;5689   ; toca el publico?
	ret nz			;568d
	ld hl,03840h		;568e   ; filas 2 a 4
	ld de,0b4aeh		;5691
	call fila_de_publico		;5694
	ld hl,038a0h		;5697   ; filas 5 a 7
	ld de,0b4aeh		;569a
	call fila_de_publico		;569d
	set 0,(iy+015h)		;56a0   ; no: el publico
	ret			;56a4
fila_de_publico:
	ld b,008h		;56a5   ; ocho grupos de cuatro casillas
grupo:
	push bc			;56a7
	push hl			;56a8
	push de			;56a9
	call azar		;56aa
	cp 050h		;56ad   ; 80 de 256, el otro dibujo
	jr nc,grupo_pinta		;56af
	ex de,hl			;56b1
	ld bc,0000ch		;56b2   ; doce bytes mas alla
	add hl,bc			;56b5
	ex de,hl			;56b6
grupo_pinta:
	ld bc,00304h		;56b7   ; tres filas de cuatro
	call bloque		;56ba
	pop de			;56bd
	pop hl			;56be
	ld a,004h		;56bf   ; el siguiente
	add a,l			;56c1
	jr nc,grupo_siguiente		;56c2
	inc h			;56c4
grupo_siguiente:
	ld l,a			;56c5
	pop bc			;56c6
	djnz grupo		;56c7
	ret			;56c9
pinta_barras:		; Las casillas de las dos barras; los dibujos los ha hecho 0x517E
	bit 0,(iy+00dh)		;56ca   ; toca las casillas de las barras?
	ret nz			;56ce
	ld hl,03aa4h		;56cf
	ld de,0e011h		;56d2   ; la barra del 1
	ld bc,00008h		;56d5
	call a_la_vram		;56d8
	ld hl,03ab4h		;56db
	ld de,0e019h		;56de   ; la barra del 2
	ld bc,00008h		;56e1
	jp a_la_vram		;56e4
a_minutos:		; El byte de DE, en m:ss
	ld b,000h		;56e7
	ld a,(de)			;56e9
cuenta_minutos:
	sub 03ch		;56ea   ; 60
	jr c,minutos_hechos		;56ec
	inc b			;56ee
	jr cuenta_minutos		;56ef
minutos_hechos:
	add a,03ch		;56f1
	ld (hl),b			;56f3
	inc hl			;56f4
	ld (hl),02ch		;56f5   ; los dos puntos
	inc hl			;56f7
	ld b,000h		;56f8
cuenta_decenas:
	sub 00ah		;56fa
	jr c,decenas_hechas		;56fc
	inc b			;56fe
	jr cuenta_decenas		;56ff
decenas_hechas:
	add a,00ah		;5701
	ld (hl),b			;5703
	inc hl			;5704
	ld (hl),a			;5705
	ret			;5706

; ----------------------------------------------------------------------
; ===== EL RELOJ =====
; Un "segundo" del juego son 48 cuadros, o sea 0,8 segundos en un MSX de 60 Hz: los 90 del asalto se pasan en 72.
; ----------------------------------------------------------------------
reloj:
	bit 0,(iy+007h)		;5707   ; toca el reloj?
	ret nz			;570b
	ld ix,0e000h		;570c   ; los modos
	call cuenta_del_publico		;5710   ; cuando se mueve el publico
	call pasa_el_golpe		;5713   ; cuanto le queda al que han dado
	call pasa_los_golpes		;5716   ; y a los golpes en marcha
	ld hl,0e05ah		;5719   ; el contador de cuadros
	inc (hl)			;571c   ; cuadros pares e impares
	call balanceo		;571d   ; el balanceo
	ld hl,0e005h		;5720   ; los cuadros del segundo
	dec (hl)			;5723
	ret nz			;5724   ; hasta que pasen 48
	ld (hl),030h		;5725   ; otro segundo
	call gasta_acometida		;5727   ; la acometida del rival
	ld hl,0e00fh		;572a   ; el 1 recupera energia
	ld de,0e02ah		;572d   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	call recupera		;5730
	ld hl,0e010h		;5733   ; y el 2
	ld de,0e02bh		;5736   ; el estado del 2
	call recupera		;5739
	call recupera_aguante		;573c   ; y aguante
	bit 2,(ix+000h)		;573f   ; bit 2: descanso
	jp nz,reloj_descanso		;5743
	ld hl,0e02ah		;5746   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld a,(0e02bh)		;5749   ; el estado del 2
	or (hl)			;574c
	and 001h		;574d   ; si hay uno en el suelo
	call nz,cuenta_uno_mas		;574f   ; la cuenta
	ld hl,0e006h		;5752   ; los segundos
	dec (hl)			;5755   ; un segundo menos
	ld a,0ffh		;5756
	cp (hl)			;5758   ; ya no quedan
	ret nz			;5759
	set 2,(ix+000h)		;575a   ; al descanso
	ld a,(0e039h)		;575e   ; el asalto
	inc a			;5761
	cp 009h		;5762   ; eran ocho asaltos
	jr nz,otro_asalto		;5764
	set 3,(ix+000h)		;5766   ; bit 3: se acabo
	res 0,(iy+00eh)		;576a   ; que se vean los puntos
	call apunta_el_asalto		;576e   ; los del ultimo asalto
	call pinta_puntos		;5771
	set 1,(iy+017h)		;5774   ; y que no se borren
	ret			;5778
otro_asalto:
	ld (0e039h),a		;5779   ; el asalto
	ld (hl),05ah		;577c   ; 90 segundos
	call apunta_el_asalto		;577e   ; los puntos del que acaba
	ld hl,0e06ah		;5781   ; cada cuanto se mueve el publico
	ld (hl),010h		;5784   ; el publico, tranquilo
	ld a,(0e000h)		;5786   ; los modos
	bit 0,a		;5789   ; a dos jugadores no cambia nada
	ret nz			;578b

; ----------------------------------------------------------------------
; En cada asalto se vuelve a los ajustes del nivel (y el rival olvida lo aprendido) y los UPPER y los STRAIGHT de los dos quitan tanto mas como el numero de asalto.
; ----------------------------------------------------------------------
	call carga_nivel		;578c   ; los ajustes, de nuevo
	ld a,(0e039h)		;578f   ; A = el asalto que viene
	ld c,a			;5792
	ld a,(0e28bh)		;5793   ; energia que quita el UPPER del 2
	add a,c			;5796
	ld (0e28bh),a		;5797   ; energia que quita el UPPER del 2
	ld a,(0e28ch)		;579a   ; energia que quita el STRAIGHT del 2
	add a,c			;579d
	ld (0e28ch),a		;579e   ; energia que quita el STRAIGHT del 2
	ld a,(0e28eh)		;57a1   ; aguante que quita el UPPER del 2
	add a,c			;57a4
	ld (0e28eh),a		;57a5   ; aguante que quita el UPPER del 2
	ld a,(0e28fh)		;57a8   ; aguante que quita el STRAIGHT del 2
	add a,c			;57ab
	ld (0e28fh),a		;57ac   ; aguante que quita el STRAIGHT del 2
	ld a,(0e291h)		;57af   ; energia que quita el UPPER del 1
	add a,c			;57b2
	ld (0e291h),a		;57b3   ; energia que quita el UPPER del 1
	ld a,(0e292h)		;57b6   ; energia que quita el STRAIGHT del 1
	add a,c			;57b9
	ld (0e292h),a		;57ba   ; energia que quita el STRAIGHT del 1
	ld a,(0e294h)		;57bd   ; aguante que quita el UPPER del 1
	add a,c			;57c0
	ld (0e294h),a		;57c1   ; aguante que quita el UPPER del 1
	ld a,(0e295h)		;57c4   ; aguante que quita el STRAIGHT del 1
	add a,c			;57c7
	ld (0e295h),a		;57c8   ; aguante que quita el STRAIGHT del 1
	ret			;57cb
reloj_descanso:
	ld hl,0e03dh		;57cc   ; los segundos de descanso
	dec (hl)			;57cf
	ret nz			;57d0
	ld (hl),008h		;57d1   ; ocho para el siguiente
	res 2,(ix+000h)		;57d3   ; se acabo el descanso
	ret			;57d7
cuenta_uno_mas:
	ld hl,0e043h		;57d8   ; la cuenta
	inc (hl)			;57db
	ret			;57dc
recupera:		; Por segundo: 2 peleando, 4 en el suelo, 8 en el descanso
	bit 2,(ix+000h)		;57dd   ; descanso
	jr z,recupera_peleando		;57e1
	ld a,(hl)			;57e3
	add a,004h		;57e4   ; descansando
	ld (hl),a			;57e6
	jr recupera_dos_mas		;57e7
recupera_peleando:
	ld a,(de)			;57e9
	bit 0,a		;57ea   ; en el suelo?
	jr z,recupera_dos		;57ec
recupera_dos_mas:
	inc (hl)			;57ee
	inc (hl)			;57ef
recupera_dos:
	inc (hl)			;57f0
	inc (hl)			;57f1
	ld a,(hl)			;57f2
	cp 080h		;57f3   ; tope 127
	ret c			;57f5
	ld (hl),07fh		;57f6
	ret			;57f8

; ----------------------------------------------------------------------
; El aguante (0xE03F, 0xE040) es lo que hay que gastar para tumbar a alguien con menos de 40 de energia. Aqui hay un fallo: 0x5815 compara la energia (A) donde lo suyo
; era el aguante que acaba de subir. Con 13 o mas de energia el aguante se rellena entero, a 12, cada segundo; con menos de 13 sube uno por segundo y sin tope.
; ----------------------------------------------------------------------
recupera_aguante:
	ld hl,0e03fh		;57f9   ; el aguante del 1
	ld de,0e00fh		;57fc   ; la energia del 1
	call aguante_de_uno		;57ff
	ld hl,0e040h		;5802   ; el aguante del 2
	ld de,0e010h		;5805   ; la energia del 2
aguante_de_uno:
	ld a,(de)			;5808
	cp 028h		;5809   ; con 40 o mas, entero
	jr nc,aguante_entero		;580b
	cp 011h		;580d   ; con 17 o mas, de dos en dos
	jr nc,aguante_dos		;580f
	jr aguante_uno		;5811
aguante_dos:
	inc (hl)			;5813
aguante_uno:
	inc (hl)			;5814
	cp 00dh		;5815   ; A sigue siendo la energia
	ret c			;5817
aguante_entero:
	ld (hl),00ch		;5818
	ret			;581a
gasta_acometida:
	ld a,(0e062h)		;581b   ; los segundos de acometida
	or a			;581e
	ret z			;581f
	dec a			;5820
	ld (0e062h),a		;5821   ; los segundos de acometida
	ret			;5824
pasa_el_golpe:
	ld a,(0e05fh)		;5825   ; el 1, tocado
	or a			;5828   ; ya se le ha pasado
	jr z,pasa_el_golpe_2		;5829
	dec a			;582b
	ld (0e05fh),a		;582c   ; el 1, tocado
pasa_el_golpe_2:
	ld a,(0e060h)		;582f   ; el 2, tocado
	or a			;5832   ; ya se le ha pasado
	ret z			;5833
	dec a			;5834
	ld (0e060h),a		;5835   ; el 2, tocado
	ret			;5838
pasa_los_golpes:
	ld hl,0e034h		;5839   ; lo que le queda al golpe del 1
	ld a,(hl)			;583c
	or a			;583d
	jr z,pasa_golpe_2		;583e
	dec (hl)			;5840
pasa_golpe_2:
	ld hl,0e035h		;5841   ; lo que le queda al golpe del 2
	ld a,(hl)			;5844
	or a			;5845
	ret z			;5846
	dec (hl)			;5847
	ret			;5848
cuenta_del_publico:
	ld a,(0e06bh)		;5849   ; lo que falta para que se mueva
	dec a			;584c
	cp 0ffh		;584d   ; al pasar de cero
	jr nz,publico_guarda		;584f
	ld a,(0e06ah)		;5851   ; otra vez
publico_guarda:
	ld (0e06bh),a		;5854   ; lo que falta para que se mueva
	ret			;5857
balanceo:		; El vaiven de cada uno: cuanto mas cansado, mas despacio
	ld hl,0e05bh		;5858   ; el vaiven del 1
	ld de,0e05dh		;585b   ; cuanto dura el vaiven del 1
	ld bc,0e00fh		;585e   ; la energia del 1
	call balanceo_de_uno		;5861
	ld hl,0e05ch		;5864   ; el vaiven del 2
	ld de,0e05eh		;5867   ; cuanto dura el del 2
	ld bc,0e010h		;586a   ; la energia del 2
balanceo_de_uno:
	ld a,(hl)			;586d
	or a			;586e
	jr nz,balanceo_baja		;586f
	push hl			;5871
	push de			;5872
	ld a,(bc)			;5873
	ld l,a			;5874
	ld h,000h		;5875
	ld e,006h		;5877   ; de 33 cuadros, uno menos por cada seis de energia
	call divide		;5879
	ld a,021h		;587c
	sub e			;587e
	pop de			;587f
	pop hl			;5880
	ld (de),a			;5881   ; lo que dura entero
	inc a			;5882
	ld (hl),a			;5883   ; lo que queda
balanceo_baja:
	dec (hl)			;5884
	ret			;5885

; ----------------------------------------------------------------------
; ===== ANDAR Y DISTANCIA =====
; 0xE036, a cero lo que pasa. Bit 7: a menos de seis casillas, llega el STRAIGHT. Bit 6: a menos de cinco, llegan todos. Bits 0 y 3: ya no caben mas cerca. Bit 1: el 1 en
; las cuerdas. Bit 2: el 2 en las suyas.
; ----------------------------------------------------------------------
anda:
	bit 0,(iy+004h)		;5886   ; toca andar?
	ret nz			;588a
	ld hl,0e036h		;588b   ; las distancias
	ld (hl),0ffh		;588e   ; todo se puede
	ld a,(0e021h)		;5890   ; x del 1
	cp 014h		;5893   ; su rincon
	jr nc,anda_2_en_su_rincon		;5895
	res 4,(hl)		;5897   ; (este no lo mira nadie)
	res 1,(hl)		;5899   ; mas a la izquierda, no
anda_2_en_su_rincon:
	ld a,(0e022h)		;589b   ; x del 2
	cp 062h		;589e   ; el otro rincon
	jr c,mide		;58a0   ; (ni este)
	res 5,(hl)		;58a2   ; mas a la derecha, no
	res 2,(hl)		;58a4
mide:
	ld a,(0e021h)		;58a6   ; x del 1
	srl a		;58a9   ; a casillas
	srl a		;58ab
	add a,006h		;58ad   ; la del 1 y seis mas
	ld c,a			;58af
	ld a,(0e022h)		;58b0   ; x del 2
	srl a		;58b3
	srl a		;58b5
	cp c			;58b7   ; el 2 esta mas alla
	jr nc,mide_cerca		;58b8
	res 7,(hl)		;58ba   ; a tiro de STRAIGHT
mide_cerca:
	dec c			;58bc
	cp c			;58bd
	jr nc,mueve_a_los_dos		;58be
	ld b,a			;58c0
	ld a,c			;58c1
	sub b			;58c2
	cp 002h		;58c3   ; uno encima del otro:
	jr nz,a_tiro		;58c5
	ld a,(0e022h)		;58c7   ; x del 2
	inc a			;58ca   ; el 2, un paso atras
	ld (0e022h),a		;58cb   ; x del 2
a_tiro:
	set 7,(hl)		;58ce   ; (con el bit 6 basta)
	res 6,(hl)		;58d0   ; a tiro de todos
	res 0,(hl)		;58d2   ; el 1 no puede ir a la derecha
	res 3,(hl)		;58d4   ; ni el 2 a la izquierda
mueve_a_los_dos:
	ld a,(0e00ch)		;58d6   ; las teclas del 2
	ld b,a			;58d9
	ld a,(0e00bh)		;58da   ; las del 1
	ld c,a			;58dd
	ld a,(hl)			;58de   ; lo que se puede
	ld hl,0e021h		;58df   ; x del 1
	call mueve		;58e2
	ld c,b			;58e5
	ld hl,0e022h		;58e6   ; x del 2
mueve:
	rrca			;58e9   ; se puede a la derecha?
	bit 3,c		;58ea   ; y la pulsa?
	jr nc,mueve_izquierda		;58ec
	jr nz,mueve_izquierda		;58ee
	inc (hl)			;58f0   ; dos puntos
mueve_izquierda:
	rrca			;58f1   ; se puede a la izquierda?
	bit 2,c		;58f2   ; y la pulsa?
	ret nc			;58f4
	ret nz			;58f5
	dec (hl)			;58f6   ; dos puntos
	ret			;58f7

; ----------------------------------------------------------------------
; ===== EL MOTOR DE SONIDO =====
; Ocho voces de 28 bytes desde 0xE310. Cada sonido trae sus voces ya colocadas. Varias comparten canal del PSG y las que llegan despues hacen callar a las otras
; con el bit 2. Ficha: +0 marcas (7 suena, 6 sin periodo, 5 se desliza, 3 periodos sueltos, 2 tapada), +1 canal, +2 compas, +3 cuadros que lleva, +5 duracion, +7 donde lee,
; +9 transporte, +0A pila, +0C envolvente, +0D volumen, +0E numero de sonido, +0F paso, +11 periodo, +13 el que suena, +15 al que se desliza, +17 volumen que suena, +18 repeticiones.
; ----------------------------------------------------------------------
motor_de_sonido:		; Una vez por cuadro
	call atiende_pedido		;58f8   ; si han pedido algo
	ld ix,0e310h		;58fb   ; la primera voz
	ld b,008h		;58ff   ; ocho voces
voz_siguiente:
	push bc			;5901
	bit 7,(ix+000h)		;5902   ; suena
	call nz,toca_voz		;5906
	ld de,0001ch		;5909   ; 28 bytes cada una
	add ix,de		;590c
	pop bc			;590e
	djnz voz_siguiente		;590f
	ret			;5911
atiende_pedido:
	ld a,(0e302h)		;5912   ; el sonido pedido
	bit 7,a		;5915   ; 0: callar todo
	jp z,calla_todo		;5917
	cp 0ffh		;591a   ; 0xFF: lo mismo
	jp z,calla_todo		;591c
	ld hl,05940h		;591f   ; busca el numero desde el final de la lista
	ld bc,0000fh		;5922
	cpdr		;5925
	ret nz			;5927   ; 0x80: nada nuevo
	ld hl,05941h		;5928   ; BC = los que quedaban por mirar
	add hl,bc			;592b   ; dos bytes cada uno
	add hl,bc			;592c
	ld a,(hl)			;592d
	inc hl			;592e
	ld h,(hl)			;592f
	ld l,a			;5930
	jp (hl)			;5931   ; a su rutina

; ----------------------------------------------------------------------
; DATOS numeros_de_sonido
;   0x5932..0x5941  (15 bytes)
DATA_numeros_de_sonido:
	defb 081h,082h,083h,084h,085h,086h,087h,088h,089h,08ah,08bh,08ch,08dh,08eh,08fh	; 5932  ...............

; ----------------------------------------------------------------------
; DATOS rutinas_de_sonido
;   0x5941..0x595f  (30 bytes)
DATA_rutinas_de_sonido:
	defw 0595fh,05977h,0598bh,059a4h,059c2h	; 5941
	defw 059dbh,059feh,05a21h,05a37h,05a4dh	; 594b
	defw 05a5eh,05a72h,05a95h,05ab7h,05ad9h	; 5955

; ======================================================================
; CODIGO 0x595f..0x5c05  (678 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; Cada sonido: los que son musica callan todo antes; los golpes solo tapan las voces que ocupan su canal, y no suenan si manda una musica (0xE301).
; ----------------------------------------------------------------------
sonido_81:		; La musica de antes del combate
	call calla_todo		;595f   ; calla lo demas
	ld c,0b8h		;5962   ; tres tonos, sin ruido
	call mezclador		;5964
	ld hl,0e300h		;5967   ; bit 0: musica de fondo
	set 0,(hl)		;596a   ; bit 0: hay musica de fondo (al soltar otro sonido, vuelve)
	ld hl,05ec2h		;596c
	ld de,0e310h		;596f   ; la primera voz
	xor a			;5972
	ex af,af'			;5973
	jp coloca_voces		;5974
sonido_82:		; Victoria
	call calla_todo		;5977   ; calla lo demas
	ld c,0b8h		;597a   ; tres tonos, sin ruido
	call mezclador		;597c
	ld hl,05f53h		;597f
	ld de,0e310h		;5982   ; la primera voz
	ld a,001h		;5985
	ex af,af'			;5987
	jp coloca_voces		;5988
sonido_83:		; La campana
	call calla_todo		;598b   ; calla lo demas
	ld hl,0e301h		;598e   ; bits 0 y 1: manda una musica
	set 0,(hl)		;5991   ; nadie la tapa
	ld c,0b8h		;5993   ; tres tonos, sin ruido
	call mezclador		;5995
	ld hl,06011h		;5998
	ld de,0e310h		;599b   ; la primera voz
	ld a,002h		;599e
	ex af,af'			;59a0
	jp coloca_voces		;59a1
sonido_84:		; Cada numero de la cuenta, y la flecha del menu
	ld hl,0e301h		;59a4   ; bits 0 y 1: manda una musica
	bit 1,(hl)		;59a7   ; mientras suene el "uno", no
	jp nz,pedido_atendido		;59a9
	ld hl,0e380h		;59ac   ; la quinta voz
	set 2,(hl)		;59af   ; tapa la voz del publico
	ld hl,0e39ch		;59b1   ; la sexta voz
	set 2,(hl)		;59b4   ; y su ruido
	ld hl,06058h		;59b6
	ld de,0e310h		;59b9   ; la primera voz
	ld a,003h		;59bc
	ex af,af'			;59be
	jp coloca_voces		;59bf
sonido_85:		; El "uno" de la cuenta
	ld c,0b8h		;59c2   ; tres tonos, sin ruido
	call mezclador		;59c4
	ld hl,0e301h		;59c7   ; bits 0 y 1: manda una musica
	set 1,(hl)		;59ca   ; que no la tapen
	call calla_todo		;59cc   ; calla lo demas
	ld hl,0608eh		;59cf
	ld de,0e310h		;59d2   ; la primera voz
	ld a,004h		;59d5
	ex af,af'			;59d7
	jp coloca_voces		;59d8
sonido_86:		; JAB del 1, al aire
	ld a,(0e301h)		;59db   ; bits 0 y 1: manda una musica
	and 003h		;59de   ; manda otro
	jp nz,pedido_atendido		;59e0
	ld hl,0e348h		;59e3   ; la tercera voz
	set 2,(hl)		;59e6   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;59e8   ; la septima voz
	set 2,(hl)		;59eb   ; y el ruido del publico
	ld c,09ch		;59ed   ; ruido en el tercer canal
	call mezclador		;59ef
	ld hl,060d1h		;59f2
	ld de,0e364h		;59f5   ; la cuarta voz
	ld a,005h		;59f8
	ex af,af'			;59fa
	jp coloca_voces		;59fb
sonido_87:		; JAB del 2, al aire
	ld a,(0e301h)		;59fe   ; bits 0 y 1: manda una musica
	and 003h		;5a01   ; manda otro
	jp nz,pedido_atendido		;5a03
	ld hl,0e348h		;5a06   ; la tercera voz
	set 2,(hl)		;5a09   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;5a0b   ; la septima voz
	set 2,(hl)		;5a0e   ; y el ruido del publico
	ld c,09ch		;5a10   ; ruido en el tercer canal
	call mezclador		;5a12
	ld hl,060f1h		;5a15
	ld de,0e364h		;5a18   ; la cuarta voz
	ld a,006h		;5a1b
	ex af,af'			;5a1d
	jp coloca_voces		;5a1e
sonido_88:		; Le han dado al 2
	ld hl,0e380h		;5a21   ; la quinta voz
	set 2,(hl)		;5a24   ; tapa las voces del publico
	ld hl,0e39ch		;5a26   ; la sexta voz
	set 2,(hl)		;5a29
	ld hl,06111h		;5a2b
	ld de,0e310h		;5a2e   ; la primera voz
	ld a,007h		;5a31
	ex af,af'			;5a33
	jp coloca_voces		;5a34
sonido_89:		; Le han dado al 1
	ld hl,0e380h		;5a37   ; la quinta voz
	set 2,(hl)		;5a3a   ; tapa las voces del publico
	ld hl,0e39ch		;5a3c   ; la sexta voz
	set 2,(hl)		;5a3f
	ld hl,06155h		;5a41
	ld de,0e310h		;5a44   ; la primera voz
	ld a,008h		;5a47
	ex af,af'			;5a49
	jp coloca_voces		;5a4a
sonido_8A:		; El publico
	ld c,09ch		;5a4d   ; ruido en el tercer canal
	call mezclador		;5a4f
	ld hl,06195h		;5a52
	ld de,0e380h		;5a55   ; la quinta voz
	ld a,009h		;5a58
	ex af,af'			;5a5a
	jp coloca_voces		;5a5b
sonido_8B:		; Derrota
	ld c,0b8h		;5a5e   ; tres tonos, sin ruido
	call mezclador		;5a60
	call calla_todo		;5a63   ; calla lo demas
	ld hl,06298h		;5a66
	ld de,0e310h		;5a69   ; la primera voz
	ld a,00ah		;5a6c
	ex af,af'			;5a6e
	jp coloca_voces		;5a6f
sonido_8C:		; STRAIGHT del 1
	ld a,(0e301h)		;5a72   ; bits 0 y 1: manda una musica
	and 003h		;5a75   ; manda otro
	jp nz,pedido_atendido		;5a77
	ld hl,0e348h		;5a7a   ; la tercera voz
	set 2,(hl)		;5a7d   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;5a7f   ; la septima voz
	set 2,(hl)		;5a82   ; y el ruido del publico
	ld c,09ch		;5a84   ; ruido en el tercer canal
	call mezclador		;5a86
	ld hl,0630ah		;5a89
	ld de,0e364h		;5a8c   ; la cuarta voz
	ld a,00bh		;5a8f
	ex af,af'			;5a91
	jp coloca_voces		;5a92
sonido_8D:		; UPPER del 1
	ld a,(0e301h)		;5a95   ; bits 0 y 1: manda una musica
	and 003h		;5a98   ; manda otro
	jp nz,pedido_atendido		;5a9a
	ld c,09ch		;5a9d   ; ruido en el tercer canal
	call mezclador		;5a9f
	ld hl,0e348h		;5aa2   ; la tercera voz
	set 2,(hl)		;5aa5   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;5aa7   ; la septima voz
	set 2,(hl)		;5aaa   ; y el ruido del publico
	ld hl,0632bh		;5aac
	ld de,0e364h		;5aaf   ; la cuarta voz
	ld a,00ch		;5ab2
	ex af,af'			;5ab4
	jr coloca_voces		;5ab5
sonido_8E:		; STRAIGHT del 2
	ld a,(0e301h)		;5ab7   ; bits 0 y 1: manda una musica
	and 003h		;5aba   ; manda otro
	jp nz,pedido_atendido		;5abc
	ld c,09ch		;5abf   ; ruido en el tercer canal
	call mezclador		;5ac1
	ld hl,0e348h		;5ac4   ; la tercera voz
	set 2,(hl)		;5ac7   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;5ac9   ; la septima voz
	set 2,(hl)		;5acc   ; y el ruido del publico
	ld hl,06350h		;5ace
	ld de,0e364h		;5ad1   ; la cuarta voz
	ld a,00dh		;5ad4
	ex af,af'			;5ad6
	jr coloca_voces		;5ad7
sonido_8F:		; UPPER del 2
	ld a,(0e301h)		;5ad9   ; bits 0 y 1: manda una musica
	and 003h		;5adc   ; manda otro
	jp nz,pedido_atendido		;5ade
	ld c,09ch		;5ae1   ; ruido en el tercer canal
	call mezclador		;5ae3
	ld hl,0e348h		;5ae6   ; la tercera voz
	set 2,(hl)		;5ae9   ; tapa el tercer canal de la musica
	ld hl,0e3b8h		;5aeb   ; la septima voz
	set 2,(hl)		;5aee   ; y el ruido del publico
	ld hl,06371h		;5af0
	ld de,0e364h		;5af3   ; la cuarta voz
	ld a,00eh		;5af6
	ex af,af'			;5af8
coloca_voces:		; HL = la cabecera del sonido, DE = la primera voz que ocupa, A' = su numero
	ld a,(hl)			;5af9   ; la lista de voces
	inc hl			;5afa
	ld h,(hl)			;5afb
	ld l,a			;5afc
	ld b,(hl)			;5afd   ; cuantas
	inc hl			;5afe
coloca_voz:
	push bc			;5aff
	ld a,(hl)			;5b00
	inc hl			;5b01
	push hl			;5b02
	ld h,(hl)			;5b03
	ld l,a			;5b04
	ld bc,0000eh		;5b05   ; 14 bytes de salida
	ldir		;5b08
	ex af,af'			;5b0a
	ld (de),a			;5b0b   ; el numero, para buscar sus envolventes
	ex af,af'			;5b0c
	inc de			;5b0d
	xor a			;5b0e
	ld b,00dh		;5b0f   ; lo demas, a cero
coloca_ceros:
	ld (de),a			;5b11
	inc de			;5b12
	djnz coloca_ceros		;5b13
	pop hl			;5b15
	inc hl			;5b16
	pop bc			;5b17
	djnz coloca_voz		;5b18
pedido_atendido:
	ld a,080h		;5b1a   ; 0x80: nada pendiente
	ld (0e302h),a		;5b1c   ; el sonido pedido
	ret			;5b1f

; ----------------------------------------------------------------------
; Una voz, un cuadro: avanza la nota, calcula deslizamiento y envolvente y lo escribe en el PSG.
; ----------------------------------------------------------------------
toca_voz:
	ld e,(ix+003h)		;5b20   ; los cuadros que lleva
	ld d,(ix+004h)		;5b23   ; los cuadros, byte alto
	inc de			;5b26   ; un cuadro mas
	ld (ix+003h),e		;5b27   ; los cuadros que lleva
	ld (ix+004h),d		;5b2a   ; los cuadros, byte alto
	ld l,(ix+005h)		;5b2d   ; la duracion
	ld h,(ix+006h)		;5b30   ; la duracion, byte alto
	or a			;5b33
	sbc hl,de		;5b34   ; la nota se ha acabado?
	call z,nota_siguiente		;5b36   ; la siguiente
	ld e,(ix+011h)		;5b39   ; el periodo de la nota
	ld d,(ix+012h)		;5b3c   ; el periodo, byte alto
	ld a,e			;5b3f
	or d			;5b40   ; periodo 0: silencio
	jr nz,voz_periodo		;5b41
	ld (ix+017h),000h		;5b43   ; el volumen que suena
	jp voz_al_volumen		;5b47
voz_periodo:
	bit 5,(ix+000h)		;5b4a   ; se desliza?
	jr nz,voz_desliza		;5b4e
	ld (ix+013h),e		;5b50   ; el periodo que suena
	ld (ix+014h),d		;5b53   ; el que suena, byte alto
	jr voz_volumen		;5b56
voz_desliza:
	push de			;5b58
	ld l,(ix+015h)		;5b59   ; el periodo al que se desliza
	ld h,(ix+016h)		;5b5c   ; byte alto
	or a			;5b5f
	sbc hl,de		;5b60   ; lo que hay de un periodo al otro
	push af			;5b62
	ld a,l			;5b63
	jp p,desliza_parte		;5b64   ; en positivo
	neg		;5b67
desliza_parte:
	ld h,a			;5b69
	ld e,(ix+003h)		;5b6a   ; los cuadros que lleva
	call multiplica_sonido		;5b6d   ; por lo que lleva
	ld e,(ix+005h)		;5b70   ; la duracion
	call divide_sonido		;5b73   ; entre lo que dura
	ld e,a			;5b76
	ld d,000h		;5b77
	pop af			;5b79   ; el signo
	ld a,e			;5b7a
	jp p,desliza_suma		;5b7b
	neg		;5b7e
	jr z,desliza_suma		;5b80
	dec d			;5b82
	ld e,a			;5b83
desliza_suma:
	pop hl			;5b84
	add hl,de			;5b85
	ld (ix+013h),l		;5b86   ; el periodo que suena
	ld (ix+014h),h		;5b89   ; el que suena, byte alto
voz_volumen:
	ld a,(ix+00ch)		;5b8c   ; la envolvente
	or a			;5b8f   ; sin envolvente: el volumen, tal cual
	jr nz,voz_envolvente		;5b90
	ld a,(ix+00dh)		;5b92   ; el volumen
	and 00fh		;5b95
	ld (ix+017h),a		;5b97   ; el volumen que suena
	jr voz_al_psg		;5b9a
voz_envolvente:
	dec a			;5b9c   ; la primera es la 1
	ld hl,05ea3h		;5b9d   ; la tabla de sonidos, salvo su primer byte
	inc hl			;5ba0
	ld b,000h		;5ba1
	ld c,(ix+00eh)		;5ba3   ; que sonido es
	add hl,bc			;5ba6   ; la de este
	add hl,bc			;5ba7
	ld c,(hl)			;5ba8
	inc hl			;5ba9
	ld h,(hl)			;5baa
	ld l,c			;5bab
	ld c,002h		;5bac   ; la segunda palabra: sus envolventes
	add hl,bc			;5bae
	ld c,(hl)			;5baf
	inc hl			;5bb0
	ld h,(hl)			;5bb1
	ld l,c			;5bb2
	ld c,a			;5bb3
	ld b,000h		;5bb4
	add hl,bc			;5bb6   ; la que toque
	add hl,bc			;5bb7
	ld a,(hl)			;5bb8
	inc hl			;5bb9
	ld h,(hl)			;5bba
	ld l,a			;5bbb
	call envolvente		;5bbc
voz_al_psg:
	bit 6,(ix+000h)		;5bbf   ; sin periodo
	jr nz,voz_al_volumen		;5bc3
	ld hl,05c05h		;5bc5   ; periodo, byte bajo
	call registro_del_canal		;5bc8
	ld a,(ix+013h)		;5bcb   ; el periodo que suena
	ld e,a			;5bce
	ld a,c			;5bcf
	call al_psg		;5bd0   ; al PSG
	ld hl,05c09h		;5bd3   ; y alto
	call registro_del_canal		;5bd6
	ld a,c			;5bd9
	cp 006h		;5bda   ; el ruido solo tiene uno
	jr z,voz_al_volumen		;5bdc
	ld a,(ix+014h)		;5bde   ; el que suena, byte alto
	and 00fh		;5be1
	ld e,a			;5be3
	ld a,c			;5be4
	call al_psg		;5be5   ; al PSG
voz_al_volumen:
	ld hl,05c0dh		;5be8
	call registro_del_canal		;5beb
	ld a,(ix+017h)		;5bee   ; el volumen que suena
	and 01fh		;5bf1
	bit 4,a		;5bf3   ; envolvente del propio PSG
	jp nz,voz_escribe		;5bf5
	sub 003h		;5bf8   ; todo suena tres puntos mas bajo
	bit 7,a		;5bfa   ; y no menos de cero
	jp z,voz_escribe		;5bfc
	xor a			;5bff
voz_escribe:
	ld e,a			;5c00
	ld a,c			;5c01
	jp al_psg		;5c02

; ----------------------------------------------------------------------
; DATOS registro_bajo: canal 0, 1, 2 y ruido
;   0x5c05..0x5c09  (4 bytes)
DATA_registro_bajo:
	defb 000h,002h,004h,006h	; 5c05

; ----------------------------------------------------------------------
; DATOS registro_alto
;   0x5c09..0x5c0d  (4 bytes)
DATA_registro_alto:
	defb 001h,003h,005h,006h	; 5c09

; ----------------------------------------------------------------------
; DATOS registro_volumen
;   0x5c0d..0x5c11  (4 bytes)
DATA_registro_volumen:
	defb 008h,009h,00ah,00ah	; 5c0d

; ======================================================================
; CODIGO 0x5c11..0x5ce4  (211 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; Envolventes: medio byte por cuadro. 0, desde el principio; 1, ahi se queda; 2, silencio; de 3 a 15, lo que se quita al volumen (15, nada).
; ----------------------------------------------------------------------
envolvente_desde:
	ld (ix+00fh),a		;5c11   ; el paso de la envolvente
envolvente:
	push hl			;5c14
	ld a,(ix+00fh)		;5c15   ; el paso de la envolvente
	srl a		;5c18   ; dos pasos por byte
	push af			;5c1a
	ld c,a			;5c1b
	ld b,000h		;5c1c
	add hl,bc			;5c1e
	pop af			;5c1f
	ld a,(hl)			;5c20
	pop hl			;5c21
	jr c,envolvente_resta		;5c22   ; los impares, el medio byte bajo
	rrca			;5c24   ; los pares, el alto
	rrca			;5c25
	rrca			;5c26
	rrca			;5c27
	or a			;5c28   ; 0: vuelta a empezar
	jr z,envolvente_desde		;5c29
	cp 010h		;5c2b   ; 1:
	jr nz,envolvente_fin		;5c2d
	dec (ix+00fh)		;5c2f   ; repite el anterior
	jr envolvente		;5c32
envolvente_fin:
	cp 020h		;5c34   ; 2: silencio
	jr z,envolvente_cero		;5c36
envolvente_resta:
	inc (ix+00fh)		;5c38   ; el paso de la envolvente
	or 0f0h		;5c3b   ; de -12 a 0
	add a,(ix+00dh)		;5c3d   ; el volumen
	inc a			;5c40
	jr c,envolvente_pone		;5c41   ; no baja de cero
envolvente_cero:
	xor a			;5c43
envolvente_pone:
	ld (ix+017h),a		;5c44   ; el volumen que suena
	ret			;5c47

; ----------------------------------------------------------------------
; ===== LEER LA MUSICA =====
; 0, silencio; de 1 a 0x7F, nota (mas el transporte) y despues su duracion; de 0x80 en adelante, orden.
; ----------------------------------------------------------------------
nota_siguiente:
	ld e,(ix+007h)		;5c48   ; donde lee
	ld d,(ix+008h)		;5c4b   ; donde lee, byte alto
lee_nota:
	ld a,(de)			;5c4e
	inc de			;5c4f
	or a			;5c50
	jp m,orden_de_musica		;5c51   ; una orden
	bit 3,(ix+000h)		;5c54   ; periodos sueltos?
	jr nz,periodo_suelto		;5c58
	or a			;5c5a
	jr z,busca_periodo		;5c5b   ; el silencio no se transporta
	add a,(ix+009h)		;5c5d   ; el transporte
busca_periodo:
	ld hl,05e0ah		;5c60   ; la tabla de notas
	ld c,a			;5c63
	ld b,000h		;5c64
	add hl,bc			;5c66
	add hl,bc			;5c67
	ld a,(hl)			;5c68
	ld (ix+011h),a		;5c69   ; el periodo de la nota
	inc hl			;5c6c
	ld a,(hl)			;5c6d
	ld (ix+012h),a		;5c6e   ; el periodo, byte alto
	bit 5,(ix+000h)		;5c71   ; las marcas de la voz
	jr z,lee_duracion		;5c75   ; no se desliza
	ld a,(de)			;5c77   ; la nota a la que se desliza
	inc de			;5c78
	add a,(ix+009h)		;5c79   ; el transporte
	ld hl,05e0ah		;5c7c
	ld c,a			;5c7f
	ld b,000h		;5c80
	add hl,bc			;5c82
	add hl,bc			;5c83
	ld a,(hl)			;5c84
	ld (ix+015h),a		;5c85   ; el periodo al que se desliza
	inc hl			;5c88
	ld a,(hl)			;5c89
	ld (ix+016h),a		;5c8a   ; byte alto
lee_duracion:
	push de			;5c8d
	ld a,(de)			;5c8e
	ld h,a			;5c8f
	ld e,(ix+002h)		;5c90   ; el compas
	call multiplica_sonido		;5c93   ; por el compas
	pop de			;5c96
	ld (ix+005h),l		;5c97   ; la duracion
	ld (ix+006h),h		;5c9a   ; la duracion, byte alto
	xor a			;5c9d   ; la envolvente, desde el principio
	ld (ix+00fh),a		;5c9e   ; el paso de la envolvente
	ld (ix+010h),a		;5ca1   ; a cero; no se usa
	inc de			;5ca4
	ld (ix+007h),e		;5ca5   ; donde lee
	ld (ix+008h),d		;5ca8   ; donde lee, byte alto
	xor a			;5cab
	ld (ix+003h),a		;5cac   ; los cuadros que lleva
	ld (ix+004h),a		;5caf   ; los cuadros, byte alto
	ret			;5cb2
periodo_suelto:		; Primero el byte alto
	ld (ix+012h),a		;5cb3   ; el periodo, byte alto
	ld a,(de)			;5cb6
	inc de			;5cb7
	ld (ix+011h),a		;5cb8   ; el periodo de la nota
	bit 5,(ix+000h)		;5cbb   ; las marcas de la voz
	jr z,lee_duracion		;5cbf   ; no se desliza
	ld a,(de)			;5cc1   ; el otro periodo
	inc de			;5cc2
	ld (ix+016h),a		;5cc3   ; byte alto
	ld a,(de)			;5cc6
	inc de			;5cc7
	ld (ix+015h),a		;5cc8   ; el periodo al que se desliza
	jr lee_duracion		;5ccb
orden_de_musica:
	ld hl,orden_hecha		;5ccd   ; la vuelta, a mano
	push hl			;5cd0
	and 03fh		;5cd1   ; el numero de orden
	ld hl,05ce4h		;5cd3   ; la tabla
	ld c,a			;5cd6
	ld b,000h		;5cd7
	add hl,bc			;5cd9
	add hl,bc			;5cda
	ld a,(hl)			;5cdb
	inc hl			;5cdc
	ld h,(hl)			;5cdd
	ld l,a			;5cde
	jp (hl)			;5cdf
orden_hecha:
	inc de			;5ce0
	jp lee_nota		;5ce1

; ----------------------------------------------------------------------
; DATOS ordenes_de_musica: 80 nada; 81 y 82 volumen; 83 fin; 84 ruido; 85
;   envolvente; 86 salta; 87 se desliza; 88 ya no; 89 periodos sueltos; 8A ya
;   no; 8B llama; 8C vuelve; 8D y 8E repite; 8F, 90, 91, 92 y 93, otros
;   finales
;   0x5ce4..0x5d0c  (40 bytes)
DATA_ordenes_de_musica:
	defw 05d66h,05d52h,05d52h,05d38h,05dc0h	; 5ce4
	defw 05d57h,05d5ch,05d62h,05d68h,05d6eh	; 5cee
	defw 05d74h,05d7ah,05d95h,05da8h,05da8h	; 5cf8
	defw 05d2eh,05d14h,05d2eh,05d0ch,05d45h	; 5d02

; ======================================================================
; CODIGO 0x5d0c..0x5e0a  (254 bytes)
; ======================================================================


fin_de_fondo:
	ld hl,0e300h		;5d0c   ; bit 0: musica de fondo
	res 0,(hl)		;5d0f   ; ya no hay musica de fondo
	jp fin		;5d11
fin_de_golpe:
	ld hl,0e300h		;5d14   ; bit 0: musica de fondo
	bit 0,(hl)		;5d17   ; si debajo habia musica,
	jp z,fin_de_golpe_2		;5d19
	ld c,0b8h		;5d1c   ; sin ruido
	call mezclador		;5d1e
	ld hl,0e348h		;5d21   ; la tercera voz
	res 2,(hl)		;5d24   ; y que vuelva su tercer canal
fin_de_golpe_2:
	ld hl,0e3b8h		;5d26   ; la septima voz
	res 2,(hl)		;5d29   ; que vuelva el ruido del publico
	jp fin		;5d2b
fin_de_tocado:
	ld hl,0e380h		;5d2e   ; la quinta voz
	res 2,(hl)		;5d31   ; que vuelvan las voces del publico
	ld hl,0e39ch		;5d33   ; la sexta voz
	res 2,(hl)		;5d36
fin:
	call calla_la_voz		;5d38
	xor a			;5d3b
	ld (ix+000h),a		;5d3c   ; la voz se para
	pop hl			;5d3f   ; no vuelve al lector: directamente al bucle de voces
	pop hl			;5d40
	ld (0e301h),a		;5d41   ; los demas ya pueden sonar
	ret			;5d44

; ----------------------------------------------------------------------
; Igual que el anterior, byte a byte; ninguna musica usa la orden 0x93.
; ----------------------------------------------------------------------
fin_repetido:
	call calla_la_voz		;5d45
	xor a			;5d48
	ld (ix+000h),a		;5d49   ; las marcas de la voz
	pop hl			;5d4c
	pop hl			;5d4d
	ld (0e301h),a		;5d4e   ; bits 0 y 1: manda una musica
	ret			;5d51
orden_volumen:
	ld a,(de)			;5d52
	ld (ix+00dh),a		;5d53   ; el volumen
	ret			;5d56
orden_envolvente:
	ld a,(de)			;5d57
	ld (ix+00ch),a		;5d58   ; la envolvente
	ret			;5d5b
orden_salta:
	ex de,hl			;5d5c
	ld e,(hl)			;5d5d
	inc hl			;5d5e
	ld d,(hl)			;5d5f
	dec de			;5d60   ; el lector suma uno
	ret			;5d61
orden_desliza:
	set 5,(ix+000h)		;5d62   ; las marcas de la voz
orden_nada:
	dec de			;5d66   ; sin parametro
	ret			;5d67
orden_no_desliza:
	res 5,(ix+000h)		;5d68   ; las marcas de la voz
	dec de			;5d6c
	ret			;5d6d
orden_periodos:
	set 3,(ix+000h)		;5d6e   ; las marcas de la voz
	dec de			;5d72
	ret			;5d73
orden_notas:
	res 3,(ix+000h)		;5d74   ; las marcas de la voz
	dec de			;5d78
	ret			;5d79
orden_llama:
	ld a,(de)			;5d7a
	ld c,a			;5d7b
	inc de			;5d7c
	ld a,(de)			;5d7d
	ld b,a			;5d7e
	push bc			;5d7f   ; la direccion de vuelta, en la propia ficha
	push ix		;5d80
	pop hl			;5d82
	dec (ix+00ah)		;5d83   ; la pila
	ld c,(ix+00ah)		;5d86   ; la pila
	dec (ix+00ah)		;5d89   ; la pila
	ld b,000h		;5d8c
	add hl,bc			;5d8e
	ld (hl),d			;5d8f
	dec hl			;5d90
	ld (hl),e			;5d91
	pop de			;5d92
	dec de			;5d93
	ret			;5d94
orden_vuelve:
	push ix		;5d95
	pop hl			;5d97
	ld c,(ix+00ah)		;5d98   ; la pila
	ld b,000h		;5d9b
	add hl,bc			;5d9d
	ld e,(hl)			;5d9e
	inc hl			;5d9f
	ld d,(hl)			;5da0
	inc (ix+00ah)		;5da1   ; la pila
	inc (ix+00ah)		;5da4   ; la pila
	ret			;5da7
orden_repite:
	ld a,(de)			;5da8
	inc de			;5da9
	add a,018h		;5daa   ; cada bucle, su contador
	ld c,a			;5dac
	ld b,000h		;5dad
	push ix		;5daf
	pop hl			;5db1
	add hl,bc			;5db2
	ld a,(hl)			;5db3
	or a			;5db4
	jr nz,repite_cuenta		;5db5   ; ya habia empezado
	ld a,(de)			;5db7
	ld (hl),a			;5db8   ; la primera vez: cuantas
repite_cuenta:
	inc de			;5db9
	dec (hl)			;5dba
	jp nz,orden_salta		;5dbb   ; aun quedan: salta
	inc de			;5dbe
	ret			;5dbf
orden_ruido:
	ld c,09ch		;5dc0   ; ruido en el tercer canal
	call mezclador		;5dc2
	dec de			;5dc5
	ret			;5dc6
mezclador:		; C al registro 7 del PSG
	push de			;5dc7
	ld a,007h		;5dc8
	ld e,c			;5dca
	call al_psg_ya		;5dcb
	pop de			;5dce
	ret			;5dcf
registro_del_canal:		; C = el registro de la tabla HL que toca a la voz IX
	ld a,(ix+001h)		;5dd0   ; el canal
	and 00fh		;5dd3
	ld c,a			;5dd5
	ld b,000h		;5dd6
	add hl,bc			;5dd8
	ld c,(hl)			;5dd9
	ret			;5dda
calla_la_voz:
	ld hl,05c0dh		;5ddb
	call registro_del_canal		;5dde
	ld a,c			;5de1
	ld e,000h		;5de2
al_psg:		; E al registro A, si la voz no esta tapada
	bit 2,(ix+000h)		;5de4   ; bit 2: tapada
	ret nz			;5de8
al_psg_ya:
	call 00093h		;5de9   ; BIOS WRTPSG - Writes data to PSG-register
	di			;5dec   ; la BIOS la deja abierta
	ret			;5ded
calla_todo:
	ld hl,0e310h		;5dee   ; la primera voz
	ld de,0e311h		;5df1   ; la primera voz, un byte mas alla
	ld bc,000dfh		;5df4   ; las ocho voces
	ld (hl),000h		;5df7
	ldir		;5df9
	ld b,003h		;5dfb   ; los tres volumenes
	ld a,008h		;5dfd   ; desde el registro 8
calla_canal:
	ld e,000h		;5dff
	push af			;5e01
	call al_psg		;5e02
	pop af			;5e05
	inc a			;5e06
	djnz calla_canal		;5e07
	ret			;5e09

; ----------------------------------------------------------------------
; DATOS tabla_de_notas: periodos: el silencio y cinco octavas, de la 0x01 a la
;   0x3C
;   0x5e0a..0x5e84  (122 bytes)
DATA_tabla_de_notas:
	defw 00000h	; 5e0a
	defw 003ffh,003c7h,00390h,0035dh,0032dh,002ffh,002d4h,002abh,00285h,00261h,0023fh,0021eh	; 5e0c
	defw 00200h,001e3h,001c8h,001afh,00196h,00180h,0016ah,00156h,00143h,00130h,0011fh,0010fh	; 5e24
	defw 00100h,000f2h,000e4h,000d7h,000cbh,000c0h,000b5h,000abh,000a1h,00098h,00090h,00088h	; 5e3c
	defw 00080h,00079h,00072h,0006ch,00066h,00060h,0005bh,00055h,00051h,0004ch,00048h,00044h	; 5e54
	defw 00040h,0003ch,00039h,00036h,00033h,00030h,0002dh,0002bh,00028h,00026h,00024h,00022h	; 5e6c

; ======================================================================
; CODIGO 0x5e84..0x5ea3  (31 bytes)
; ======================================================================


multiplica_sonido:		; HL = H por E
	ld d,000h		;5e84
	ld l,d			;5e86
	ld b,008h		;5e87
multiplica_sonido_bit:
	add hl,hl			;5e89
	jr nc,multiplica_sonido_no		;5e8a
	add hl,de			;5e8c
multiplica_sonido_no:
	djnz multiplica_sonido_bit		;5e8d
	ret			;5e8f
divide_sonido:		; A = HL entre E
	ld b,008h		;5e90
divide_sonido_bit:
	adc hl,hl		;5e92
	ld a,h			;5e94
	jr c,divide_sonido_si		;5e95
	cp e			;5e97
	jr c,divide_sonido_no		;5e98
divide_sonido_si:
	sub e			;5e9a
	ld h,a			;5e9b
	or a			;5e9c
divide_sonido_no:
	djnz divide_sonido_bit		;5e9d
	ld a,l			;5e9f
	rla			;5ea0
	cpl			;5ea1
	ret			;5ea2

; ----------------------------------------------------------------------
; DATOS tabla_de_sonidos: el primer byte es cuantos hay
;   0x5ea3..0x5ec2  (31 bytes)

; ----------------------------------------------------------------------
; ===== LAS MUSICAS Y LOS SONIDOS =====
; De cada uno, dos palabras: sus voces y sus envolventes. Cada voz: 14 bytes para la ficha; el 7 y el 8 dicen donde empieza lo que toca.
; ----------------------------------------------------------------------
DATA_tabla_de_sonidos:
	defb 00fh	; 5ea3
	defw 05ec2h,05f53h,06011h,06058h,0608eh	; 5ea4
	defw 060d1h,060f1h,06111h,06155h,06195h	; 5eae
	defw 06298h,0630ah,0632bh,06350h,06371h	; 5eb8

; ----------------------------------------------------------------------
; DATOS musica_antes_del_combate
;   0x5ec2..0x5f53  (145 bytes)
DATA_musica_antes_del_combate:
	defw 05ec6h,05f40h	; 5ec2
	defb 003h	; 5ec6
	defw 05ecdh,05edbh,05ee9h	; 5ec7
	defb 080h,020h,003h,000h,000h,001h,000h,019h,05fh,000h,01ch,000h,000h,00dh	; 5ecd  . ......_.....
	defb 080h,021h,003h,000h,000h,001h,000h,019h,05fh,0f4h,01ch,000h,000h,00ch	; 5edb  .!......_.....
	defb 080h,022h,003h,000h,000h,001h,000h,02dh,05fh,0e8h,01ch,000h,000h,00dh	; 5ee9  .".....-_.....
	defb 085h,001h,02ch,002h,02eh,002h,02ch,002h,031h,002h,031h,002h,031h,002h,031h,004h	; 5ef7  ..,...,.1.1.1.1.
	defb 08dh,000h,002h,0f7h,05eh,02ch,002h,02eh,002h,02ch,002h,031h,004h,033h,004h,035h	; 5f07  ....^,...,.1.3.5
	defb 002h,08ch,08bh,0f7h,05eh,034h,004h,033h,002h,031h,008h,083h,08bh,0f7h,05eh,035h	; 5f17  ....^4.3.1....^5
	defb 004h,035h,002h,031h,008h,083h,085h,002h,000h,006h,025h,008h,019h,008h,025h,008h	; 5f27  .5.1......%...%.
	defb 019h,008h,027h,008h,029h,008h,025h,008h,092h,044h,05fh,049h,05fh,0dfh,0ffh,0cah	; 5f37  ..'.).%..D_I_...
	defb 086h,002h,0ceh,0ffh,0ffh,0ffh,0edh,0cbh,0a9h,087h,065h,001h	; 5f47  ..........e.

; ----------------------------------------------------------------------
; DATOS musica_victoria
;   0x5f53..0x6011  (190 bytes)
DATA_musica_victoria:
	defw 05f57h,05ff9h	; 5f53
	defb 003h	; 5f57
	defw 05f5eh,05f6ch,05f7ah	; 5f58
	defb 080h,020h,003h,000h,000h,001h,000h,088h,05fh,001h,01ch,000h,001h,00dh	; 5f5e  . ......_.....
	defb 080h,021h,003h,000h,000h,001h,000h,0b1h,05fh,001h,01ch,000h,001h,00ch	; 5f6c  .!......_.....
	defb 080h,022h,003h,000h,000h,001h,000h,0d6h,05fh,001h,01ch,000h,001h,00ch	; 5f7a  ."......_.....
	defb 025h,002h,020h,002h,025h,002h,029h,002h,025h,002h,029h,002h,02ch,002h,029h,002h	; 5f88  %. .%.).%.).,.).
	defb 02ch,002h,02eh,002h,02ah,002h,02eh,002h,030h,002h,02ch,002h,030h,002h,031h,006h	; 5f98  ,...*...0.,.0.1.
	defb 033h,002h,036h,002h,033h,002h,035h,012h,083h,020h,002h,01dh,002h,020h,002h,025h	; 5fa8  3.6.3.5.. ... .%
	defb 002h,020h,002h,025h,002h,029h,002h,025h,002h,029h,002h,02bh,002h,028h,002h,02bh	; 5fb8  . .%.).%.).+.(.+
	defb 002h,02ch,002h,02ah,002h,02ch,002h,02ch,006h,030h,006h,031h,012h,083h,00ch,002h	; 5fc8  .,.*.,.,.0.1....
	defb 00ch,002h,00ch,002h,00ah,006h,008h,002h,008h,002h,008h,002h,007h,006h,006h,002h	; 5fd8  ................
	defb 006h,002h,006h,002h,005h,006h,003h,002h,003h,002h,003h,002h,085h,002h,001h,012h	; 5fe8  ................
	defb 083h,0fdh,05fh,001h,060h,0ffh,0ffh,0a4h,001h,0cfh,0ffh,0ffh,0ffh,0ffh,0eeh,0cch	; 5ff8  .._.`...........
	defb 0bbh,0aah,099h,088h,077h,066h,055h,044h,001h	; 6008  ....wfUD.

; ----------------------------------------------------------------------
; DATOS sonido_campana
;   0x6011..0x6058  (71 bytes)
DATA_sonido_campana:
	defw 06015h,06049h	; 6011
	defb 003h	; 6015
	defw 0601ch,0602ah,06038h	; 6016
	defb 080h,020h,001h,000h,000h,001h,000h,046h,060h,004h,01ch,000h,001h,00fh	; 601c  . .....F`.....
	defb 080h,021h,001h,000h,000h,001h,000h,046h,060h,009h,01ch,000h,001h,00fh	; 602a  .!.....F`.....
	defb 080h,022h,001h,000h,000h,002h,000h,046h,060h,00ch,01ch,000h,001h,00fh	; 6038  .".....F`.....
	defb 031h,017h,093h,04bh,060h,0efh,0ffh,0ffh,0ddh,0cch,0bbh,0bbh,0bbh,0a9h,099h,088h	; 6046  1..K`...........
	defb 077h,001h	; 6056

; ----------------------------------------------------------------------
; DATOS sonido_segundo
;   0x6058..0x608e  (54 bytes)
DATA_sonido_segundo:
	defw 0605ch,06086h	; 6058
	defb 002h	; 605c
	defw 06061h,0606fh	; 605d
	defb 080h,020h,001h,000h,000h,001h,000h,07dh,060h,000h,01ch,000h,001h,00fh	; 6061  . .....}`.....
	defb 080h,021h,001h,000h,000h,001h,000h,07dh,060h,008h,01ch,000h,001h,00fh	; 606f  .!.....}`.....
	defb 03ah,001h,02eh,001h,022h,001h,016h,009h,08fh,088h,060h,0feh,0dch,0bah,098h,076h	; 607d  :...".....`....v
	defb 001h	; 608d

; ----------------------------------------------------------------------
; DATOS sonido_uno_de_la_cuenta
;   0x608e..0x60d1  (67 bytes)
DATA_sonido_uno_de_la_cuenta:
	defw 06092h,060c9h	; 608e
	defb 003h	; 6092
	defw 06099h,060a7h,060b5h	; 6093
	defb 080h,020h,001h,000h,000h,001h,000h,0c3h,060h,005h,01ch,000h,001h,00fh	; 6099  . ......`.....
	defb 080h,021h,001h,000h,000h,001h,000h,0c3h,060h,00ch,01ch,000h,001h,00fh	; 60a7  .!......`.....
	defb 080h,022h,001h,000h,000h,001h,000h,0c6h,060h,000h,01ch,000h,001h,00fh	; 60b5  ."......`.....
	defb 001h,014h,083h,001h,014h,083h,0cbh,060h,0efh,0ffh,0feh,0dch,0cbh,002h	; 60c3  .......`......

; ----------------------------------------------------------------------
; DATOS sonido_jab_1
;   0x60d1..0x60f1  (32 bytes)
DATA_sonido_jab_1:
	defw 060d5h,060ech	; 60d1
	defb 001h	; 60d5
	defw 060d8h	; 60d6
	defb 080h,023h,001h,000h,000h,001h,000h,0e6h,060h,000h,01ch,000h,001h,00fh	; 60d8  .#......`.....
	defb 084h,089h,000h,004h,008h,090h,0eeh,060h,046h,0afh,002h	; 60e6  .......`F..

; ----------------------------------------------------------------------
; DATOS sonido_jab_2
;   0x60f1..0x6111  (32 bytes)
DATA_sonido_jab_2:
	defw 060f5h,0610ch	; 60f1
	defb 001h	; 60f5
	defw 060f8h	; 60f6
	defb 080h,023h,001h,000h,000h,001h,000h,006h,061h,000h,01ch,000h,001h,00fh	; 60f8  .#......a.....
	defb 084h,089h,000h,007h,008h,090h,00eh,061h,037h,0bfh,002h	; 6106  .......a7..

; ----------------------------------------------------------------------
; DATOS sonido_tocado_2
;   0x6111..0x6155  (68 bytes)
DATA_sonido_tocado_2:
	defw 06113h	; 6111
	defb 002h	; 6113
	defw 06118h,06126h	; 6114
	defb 080h,020h,001h,000h,000h,001h,000h,034h,061h,000h,01ch,000h,000h,00eh	; 6118  . .....4a.....
	defb 080h,021h,001h,000h,000h,001h,000h,038h,061h,00ch,01ch,000h,000h,00fh	; 6126  .!.....8a.....
	defb 08bh,03ch,061h,083h,08bh,03ch,061h,091h,001h,001h,082h,00fh,003h,001h,082h,00eh	; 6134  .<a..<a.........
	defb 005h,001h,001h,001h,082h,00eh,003h,001h,005h,001h,082h,00dh,001h,001h,003h,001h	; 6144  ................
	defb 08ch	; 6154

; ----------------------------------------------------------------------
; DATOS sonido_tocado_1
;   0x6155..0x6195  (64 bytes)
DATA_sonido_tocado_1:
	defw 06157h	; 6155
	defb 002h	; 6157
	defw 0615ch,0616ah	; 6158
	defb 080h,020h,001h,000h,000h,001h,000h,078h,061h,000h,01ch,000h,000h,00eh	; 615c  . .....xa.....
	defb 080h,021h,001h,000h,000h,001h,000h,07ch,061h,001h,01ch,000h,000h,00fh	; 616a  .!.....|a.....
	defb 08bh,080h,061h,083h,08bh,080h,061h,091h,001h,001h,082h,00fh,003h,001h,082h,00eh	; 6178  ..a...a.........
	defb 005h,001h,082h,00eh,003h,001h,005h,001h,082h,00dh,001h,001h,08ch	; 6188  .............

; ----------------------------------------------------------------------
; DATOS sonido_publico
;   0x6195..0x6298  (259 bytes)
DATA_sonido_publico:
	defw 06199h,06276h	; 6195
	defb 003h	; 6199
	defw 061a0h,061aeh,061bch	; 619a
	defb 080h,020h,001h,000h,000h,014h,000h,0cah,061h,000h,01ch,000h,000h,00ch	; 61a0  . ......a.....
	defb 080h,021h,001h,000h,000h,014h,000h,0d6h,061h,000h,01ch,000h,000h,00dh	; 61ae  .!......a.....
	defb 080h,023h,002h,000h,000h,001h,000h,049h,062h,000h,01ch,000h,000h,00dh	; 61bc  .#.....Ib.....
	defb 089h,087h,08bh,0e5h,061h,08bh,0ffh,061h,08bh,019h,062h,083h,089h,087h,08bh,019h	; 61ca  ....a..a..b.....
	defb 062h,08bh,0ffh,061h,08bh,033h,062h,08bh,019h,062h,083h,085h,002h,000h,050h,000h	; 61da  b..a.3b..b....P.
	defb 032h,008h,085h,000h,000h,032h,000h,032h,011h,085h,001h,000h,032h,000h,050h,00fh	; 61ea  2....2.2....2.P.
	defb 000h,000h,000h,000h,005h,085h,002h,000h,046h,000h,028h,00ah,085h,000h,000h,028h	; 61fa  ........F.(....(
	defb 000h,028h,010h,085h,001h,000h,028h,000h,046h,00ah,000h,000h,000h,000h,004h,085h	; 620a  .(....(.F.......
	defb 002h,000h,041h,000h,02dh,00fh,085h,000h,000h,02dh,000h,02dh,019h,085h,001h,000h	; 621a  ..A.-....-.-....
	defb 02dh,000h,041h,00ah,000h,000h,000h,000h,002h,085h,002h,000h,037h,000h,023h,008h	; 622a  -.A.........7.#.
	defb 085h,000h,000h,023h,000h,023h,012h,085h,001h,000h,023h,000h,023h,00eh,08ch,085h	; 623a  ...#.#....#.#...
	defb 003h,084h,082h,00ah,089h,087h,000h,014h,000h,00ah,006h,087h,085h,000h,000h,014h	; 624a  ................
	defb 000h,00ah,00ch,000h,00ah,000h,00fh,00ah,088h,08dh,000h,009h,055h,062h,087h,000h	; 625a  ............Ub..
	defb 00fh,000h,014h,00ch,085h,004h,000h,014h,000h,00ah,00ch,083h,07eh,062h,085h,062h	; 626a  ............~b.b
	defb 087h,062h,08bh,062h,0ffh,0feh,0dch,0bah,097h,052h,002h,0bfh,001h,046h,08ah,0dfh	; 627a  .b.b.....R...F..
	defb 001h,0ffh,0eeh,0ddh,0cch,0bbh,0aah,099h,088h,077h,066h,054h,033h,002h	; 628a  .........wfT3.

; ----------------------------------------------------------------------
; DATOS musica_derrota
;   0x6298..0x630a  (114 bytes)
DATA_musica_derrota:
	defw 0629ch,05f40h	; 6298
	defb 003h	; 629c
	defw 062a3h,062b1h,062bfh	; 629d
	defb 080h,020h,003h,000h,000h,001h,000h,0cdh,062h,000h,01ch,000h,001h,00dh	; 62a3  . ......b.....
	defb 080h,021h,003h,000h,000h,001h,000h,0cdh,062h,0f4h,01ch,000h,001h,00ch	; 62b1  .!......b.....
	defb 080h,022h,003h,000h,000h,001h,000h,0f9h,062h,0e8h,01ch,000h,002h,00dh	; 62bf  ."......b.....
	defb 02ch,002h,02eh,002h,02ch,002h,031h,002h,031h,002h,031h,002h,031h,004h,08dh,000h	; 62cd  ,...,.1.1.1.1...
	defb 002h,0cdh,062h,02ch,002h,02eh,002h,02ch,002h,035h,003h,031h,001h,02eh,003h,02ch	; 62dd  ..b,...,.5.1...,
	defb 001h,029h,003h,025h,001h,020h,003h,01dh,001h,019h,004h,083h,000h,006h,025h,008h	; 62ed  .).%. ........%.
	defb 019h,008h,025h,008h,019h,008h,025h,008h,020h,008h,019h,008h,083h	; 62fd  ..%...%. ....

; ----------------------------------------------------------------------
; DATOS sonido_directo_1
;   0x630a..0x632b  (33 bytes)
DATA_sonido_directo_1:
	defw 0630eh,06325h	; 630a
	defb 001h	; 630e
	defw 06311h	; 630f
	defb 080h,023h,001h,000h,000h,001h,000h,01fh,063h,000h,01ch,000h,001h,00fh	; 6311  .#......c.....
	defb 084h,089h,000h,00dh,008h,090h,027h,063h,035h,068h,0bfh,002h	; 631f  ......'c5h..

; ----------------------------------------------------------------------
; DATOS sonido_upper_1
;   0x632b..0x6350  (37 bytes)
DATA_sonido_upper_1:
	defw 0632fh,06349h	; 632b
	defb 001h	; 632f
	defw 06332h	; 6330
	defb 080h,023h,001h,000h,000h,001h,000h,040h,063h,000h,01ch,000h,001h,00fh	; 6332  .#.....@c.....
	defb 084h,089h,087h,000h,01bh,000h,014h,00ah,090h,04bh,063h,033h,045h,068h,0bfh,002h	; 6340  .........Kc3Eh..

; ----------------------------------------------------------------------
; DATOS sonido_directo_2
;   0x6350..0x6371  (33 bytes)
DATA_sonido_directo_2:
	defw 06354h,0636bh	; 6350
	defb 001h	; 6354
	defw 06357h	; 6355
	defb 080h,023h,001h,000h,000h,001h,000h,065h,063h,000h,01ch,000h,001h,00fh	; 6357  .#.....ec.....
	defb 084h,089h,000h,012h,008h,090h,06dh,063h,035h,079h,0bfh,002h	; 6365  ......mc5y..

; ----------------------------------------------------------------------
; DATOS sonido_upper_2
;   0x6371..0x6397  (38 bytes)
DATA_sonido_upper_2:
	defw 06375h,0638fh	; 6371
	defb 001h	; 6375
	defw 06378h	; 6376
	defb 080h,023h,001h,000h,000h,001h,000h,086h,063h,000h,01ch,000h,001h,00fh	; 6378  .#......c.....
	defb 084h,089h,087h,000h,01fh,000h,019h,00ah,090h,091h,063h,034h,056h,079h,0cfh,002h	; 6386  ..........c4Vy..
	defb 0ffh	; 6396

; ======================================================================
; CODIGO 0x6397..0x6cd7  (2368 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LANZAR GOLPES =====
; ----------------------------------------------------------------------
golpes:
	bit 0,(iy+001h)		;6397   ; toca lanzar golpes?
	ret nz			;639b
	call golpe_del_1		;639c
	call golpe_del_2		;639f
	ret			;63a2
golpe_del_1:
	ld de,0e00bh		;63a3   ; los mandos del 1
	ld hl,0e00dh		;63a6   ; los del 1 en el cuadro anterior
	call recien_pulsadas		;63a9   ; lo que se acaba de pulsar
	ld b,a			;63ac
	ld a,(0e034h)		;63ad   ; lo que le queda al golpe del 1
	or a			;63b0   ; ya esta dando uno
	jr nz,cambia_el_1		;63b1
	bit 4,b		;63b3   ; el boton de golpe
	jr z,cambia_el_1		;63b5
	ld a,(0e280h)		;63b7   ; lo que dura
	ld (0e034h),a		;63ba   ; lo que le queda al golpe del 1
cambia_el_1:
	bit 5,b		;63bd   ; el de cambiar
	ret z			;63bf
	ld hl,0e028h		;63c0   ; que golpe tiene el 1
	call siguiente_golpe		;63c3
	ret			;63c6
golpe_del_2:
	ld de,0e00ch		;63c7   ; los del 2
	ld hl,0e00eh		;63ca   ; los del 2 en el cuadro anterior
	call recien_pulsadas		;63cd   ; lo que se acaba de pulsar
	ld b,a			;63d0
	ld a,(0e035h)		;63d1   ; lo que le queda al golpe del 2
	or a			;63d4   ; ya esta dando uno
	jr nz,cambia_el_2		;63d5
	bit 4,b		;63d7   ; el boton de golpe
	jr z,cambia_el_2		;63d9
	ld a,(0e281h)		;63db   ; lo que dura
	ld (0e035h),a		;63de   ; lo que le queda al golpe del 2
cambia_el_2:
	bit 5,b		;63e1   ; el de cambiar
	ret z			;63e3
	ld hl,0e029h		;63e4   ; que golpe tiene el 2
	call siguiente_golpe		;63e7
	ret			;63ea
siguiente_golpe:		; JAB, UPPER, STRAIGHT y otra vez
	ld a,(hl)			;63eb
	inc a			;63ec
	cp 003h		;63ed
	jr c,siguiente_guarda		;63ef
	xor a			;63f1
siguiente_guarda:
	ld (hl),a			;63f2
	ret			;63f3
recien_pulsadas:		; A = las que estaban sueltas en (HL) y ahora no en (DE)
	ld a,(de)			;63f4
	ld c,(hl)			;63f5
	ld (hl),a			;63f6
	cpl			;63f7   ; a cero, pulsada
	and c			;63f8
	ret			;63f9
borra_el_1:		; Lona donde estaba, menos dos casillas de la segunda y la tercera fila
	ld hl,(0e023h)		;63fa   ; donde se pinto el 1
	ld de,0b1fch		;63fd   ; casi vacia
	ld bc,00804h		;6400
	call bloque		;6403
	ret			;6406
borra_el_2:
	ld hl,(0e025h)		;6407   ; donde se pinto el 2
	ld de,0b1fch		;640a   ; casi vacia
	ld bc,00804h		;640d
	call bloque		;6410
	ret			;6413

; ----------------------------------------------------------------------
; ===== EL DIBUJO QUE TOCA =====
; ----------------------------------------------------------------------
postura_1:
	bit 0,(iy+002h)		;6414   ; toca la postura del 1?
	ret nz			;6418
	ld a,(0e05fh)		;6419   ; el 1, tocado
	or a			;641c   ; le han dado: se queda como esta
	ret nz			;641d
	ld a,(0e00bh)		;641e   ; los mandos del 1
	ld hl,0e02ah		;6421   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	call guardia		;6424   ; la guardia, segun la tecla
	ld a,(0e034h)		;6427   ; lo que le queda al golpe del 1
	or a			;642a
	jp z,balancea_1		;642b   ; quieto
	jp dibuja_golpe_1		;642e   ; dando
postura_2:
	bit 0,(iy+003h)		;6431   ; toca la postura del 2?
	ret nz			;6435
	ld a,(0e060h)		;6436   ; el 2, tocado
	or a			;6439   ; le han dado: se queda como esta
	ret nz			;643a
	ld a,(0e00ch)		;643b   ; los del 2
	ld hl,0e02bh		;643e   ; el estado del 2
	call guardia		;6441   ; la guardia, segun la tecla
	ld a,(0e035h)		;6444   ; lo que le queda al golpe del 2
	or a			;6447
	jp z,balancea_2		;6448   ; quieto
	jp dibuja_golpe_2		;644b   ; dando
guardia:		; Bit 7 del estado: 1, arriba; 0, abajo. Sirve para cubrirse y para pegar
	bit 0,a		;644e
	jr nz,guardia_baja		;6450   ; tecla arriba
	set 7,(hl)		;6452
	ret			;6454
guardia_baja:
	bit 1,a		;6455
	ret nz			;6457   ; tecla abajo
	res 7,(hl)		;6458
	ret			;645a

; ----------------------------------------------------------------------
; Suelta: ocho bytes que hacen lo de 0x63F4 y se quedan solo con el boton de golpe. No la llama nadie: no hay call, jp, jr ni palabra que de esta direccion.
; ----------------------------------------------------------------------
golpe_recien_pulsado:
	ld a,(de)			;645b
	ld c,(hl)			;645c
	ld (hl),a			;645d
	cpl			;645e
	and c			;645f   ; a cero, pulsada
	and 010h		;6460   ; el golpe
	ret			;6462
balancea_1:
	ld a,(0e02ah)		;6463   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	bit 7,a		;6466   ; la guardia
	ld a,(0e05bh)		;6468   ; el vaiven del 1
	jr nz,balancea_1_alta		;646b
	ld hl,0e05dh		;646d   ; cuanto dura el vaiven del 1
	ld c,(hl)			;6470
	srl c		;6471   ; media vuelta del vaiven
	cp c			;6473
	jr c,balancea_1_b		;6474
	ld hl,0b21ch		;6476   ; abajo
	jr dibujo_1		;6479
balancea_1_b:
	ld hl,0b23ch		;647b   ; abajo, el otro dibujo
	jr dibujo_1		;647e
balancea_1_alta:
	ld hl,0e05dh		;6480   ; cuanto dura el vaiven del 1
	ld c,(hl)			;6483
	srl c		;6484   ; media vuelta del vaiven
	cp c			;6486
	jr c,balancea_1_alta_b		;6487
	ld hl,0b25ch		;6489   ; arriba
	jr dibujo_1		;648c
balancea_1_alta_b:
	ld hl,0b27ch		;648e   ; arriba, el otro
dibujo_1:
	ld (0e030h),hl		;6491   ; el dibujo del 1
	ret			;6494
balancea_2:
	ld a,(0e02bh)		;6495   ; el estado del 2
	bit 7,a		;6498   ; la guardia
	ld a,(0e05ch)		;649a   ; el vaiven del 2
	jr nz,balancea_2_alta		;649d
	ld hl,0e05eh		;649f   ; cuanto dura el del 2
	ld c,(hl)			;64a2
	srl c		;64a3   ; media vuelta del vaiven
	cp c			;64a5
	jr c,balancea_2_b		;64a6
	ld hl,0b29ch		;64a8   ; abajo
	jr dibujo_2		;64ab
balancea_2_b:
	ld hl,0b2bch		;64ad   ; abajo, el otro dibujo
	jr dibujo_2		;64b0
balancea_2_alta:
	ld hl,0e05eh		;64b2   ; cuanto dura el del 2
	ld c,(hl)			;64b5
	srl c		;64b6   ; media vuelta del vaiven
	cp c			;64b8
	jr c,balancea_2_alta_b		;64b9
	ld hl,0b2dch		;64bb   ; arriba
	jr dibujo_2		;64be
balancea_2_alta_b:
	ld hl,0b2fch		;64c0   ; arriba, el otro
dibujo_2:
	ld (0e032h),hl		;64c3   ; el dibujo del 2

; ----------------------------------------------------------------------
; ===== CARGAR EL DIBUJO DE CADA GOLPE =====
; Veinte casos escritos uno a uno: dos boxeadores, guardia alta o baja, y JAB, UPPER o STRAIGHT; los dos ultimos, en dos tiempos. Los dibujos van a los
; caracteres 0xC0-0xDF del 1 o 0xE0-0xFF del 2; el JAB solo trae medio cuerpo, 12 caracteres: las piernas son las de estar quieto.
; ----------------------------------------------------------------------
dibuja_golpe_1:
	ld a,(0e02ah)		;64c6   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld b,a			;64c9
	ld a,(0e028h)		;64ca   ; que golpe tiene el 1
	or a			;64cd   ; JAB
	jp z,jab_1		;64ce
	dec a			;64d1   ; UPPER; si no, STRAIGHT
	jp z,upper_1		;64d2
	ld a,(0e280h)		;64d5   ; lo que dura un golpe del 1
	ld c,a			;64d8
	ld a,(0e034h)		;64d9   ; lo que le queda al golpe del 1
	cp c			;64dc   ; el primer cuadro
	jr z,directo_1		;64dd
	srl c		;64df   ; y la mitad
	cp c			;64e1
	ret nz			;64e2
	bit 7,b		;64e3   ; la guardia
	jr z,directo_1_bajo_llega		;64e5
directo_1_alto_llega:
	set 3,(iy+00ah)		;64e7   ; el 1, a medio cambiar
	call borra_el_1		;64eb   ; mientras tanto, lona
	ld hl,00e00h		;64ee   ; los caracteres 0xC0 en adelante
	ld de,08734h		;64f1   ; STRAIGHT del 1, arriba, al llegar
	ld bc,000c0h		;64f4   ; 24 caracteres
	call a_la_vram		;64f7
	ld hl,02e00h		;64fa   ; sus colores
	ld de,0a6f4h		;64fd
	call a_la_vram		;6500
	ld hl,0b33ch		;6503
	ld (0e030h),hl		;6506   ; el dibujo del 1
	res 3,(iy+00ah)		;6509   ; quita: el 1, a medio cambiar
	ret			;650d
directo_1_bajo_llega:
	set 3,(iy+00ah)		;650e   ; el 1, a medio cambiar
	call borra_el_1		;6512   ; mientras tanto, lona
	ld hl,00e00h		;6515   ; los caracteres 0xC0 en adelante
	ld de,082f4h		;6518   ; STRAIGHT del 1, abajo, al llegar
	ld bc,000c0h		;651b   ; 24 caracteres
	call a_la_vram		;651e
	ld hl,02e00h		;6521   ; sus colores
	ld de,0a2b4h		;6524
	call a_la_vram		;6527
	ld hl,0b33ch		;652a
	ld (0e030h),hl		;652d   ; el dibujo del 1
	res 3,(iy+00ah)		;6530   ; quita: el 1, a medio cambiar
	ret			;6534
directo_1:
	bit 7,b		;6535   ; la guardia
	jr z,directo_1_bajo_sale		;6537
directo_1_alto_sale:
	set 3,(iy+00ah)		;6539   ; el 1, a medio cambiar
	call borra_el_1		;653d   ; mientras tanto, lona
	ld hl,00e00h		;6540   ; los caracteres 0xC0 en adelante
	ld de,08634h		;6543   ; STRAIGHT del 1, arriba, al salir
	ld bc,00100h		;6546   ; 32 caracteres
	call a_la_vram		;6549
	ld hl,02e00h		;654c   ; sus colores
	ld de,0a5f4h		;654f
	call a_la_vram		;6552
	ld hl,0b31ch		;6555
	ld (0e030h),hl		;6558   ; el dibujo del 1
	res 3,(iy+00ah)		;655b   ; quita: el 1, a medio cambiar
	ret			;655f
directo_1_bajo_sale:
	set 3,(iy+00ah)		;6560   ; el 1, a medio cambiar
	call borra_el_1		;6564   ; mientras tanto, lona
	ld hl,00e00h		;6567   ; los caracteres 0xC0 en adelante
	ld de,081f4h		;656a   ; STRAIGHT del 1, abajo, al salir
	ld bc,00100h		;656d   ; 32 caracteres
	call a_la_vram		;6570
	ld hl,02e00h		;6573   ; sus colores
	ld de,0a1b4h		;6576
	call a_la_vram		;6579
	ld hl,0b31ch		;657c
	ld (0e030h),hl		;657f   ; el dibujo del 1
	res 3,(iy+00ah)		;6582   ; quita: el 1, a medio cambiar
	ret			;6586
jab_1:
	ld a,(0e280h)		;6587   ; lo que dura un golpe del 1
	ld c,a			;658a
	ld a,(0e034h)		;658b   ; lo que le queda al golpe del 1
	cp c			;658e   ; solo al salir
	ret nz			;658f
	bit 7,b		;6590   ; la guardia
	jr z,jab_1_bajo		;6592
jab_1_alto:
	set 3,(iy+00ah)		;6594   ; el 1, a medio cambiar
	call borra_el_1		;6598   ; mientras tanto, lona
	ld hl,00e00h		;659b   ; los caracteres 0xC0 en adelante
	ld de,083b4h		;659e   ; JAB del 1, arriba
	ld bc,00060h		;65a1   ; 12 caracteres
	call a_la_vram		;65a4
	ld hl,02e00h		;65a7   ; sus colores
	ld de,0a374h		;65aa
	call a_la_vram		;65ad
	ld hl,0b35ch		;65b0
	ld (0e030h),hl		;65b3   ; el dibujo del 1
	res 3,(iy+00ah)		;65b6   ; quita: el 1, a medio cambiar
	ret			;65ba
jab_1_bajo:
	set 3,(iy+00ah)		;65bb   ; el 1, a medio cambiar
	call borra_el_1		;65bf   ; mientras tanto, lona
	ld hl,00e00h		;65c2   ; los caracteres 0xC0 en adelante
	ld de,07fd4h		;65c5   ; JAB del 1, abajo
	ld bc,00060h		;65c8   ; 12 caracteres
	call a_la_vram		;65cb
	ld hl,02e00h		;65ce   ; sus colores
	ld de,09f94h		;65d1
	call a_la_vram		;65d4
	ld hl,0b35ch		;65d7
	ld (0e030h),hl		;65da   ; el dibujo del 1
	res 3,(iy+00ah)		;65dd   ; quita: el 1, a medio cambiar
	ret			;65e1
upper_1:
	ld a,(0e280h)		;65e2   ; lo que dura un golpe del 1
	ld c,a			;65e5
	ld a,(0e034h)		;65e6   ; lo que le queda al golpe del 1
	cp c			;65e9   ; el primer cuadro
	jr z,upper_1_sale		;65ea
	srl c		;65ec   ; y la mitad
	cp c			;65ee
	ret nz			;65ef
	bit 7,b		;65f0   ; la guardia
	jr z,upper_1_bajo_llega		;65f2
upper_1_alto_llega:
	set 3,(iy+00ah)		;65f4   ; el 1, a medio cambiar
	call borra_el_1		;65f8   ; mientras tanto, lona
	ld hl,00e00h		;65fb   ; los caracteres 0xC0 en adelante
	ld de,08574h		;65fe   ; UPPER del 1, arriba, al llegar
	ld bc,000c0h		;6601   ; 24 caracteres
	call a_la_vram		;6604
	ld hl,02e00h		;6607   ; sus colores
	ld de,0a534h		;660a
	call a_la_vram		;660d
	ld hl,0b33ch		;6610
	ld (0e030h),hl		;6613   ; el dibujo del 1
	res 3,(iy+00ah)		;6616   ; quita: el 1, a medio cambiar
	ret			;661a
upper_1_bajo_llega:
	set 3,(iy+00ah)		;661b   ; el 1, a medio cambiar
	call borra_el_1		;661f   ; mientras tanto, lona
	ld hl,00e00h		;6622   ; los caracteres 0xC0 en adelante
	ld de,08134h		;6625   ; UPPER del 1, abajo, al llegar
	ld bc,000c0h		;6628   ; 24 caracteres
	call a_la_vram		;662b
	ld hl,02e00h		;662e   ; sus colores
	ld de,0a0f4h		;6631
	call a_la_vram		;6634
	ld hl,0b33ch		;6637
	ld (0e030h),hl		;663a   ; el dibujo del 1
	res 3,(iy+00ah)		;663d   ; quita: el 1, a medio cambiar
	ret			;6641
upper_1_sale:
	bit 7,b		;6642   ; la guardia
	jr z,upper_1_bajo_sale		;6644
upper_1_alto_sale:
	set 3,(iy+00ah)		;6646   ; el 1, a medio cambiar
	call borra_el_1		;664a   ; mientras tanto, lona
	ld hl,00e00h		;664d   ; los caracteres 0xC0 en adelante
	ld de,08474h		;6650   ; UPPER del 1, arriba, al salir
	ld bc,00100h		;6653   ; 32 caracteres
	call a_la_vram		;6656
	ld hl,02e00h		;6659   ; sus colores
	ld de,0a434h		;665c
	call a_la_vram		;665f
	ld hl,0b31ch		;6662
	ld (0e030h),hl		;6665   ; el dibujo del 1
	res 3,(iy+00ah)		;6668   ; quita: el 1, a medio cambiar
	ret			;666c
upper_1_bajo_sale:
	set 3,(iy+00ah)		;666d   ; el 1, a medio cambiar
	call borra_el_1		;6671   ; mientras tanto, lona
	ld hl,00e00h		;6674   ; los caracteres 0xC0 en adelante
	ld de,08034h		;6677   ; UPPER del 1, abajo, al salir
	ld bc,00100h		;667a   ; 32 caracteres
	call a_la_vram		;667d
	ld hl,02e00h		;6680   ; sus colores
	ld de,09ff4h		;6683
	call a_la_vram		;6686
	ld hl,0b31ch		;6689
	ld (0e030h),hl		;668c   ; el dibujo del 1
	res 3,(iy+00ah)		;668f   ; quita: el 1, a medio cambiar
	ret			;6693
dibuja_golpe_2:
	ld a,(0e02bh)		;6694   ; el estado del 2
	ld b,a			;6697
	ld a,(0e029h)		;6698   ; que golpe tiene el 2
	or a			;669b
	jp z,jab_2		;669c   ; JAB
	dec a			;669f
	jp z,upper_2		;66a0   ; UPPER; si no, STRAIGHT
	ld a,(0e281h)		;66a3   ; lo que dura un golpe del 2
	ld c,a			;66a6
	ld a,(0e035h)		;66a7   ; lo que le queda al golpe del 2
	cp c			;66aa   ; el primer cuadro
	jr z,directo_2		;66ab
	srl c		;66ad   ; y la mitad
	cp c			;66af
	ret nz			;66b0
	bit 7,b		;66b1   ; la guardia
	jr z,directo_2_bajo_llega		;66b3
directo_2_alto_llega:
	set 4,(iy+00ah)		;66b5   ; el 2, a medio cambiar
	call borra_el_2		;66b9   ; mientras tanto, lona
	ld hl,00f00h		;66bc   ; los caracteres 0xE0 en adelante
	ld de,08ef4h		;66bf   ; STRAIGHT del 2, arriba, al llegar
	ld bc,000c0h		;66c2   ; 24 caracteres
	call a_la_vram		;66c5
	ld hl,02f00h		;66c8   ; sus colores
	ld de,0afb4h		;66cb
	call a_la_vram		;66ce
	ld hl,0b39ch		;66d1
	ld (0e032h),hl		;66d4   ; el dibujo del 2
	res 4,(iy+00ah)		;66d7   ; quita: el 2, a medio cambiar
	ret			;66db
directo_2_bajo_llega:
	set 4,(iy+00ah)		;66dc   ; el 2, a medio cambiar
	call borra_el_2		;66e0   ; mientras tanto, lona
	ld hl,00f00h		;66e3   ; los caracteres 0xE0 en adelante
	ld de,08b14h		;66e6   ; STRAIGHT del 2, abajo, al llegar
	ld bc,000c0h		;66e9   ; 24 caracteres
	call a_la_vram		;66ec
	ld hl,02f00h		;66ef   ; sus colores
	ld de,0abd4h		;66f2
	call a_la_vram		;66f5
	ld hl,0b39ch		;66f8
	ld (0e032h),hl		;66fb   ; el dibujo del 2
	res 4,(iy+00ah)		;66fe   ; quita: el 2, a medio cambiar
	ret			;6702
directo_2:
	bit 7,b		;6703   ; la guardia
	jr z,directo_2_bajo_sale		;6705
directo_2_alto_sale:
	set 4,(iy+00ah)		;6707   ; el 2, a medio cambiar
	call borra_el_2		;670b   ; mientras tanto, lona
	ld hl,00f00h		;670e   ; los caracteres 0xE0 en adelante
	ld de,08df4h		;6711   ; STRAIGHT del 2, arriba, al salir
	ld bc,00100h		;6714   ; 32 caracteres
	call a_la_vram		;6717
	ld hl,02f00h		;671a   ; sus colores
	ld de,0aeb4h		;671d
	call a_la_vram		;6720
	ld hl,0b37ch		;6723
	ld (0e032h),hl		;6726   ; el dibujo del 2
	res 4,(iy+00ah)		;6729   ; quita: el 2, a medio cambiar
	ret			;672d
directo_2_bajo_sale:
	set 4,(iy+00ah)		;672e   ; el 2, a medio cambiar
	call borra_el_2		;6732   ; mientras tanto, lona
	ld hl,00f00h		;6735   ; los caracteres 0xE0 en adelante
	ld de,08a14h		;6738   ; STRAIGHT del 2, abajo, al salir
	ld bc,00100h		;673b   ; 32 caracteres
	call a_la_vram		;673e
	ld hl,02f00h		;6741   ; sus colores
	ld de,0aad4h		;6744
	call a_la_vram		;6747
	ld hl,0b37ch		;674a
	ld (0e032h),hl		;674d   ; el dibujo del 2
	res 4,(iy+00ah)		;6750   ; quita: el 2, a medio cambiar
	ret			;6754
jab_2:
	ld a,(0e281h)		;6755   ; lo que dura un golpe del 2
	ld c,a			;6758
	ld a,(0e035h)		;6759   ; lo que le queda al golpe del 2
	cp c			;675c   ; solo al salir
	ret nz			;675d
	bit 7,b		;675e   ; la guardia
	jr z,jab_2_bajo		;6760
jab_2_alto:
	set 4,(iy+00ah)		;6762   ; el 2, a medio cambiar
	call borra_el_2		;6766   ; mientras tanto, lona
	ld hl,00f00h		;6769   ; los caracteres 0xE0 en adelante
	ld de,08bd4h		;676c   ; JAB del 2, arriba
	ld bc,00060h		;676f   ; 12 caracteres
	call a_la_vram		;6772
	ld hl,02f00h		;6775   ; sus colores
	ld de,0ac94h		;6778
	call a_la_vram		;677b
	ld hl,0b3bch		;677e
	ld (0e032h),hl		;6781   ; el dibujo del 2
	res 4,(iy+00ah)		;6784   ; quita: el 2, a medio cambiar
	ret			;6788
jab_2_bajo:
	set 4,(iy+00ah)		;6789   ; el 2, a medio cambiar
	call borra_el_2		;678d   ; mientras tanto, lona
	ld hl,00f00h		;6790   ; los caracteres 0xE0 en adelante
	ld de,087f4h		;6793   ; JAB del 2, abajo
	ld bc,00060h		;6796   ; 12 caracteres
	call a_la_vram		;6799
	ld hl,02f00h		;679c   ; sus colores
	ld de,0a8b4h		;679f
	call a_la_vram		;67a2
	ld hl,0b3bch		;67a5
	ld (0e032h),hl		;67a8   ; el dibujo del 2
	res 4,(iy+00ah)		;67ab   ; quita: el 2, a medio cambiar
	ret			;67af
upper_2:
	ld a,(0e281h)		;67b0   ; lo que dura un golpe del 2
	ld c,a			;67b3
	ld a,(0e035h)		;67b4   ; lo que le queda al golpe del 2
	cp c			;67b7   ; el primer cuadro
	jr z,upper_2_sale		;67b8
	srl c		;67ba   ; y la mitad
	cp c			;67bc
	ret nz			;67bd
	bit 7,b		;67be   ; la guardia
	jr z,upper_2_bajo_llega		;67c0
upper_2_alto_llega:
	set 4,(iy+00ah)		;67c2   ; el 2, a medio cambiar
	call borra_el_2		;67c6   ; mientras tanto, lona
	ld hl,00f00h		;67c9   ; los caracteres 0xE0 en adelante
	ld de,08d34h		;67cc   ; UPPER del 2, arriba, al llegar
	ld bc,000c0h		;67cf   ; 24 caracteres
	call a_la_vram		;67d2
	ld hl,02f00h		;67d5   ; sus colores
	ld de,0adf4h		;67d8
	call a_la_vram		;67db
	ld hl,0b39ch		;67de
	ld (0e032h),hl		;67e1   ; el dibujo del 2
	res 4,(iy+00ah)		;67e4   ; quita: el 2, a medio cambiar
	ret			;67e8
upper_2_bajo_llega:
	set 4,(iy+00ah)		;67e9   ; el 2, a medio cambiar
	call borra_el_2		;67ed   ; mientras tanto, lona
	ld hl,00f00h		;67f0   ; los caracteres 0xE0 en adelante
	ld de,08954h		;67f3   ; UPPER del 2, abajo, al llegar
	ld bc,000c0h		;67f6   ; 24 caracteres
	call a_la_vram		;67f9
	ld hl,02f00h		;67fc   ; sus colores
	ld de,0aa14h		;67ff
	call a_la_vram		;6802
	ld hl,0b39ch		;6805
	ld (0e032h),hl		;6808   ; el dibujo del 2
	res 4,(iy+00ah)		;680b   ; quita: el 2, a medio cambiar
	ret			;680f
upper_2_sale:
	bit 7,b		;6810   ; la guardia
	jr z,upper_2_bajo_sale		;6812
upper_2_alto_sale:
	set 4,(iy+00ah)		;6814   ; el 2, a medio cambiar
	call borra_el_2		;6818   ; mientras tanto, lona
	ld hl,00f00h		;681b   ; los caracteres 0xE0 en adelante
	ld de,08c34h		;681e   ; UPPER del 2, arriba, al salir
	ld bc,00100h		;6821   ; 32 caracteres
	call a_la_vram		;6824
	ld hl,02f00h		;6827   ; sus colores
	ld de,0acf4h		;682a
	call a_la_vram		;682d
	ld hl,0b37ch		;6830
	ld (0e032h),hl		;6833   ; el dibujo del 2
	res 4,(iy+00ah)		;6836   ; quita: el 2, a medio cambiar
	ret			;683a
upper_2_bajo_sale:
	set 4,(iy+00ah)		;683b   ; el 2, a medio cambiar
	call borra_el_2		;683f   ; mientras tanto, lona
	ld hl,00f00h		;6842   ; los caracteres 0xE0 en adelante
	ld de,08854h		;6845   ; UPPER del 2, abajo, al salir
	ld bc,00100h		;6848   ; 32 caracteres
	call a_la_vram		;684b
	ld hl,02f00h		;684e   ; sus colores
	ld de,0a914h		;6851
	call a_la_vram		;6854
	ld hl,0b37ch		;6857
	ld (0e032h),hl		;685a   ; el dibujo del 2
	res 4,(iy+00ah)		;685d   ; quita: el 2, a medio cambiar
	ret			;6861

; ----------------------------------------------------------------------
; ===== QUIEN DA A QUIEN =====
; El golpe llega a la mitad de lo que dura, si estan a tiro. Si el otro no esta pegando y tiene la guardia a la misma altura, lo para. Si llega: quita energia y
; aguante, empuja ocho puntos, corta lo que estuviera haciendo y lo deja 30 cuadros tocado.
; ----------------------------------------------------------------------
mira_golpes:
	bit 0,(iy+005h)		;6862   ; toca mirar si dan?
	ret nz			;6866
	ld hl,0e036h		;6867   ; las distancias
	bit 7,(hl)		;686a   ; a tiro de STRAIGHT solo
	jp z,media_distancia		;686c
	bit 6,(hl)		;686f   ; lejos
	jp nz,golpes_al_aire		;6871
	call pega_el_1		;6874   ; el del 1
	jp pega_el_2		;6877   ; y el del 2
media_distancia:
	ld a,(0e028h)		;687a   ; que golpe tiene el 1
	cp 002h		;687d
	ld hl,media_distancia_2		;687f   ; la vuelta, a mano
	push hl			;6882
	jp z,pega_el_1		;6883   ; el STRAIGHT llega
	ld hl,0e034h		;6886   ; los otros se quedan cortos
	ld de,0e00fh		;6889   ; la energia del 1
	ld bc,0e028h		;688c   ; que golpe tiene el 1
	jr cansa_fallar		;688f   ; al trozo comun de fallar
media_distancia_2:
	ld a,(0e029h)		;6891   ; que golpe tiene el 2
	cp 002h		;6894
	jp z,pega_el_2		;6896   ; el STRAIGHT llega
	jr golpe_al_aire_2		;6899
golpes_al_aire:
	ld hl,0e034h		;689b   ; lo que le queda al golpe del 1
	ld de,0e00fh		;689e   ; la energia del 1
	ld bc,0e028h		;68a1   ; que golpe tiene el 1
	call cansa_fallar		;68a4
golpe_al_aire_2:
	ld hl,0e035h		;68a7   ; lo que le queda al golpe del 2
	ld de,0e010h		;68aa   ; la energia del 2
	ld bc,0e029h		;68ad   ; que golpe tiene el 2
cansa_fallar:		; Al acabar un golpe que no ha llegado: 2 de energia el JAB, 4 los otros
	ld a,(hl)			;68b0   ; el ultimo cuadro
	cp 001h		;68b1
	ret nz			;68b3
	ld a,(bc)			;68b4
	or a			;68b5
	ex de,hl			;68b6
	ld a,(hl)			;68b7
	jr z,cansa_dos		;68b8
	sub 002h		;68ba   ; uno largo
cansa_dos:
	sub 002h		;68bc
	cp 008h		;68be   ; nunca por debajo de 8
	jr nc,cansa_guarda		;68c0
	ld a,008h		;68c2
cansa_guarda:
	ld (hl),a			;68c4
	ret			;68c5
pega_el_1:
	ld a,(0e280h)		;68c6   ; lo que dura un golpe del 1
	srl a		;68c9   ; la mitad
	ld c,a			;68cb
	ld a,(0e034h)		;68cc   ; lo que le queda al golpe del 1
	cp c			;68cf   ; no es el momento
	ret nz			;68d0
	ld a,(0e035h)		;68d1   ; lo que le queda al golpe del 2
	or a			;68d4   ; si el 2 esta pegando, no se cubre
	jr z,pega_1_cubierto		;68d5
	jr acierta_el_1		;68d7
pega_1_cubierto:
	call misma_altura		;68d9
	ret z			;68dc   ; la misma altura: parado
acierta_el_1:
	ld a,(0e028h)		;68dd   ; que golpe tiene el 1
	or a			;68e0
	ld hl,0e293h		;68e1   ; aguante que quita el JAB
	ld de,0e290h		;68e4   ; y energia
	jr z,cobra_el_2		;68e7
	dec a			;68e9
	ld hl,0e294h		;68ea   ; lo mismo del UPPER
	ld de,0e291h		;68ed   ; energia que quita el UPPER del 1
	jr z,cobra_el_2		;68f0
	ld hl,0e295h		;68f2   ; lo mismo del STRAIGHT
	ld de,0e292h		;68f5   ; energia que quita el STRAIGHT del 1
cobra_el_2:
	ld a,(0e00fh)		;68f8   ; la energia del 1
	sub 002h		;68fb   ; pegar tambien cansa: 2
	cp 008h		;68fd
	jp p,cobra_2_aguante		;68ff   ; nunca por debajo de 8
	ld a,008h		;6902
cobra_2_aguante:
	ld (0e00fh),a		;6904   ; la energia del 1
	ld a,(0e040h)		;6907   ; el aguante del 2
	sub (hl)			;690a   ; menos aguante
	ld (0e040h),a		;690b   ; el aguante del 2
	ex de,hl			;690e
	ld a,(0e010h)		;690f   ; la energia del 2
	sub (hl)			;6912   ; menos energia
	ld (0e010h),a		;6913   ; la energia del 2
	cp 008h		;6916
	jp p,cobra_2_empuja		;6918   ; nunca por debajo de 8
	ld a,008h		;691b
cobra_2_empuja:
	ld (0e010h),a		;691d   ; la energia del 2
	ld hl,0e022h		;6920   ; x del 2
	ld c,004h		;6923   ; ocho puntos a la derecha
	call empuja		;6925
	ld a,01eh		;6928   ; 30 cuadros tocado
	ld (0e060h),a		;692a   ; el 2, tocado
	call encaja_el_2		;692d   ; la cara de encajar
	jp cae_el_segundo		;6930   ; cae?
pega_el_2:
	ld a,(0e281h)		;6933   ; lo que dura un golpe del 2
	srl a		;6936   ; la mitad
	ld c,a			;6938
	ld a,(0e035h)		;6939   ; lo que le queda al golpe del 2
	cp c			;693c   ; no es el momento
	ret nz			;693d
	ld a,(0e034h)		;693e   ; lo que le queda al golpe del 1
	or a			;6941   ; si el 1 esta pegando, no se cubre
	jr z,pega_2_cubierto		;6942
	jr acierta_el_2		;6944
pega_2_cubierto:
	call misma_altura		;6946
	ret z			;6949   ; la misma altura: parado
acierta_el_2:
	ld a,(0e029h)		;694a   ; que golpe tiene el 2
	or a			;694d
	ld hl,0e28dh		;694e   ; aguante que quita el JAB
	ld de,0e28ah		;6951   ; y energia
	jr z,cobra_el_1		;6954
	dec a			;6956
	ld hl,0e28eh		;6957   ; lo mismo del UPPER
	ld de,0e28bh		;695a   ; energia que quita el UPPER del 2
	jr z,cobra_el_1		;695d
	ld hl,0e28fh		;695f   ; lo mismo del STRAIGHT
	ld de,0e28ch		;6962   ; energia que quita el STRAIGHT del 2
cobra_el_1:
	ld a,(0e010h)		;6965   ; la energia del 2
	sub 002h		;6968   ; pegar tambien cansa: 2
	cp 008h		;696a
	jp p,cobra_1_aguante		;696c   ; nunca por debajo de 8
	ld a,008h		;696f
cobra_1_aguante:
	ld (0e010h),a		;6971   ; la energia del 2
	ld a,(0e03fh)		;6974   ; el aguante del 1
	sub (hl)			;6977   ; menos aguante
	ld (0e03fh),a		;6978   ; el aguante del 1
	ex de,hl			;697b
	ld a,(0e00fh)		;697c   ; la energia del 1
	sub (hl)			;697f   ; menos energia
	ld (0e00fh),a		;6980   ; la energia del 1
	cp 008h		;6983
	jp p,cobra_1_empuja		;6985   ; nunca por debajo de 8
	ld a,008h		;6988
cobra_1_empuja:
	ld (0e00fh),a		;698a   ; la energia del 1
	ld hl,0e021h		;698d   ; x del 1
	ld c,0fch		;6990   ; ocho puntos a la izquierda
	call empuja		;6992
	ld a,01eh		;6995   ; 30 cuadros tocado
	ld (0e05fh),a		;6997   ; el 1, tocado
	call encaja_el_1		;699a   ; la cara de encajar
	ld hl,0e056h		;699d   ; las caidas del 1 en el asalto
	exx			;69a0
	ld hl,0e03fh		;69a1   ; el aguante del 1
	ld bc,0e00fh		;69a4   ; la energia del 1
	ld de,0e02ah		;69a7   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	jp mira_si_cae		;69aa
cae_el_segundo:
	ld hl,0e057h		;69ad   ; las caidas del 2
	exx			;69b0
	ld hl,0e040h		;69b1   ; el aguante del 2
	ld bc,0e010h		;69b4   ; la energia del 2
	ld de,0e02bh		;69b7   ; el estado del 2
mira_si_cae:		; Con menos de 40 de energia y el aguante a cero, al suelo
	bit 7,(hl)		;69ba   ; el aguante no baja de cero
	jr z,mira_si_cae_2		;69bc
	ld (hl),000h		;69be
mira_si_cae_2:
	ld a,(bc)			;69c0
	cp 028h		;69c1   ; con 40 o mas no se cae nadie
	ret nc			;69c3
	xor a			;69c4
	or (hl)			;69c5
	ret nz			;69c6   ; le queda aguante
	ex de,hl			;69c7
	set 0,(hl)		;69c8   ; en el suelo
	exx			;69ca
	inc (hl)			;69cb   ; una caida mas en este asalto
	set 1,(iy+011h)		;69cc   ; empieza la cuenta
	ret			;69d0
misma_altura:		; Z si las dos guardias estan a la misma altura
	ld a,(0e02ah)		;69d1   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld hl,0e02bh		;69d4   ; el estado del 2
	xor (hl)			;69d7
	and 080h		;69d8
	ret			;69da
empuja:		; Mueve (HL) tanto como C, entre los dos rincones
	ld a,(hl)			;69db
	add a,c			;69dc
	cp 014h		;69dd   ; el de la izquierda
	jr nc,empuja_derecha		;69df
	ld a,012h		;69e1   ; (dos puntos mas alla del 0x14 de siempre)
	jr empuja_guarda		;69e3
empuja_derecha:
	cp 062h		;69e5   ; el de la derecha
	jr c,empuja_guarda		;69e7
	ld a,062h		;69e9
empuja_guarda:
	ld (hl),a			;69eb
	ret			;69ec
encaja_el_1:
	ld hl,00e00h		;69ed
	ld de,08fb4h		;69f0   ; el dibujo de encajar
	ld bc,00100h		;69f3
	call a_la_vram		;69f6
	ld hl,02e00h		;69f9
	ld de,0a7b4h		;69fc   ; sus colores
	call a_la_vram		;69ff
	ld hl,0b31ch		;6a02
	ld (0e030h),hl		;6a05   ; el dibujo del 1
	ld hl,0e034h		;6a08   ; y se le corta el golpe
	ld (hl),000h		;6a0b
	ret			;6a0d
encaja_el_2:
	ld hl,00f00h		;6a0e
	ld de,090b4h		;6a11   ; el dibujo de encajar
	ld bc,00100h		;6a14
	call a_la_vram		;6a17
	ld hl,02f00h		;6a1a
	ld de,0b074h		;6a1d   ; sus colores
	call a_la_vram		;6a20
	ld hl,0b37ch		;6a23
	ld (0e032h),hl		;6a26   ; el dibujo del 2
	ld hl,0e035h		;6a29   ; y se le corta el golpe
	ld (hl),000h		;6a2c
	ret			;6a2e

; ----------------------------------------------------------------------
; ===== TECLADO Y MANDOS =====
; El 1: flechas, espacio (golpe) y GRAPH (cambiar de golpe), o el mando del puerto 1. El 2: E, X, S, F, TAB y CTRL, o el mando del puerto 2.
; ----------------------------------------------------------------------
lee_mandos:
	bit 0,(iy+000h)		;6a2f   ; toca los mandos?
	ret nz			;6a33
	ld a,(0e002h)		;6a34   ; nadie escribe en 0xE002: siempre cero
	or a			;6a37
	call nz,freno		;6a38
	bit 1,(iy+000h)		;6a3b   ; el 1 esta dando o tocado
	call z,lee_el_1		;6a3f
	bit 2,(iy+000h)		;6a42   ; el 2 esta dando o tocado
	call z,lee_el_2		;6a46
	ld a,(0e02ah)		;6a49   ; el estado del 1: bit 0 en el suelo, 1 fuera de combate, 7 guardia alta
	ld hl,0e02bh		;6a4c   ; el estado del 2
	or (hl)			;6a4f
	and 001h		;6a50   ; si hay uno en el suelo...
	ret z			;6a52
	ld a,0bfh		;6a53   ; ...todo suelto menos el boton de cambiar. No se ha visto ejecutar: con alguien en el suelo 0x4483 ya ha apagado esta rutina
	or b			;6a55
	ld (0e00bh),a		;6a56   ; los mandos del 1
	ld a,0bfh		;6a59
	or c			;6a5b
	ld (0e00ch),a		;6a5c   ; los del 2
	ret			;6a5f
lee_el_1:
	push bc			;6a60
	push de			;6a61
	ld b,0ffh		;6a62   ; nada pulsado
	ld a,008h		;6a64   ; fila 8: flechas y espacio
	call 00141h		;6a66   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 5,a		;6a69   ; arriba
	jr nz,lee_1_abajo		;6a6b
	res 0,b		;6a6d
lee_1_abajo:
	bit 6,a		;6a6f   ; abajo
	jr nz,lee_1_derecha		;6a71
	res 1,b		;6a73
lee_1_derecha:
	bit 7,a		;6a75   ; derecha
	jr nz,lee_1_izquierda		;6a77
	res 3,b		;6a79
lee_1_izquierda:
	bit 4,a		;6a7b   ; izquierda
	jr nz,lee_1_golpe		;6a7d
	res 2,b		;6a7f
lee_1_golpe:
	bit 0,a		;6a81   ; espacio: golpe
	jr nz,lee_1_cambio		;6a83
	res 4,b		;6a85
lee_1_cambio:
	ld a,006h		;6a87   ; fila 6
	call 00141h		;6a89   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 2,a		;6a8c   ; GRAPH: cambiar de golpe
	jr nz,lee_1_mando		;6a8e
	res 5,b		;6a90
lee_1_mando:
	call mando_1		;6a92   ; el mando da los mismos bits
	or 0c0h		;6a95
	and b			;6a97   ; vale cualquiera de los dos
	ld (0e00bh),a		;6a98   ; los mandos del 1
	pop de			;6a9b
	pop bc			;6a9c
	ret			;6a9d
lee_el_2:
	push bc			;6a9e
	push de			;6a9f
	ld b,0ffh		;6aa0   ; nada pulsado
	ld a,003h		;6aa2   ; fila 3
	call 00141h		;6aa4   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 2,a		;6aa7   ; E: arriba
	jr nz,lee_2_derecha		;6aa9
	res 0,b		;6aab
lee_2_derecha:
	bit 3,a		;6aad   ; F: derecha
	jr nz,lee_2_abajo		;6aaf
	res 3,b		;6ab1
lee_2_abajo:
	ld a,005h		;6ab3   ; fila 5
	call 00141h		;6ab5   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 5,a		;6ab8   ; X: abajo
	jr nz,lee_2_izquierda		;6aba
	res 1,b		;6abc
lee_2_izquierda:
	bit 0,a		;6abe   ; S: izquierda
	jr nz,lee_2_golpe		;6ac0
	res 2,b		;6ac2
lee_2_golpe:
	ld a,007h		;6ac4   ; fila 7
	call 00141h		;6ac6   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 3,a		;6ac9   ; TAB: golpe
	jr nz,lee_2_cambio		;6acb
	res 4,b		;6acd
lee_2_cambio:
	ld a,006h		;6acf   ; fila 6
	call 00141h		;6ad1   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;6ad4   ; CTRL: cambiar de golpe
	jr nz,lee_2_mando		;6ad6
	res 5,b		;6ad8
lee_2_mando:
	call mando_2		;6ada
	or 0c0h		;6add   ; vale cualquiera de los dos
	and b			;6adf
	ld (0e00ch),a		;6ae0   ; los del 2
	pop de			;6ae3
	pop bc			;6ae4
	ret			;6ae5
mando_2:
	ld a,00fh		;6ae6
	ld e,0cfh		;6ae8   ; bit 6: el puerto 2
	call 00093h		;6aea   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;6aed   ; lo que hay en el puerto
	call 00096h		;6aef   ; BIOS RDPSG - Reads value from PSG-register
	ret			;6af2
mando_1:
	ld a,00fh		;6af3
	ld e,08fh		;6af5   ; el puerto 1
	call 00093h		;6af7   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;6afa   ; lo que hay en el puerto
	call 00096h		;6afc   ; BIOS RDPSG - Reads value from PSG-register
	ret			;6aff

; ----------------------------------------------------------------------
; Espera a que 0xE002 valga cero, sin hacer nada mas. Como nadie la escribe, no se entra nunca: parece un freno para probar el juego (suposicion).
; ----------------------------------------------------------------------
freno:
	ld a,(0e002h)		;6b00   ; el freno
	or a			;6b03
	jr nz,freno		;6b04
	ret			;6b06

; ----------------------------------------------------------------------
; ===== EL TITULO Y EL MENU DE NIVELES =====
; ----------------------------------------------------------------------
pinta_titulo:
	ld hl,03847h		;6b07   ; CHAMPION BOXING, cinco filas de 17
	ld de,0b5f6h		;6b0a
	ld bc,00511h		;6b0d
	call bloque		;6b10
	ld hl,03965h		;6b13
	ld de,06cd7h		;6b16   ; 1 PLAY PUSH "1" KEY
	ld bc,00014h		;6b19
	call a_la_vram		;6b1c
	ld hl,039a5h		;6b1f
	ld de,06cebh		;6b22   ; 2 PLAY PUSH "2" KEY
	ld bc,00014h		;6b25
	call a_la_vram		;6b28
	ld hl,03a63h		;6b2b
	ld de,06cffh		;6b2e   ; ORIGINAL GAME:(C) SEGA 1984
	ld bc,00019h		;6b31
	call a_la_vram		;6b34
	ld hl,03a81h		;6b37
	ld de,06d18h		;6b3a   ; REPROGRAMMED GAME:(C) SEGA 1985
	ld bc,0001dh		;6b3d
	call a_la_vram		;6b40
	ret			;6b43
menu_de_niveles:
	call carga_ring		;6b44   ; los dibujos
	call carga_caidos		;6b47   ; y los de los caidos
	res 0,(iy+015h)		;6b4a   ; si: el publico
	call pinta_publico		;6b4e   ; el publico
	call pinta_lona		;6b51   ; la lona
	ld hl,03948h		;6b54   ; el 1, de rodillas
	ld de,0b3f4h		;6b57
	ld bc,00605h		;6b5a
	call bloque		;6b5d
	ld hl,03952h		;6b60   ; el 2, de rodillas
	ld de,0b442h		;6b63
	ld bc,00605h		;6b66
	call bloque		;6b69
	call elige_nivel		;6b6c   ; que elija
	jp carga_nivel		;6b6f   ; y a 0xE280 los ajustes de ese nivel
elige_nivel:
	ld hl,03a2ah		;6b72
	ld de,06d53h		;6b75   ; SELECT LEVEL
	ld bc,0000ch		;6b78
	call a_la_vram		;6b7b
	ld hl,03a6dh		;6b7e
	ld de,06d5fh		;6b81   ; LEVEL 1
	ld bc,00008h		;6b84
	call a_la_vram		;6b87
	ld hl,03a8dh		;6b8a
	ld de,06d67h		;6b8d   ; LEVEL 2
	call a_la_vram		;6b90
	ld hl,03aadh		;6b93
	ld de,06d6fh		;6b96   ; LEVEL 3
	call a_la_vram		;6b99
	ld hl,03acdh		;6b9c
	ld de,06d77h		;6b9f   ; LEVEL 4
	call a_la_vram		;6ba2
	ld hl,03aedh		;6ba5
	ld de,06d7fh		;6ba8   ; LEVEL 5
	call a_la_vram		;6bab
	ld bc,0ffffh		;6bae   ; un respiro: que se suelte la tecla
	call espera_bc		;6bb1
	ld a,0ffh		;6bb4
	ld (0e00bh),a		;6bb6   ; los mandos del 1
	ld hl,03a6bh		;6bb9   ; la flecha, en el primero
	ld bc,00001h		;6bbc
	ld a,02eh		;6bbf   ; el caracter de la flecha
	call 00056h		;6bc1   ; BIOS FILVRM - Fills VRAM with value
	ld a,001h		;6bc4
	ld (0e061h),a		;6bc6   ; el nivel
	ld a,018h		;6bc9   ; el arbitro cambia de postura cada 24 cuadros
	ld (0e005h),a		;6bcb   ; los cuadros del segundo
	ld a,010h		;6bce   ; y el publico cada 16
	ld (0e06bh),a		;6bd0   ; lo que falta para que se mueva
menu_cuadro:
	push hl			;6bd3
	ld hl,0e000h		;6bd4   ; los modos
	set 6,(hl)		;6bd7   ; bit 6: que la interrupcion no pinte
	di			;6bd9
	ld a,(00006h)		;6bda   ; el puerto del VDP, segun la BIOS
	inc a			;6bdd   ; el de los registros
	ld c,a			;6bde
	ld a,(0f3e0h)		;6bdf   ; la copia del registro 1
	set 5,a		;6be2   ; abre la interrupcion de cuadro
	ld (0f3e0h),a		;6be4
	out (c),a		;6be7   ; el valor
	ld a,081h		;6be9   ; en el registro 1
	out (c),a		;6beb
	ei			;6bed
	halt			;6bee
	di			;6bef
	ld a,(00006h)		;6bf0   ; el puerto del VDP, segun la BIOS
	inc a			;6bf3   ; el de los registros
	ld c,a			;6bf4
	ld a,(0f3e0h)		;6bf5   ; la copia del registro 1
	res 5,a		;6bf8   ; cierra la interrupcion de cuadro
	ld (0f3e0h),a		;6bfa
	out (c),a		;6bfd   ; el valor
	ld a,081h		;6bff   ; en el registro 1
	out (c),a		;6c01
	ld hl,0e005h		;6c03   ; los cuadros del segundo
	dec (hl)			;6c06
	jr nz,menu_publico		;6c07
	ld (hl),018h		;6c09
	call azar		;6c0b   ; la postura del arbitro, a suertes: 50 de 256 cada una y la quinta, 56
	cp 032h		;6c0e
	ld de,0b4eeh		;6c10   ; los brazos abajo
	jr c,menu_arbitro		;6c13
	cp 064h		;6c15
	ld de,0b516h		;6c17   ; arriba
	jr c,menu_arbitro		;6c1a
	cp 096h		;6c1c
	ld de,0b53eh		;6c1e   ; arriba y la boca abierta
	jr c,menu_arbitro		;6c21
	cp 0c8h		;6c23
	ld de,0b566h		;6c25   ; abajo el de la izquierda
	jr c,menu_arbitro		;6c28
	ld de,0b58eh		;6c2a   ; abajo el de la derecha
menu_arbitro:
	ld hl,0390dh		;6c2d
	ld bc,00805h		;6c30
	call bloque		;6c33
menu_publico:
	ld hl,0e06bh		;6c36   ; lo que falta para que se mueva
	dec (hl)			;6c39
	jr nz,menu_teclas		;6c3a
	ld (hl),010h		;6c3c
	res 0,(iy+015h)		;6c3e   ; si: el publico
	call pinta_publico		;6c42
menu_teclas:
	call motor_de_sonido		;6c45
	call lee_el_1		;6c48
	pop hl			;6c4b
	ld a,(0e00bh)		;6c4c   ; los mandos del 1
	cpl			;6c4f
	and 030h		;6c50   ; golpe o cambio: elegido
	ret nz			;6c52
	ld a,(0e00dh)		;6c53   ; los del 1 en el cuadro anterior
	ld c,a			;6c56
	ld a,(0e00bh)		;6c57   ; los mandos del 1
	ld (0e00dh),a		;6c5a   ; los del 1 en el cuadro anterior
	bit 0,c		;6c5d   ; arriba, recien pulsada
	jr z,menu_abajo		;6c5f
	bit 0,a		;6c61   ; si
	jr nz,menu_abajo		;6c63
	ld bc,0ffe0h		;6c65   ; 32 casillas atras: la fila de encima
	push bc			;6c68
	ld a,(0e061h)		;6c69   ; el nivel
	dec a			;6c6c
	jr menu_mueve		;6c6d
menu_abajo:
	bit 1,c		;6c6f   ; abajo, recien pulsada
	jp z,menu_cuadro		;6c71
	bit 1,a		;6c74
	jp nz,menu_cuadro		;6c76
	ld bc,00020h		;6c79   ; una fila de pantalla
	push bc			;6c7c
	ld a,(0e061h)		;6c7d   ; el nivel
	inc a			;6c80
menu_mueve:
	ex af,af'			;6c81
	ld bc,00001h		;6c82   ; borra la flecha
	ld a,02fh		;6c85
	call 00056h		;6c87   ; BIOS FILVRM - Fills VRAM with value
	pop bc			;6c8a
	ex af,af'			;6c8b
	cp 006h		;6c8c   ; pasado el 5
	jr nc,menu_al_primero		;6c8e
	or a			;6c90
	jr z,menu_al_ultimo		;6c91   ; o antes del 1
	ld (0e061h),a		;6c93   ; el nivel
	add hl,bc			;6c96
menu_flecha:
	ld bc,00001h		;6c97
	ld a,02eh		;6c9a
	call 00056h		;6c9c   ; BIOS FILVRM - Fills VRAM with value
	ld a,084h		;6c9f   ; el ruidito
	ld (0e302h),a		;6ca1   ; el sonido pedido
	jp menu_cuadro		;6ca4
menu_al_primero:
	ld a,001h		;6ca7
	ld hl,03a6bh		;6ca9
	jr menu_nivel_nuevo		;6cac
menu_al_ultimo:
	ld a,005h		;6cae
	ld hl,03aebh		;6cb0
menu_nivel_nuevo:
	ld (0e061h),a		;6cb3   ; el nivel
	jr menu_flecha		;6cb6
espera_bc:
	dec bc			;6cb8
	ld a,b			;6cb9
	or c			;6cba
	jp nz,espera_bc		;6cbb
	ret			;6cbe

; ----------------------------------------------------------------------
; ===== LOS AJUSTES DEL NIVEL =====
; ----------------------------------------------------------------------
carga_nivel:		; Copia a 0xE280 los 26 bytes del nivel 0xE061
	ld a,(0e061h)		;6cbf   ; el nivel
	ld b,a			;6cc2
	ld hl,04f18h		;6cc3   ; la tabla
	ld de,0001ah		;6cc6   ; 26 por nivel
busca_nivel:
	add hl,de			;6cc9
	djnz busca_nivel		;6cca
	or a			;6ccc
	sbc hl,de		;6ccd   ; el 1 es el primero: uno de menos
	ld b,d			;6ccf
	ld c,e			;6cd0
	ld de,0e280h		;6cd1   ; lo que dura un golpe del 1
	ldir		;6cd4
	ret			;6cd6

; ----------------------------------------------------------------------
; DATOS texto_un_jugador: 1 PLAY  PUSH "1" KEY
;   0x6cd7..0x6ceb  (20 bytes)

; ----------------------------------------------------------------------
; ===== LOS TEXTOS =====
; Cifras de 0x00 a 0x09, letras desde 0x11 (la A), 0x2B el signo de copyright, 0x2C los dos puntos y 0x2F el espacio. Donde iria la Z (0x2A) hay unas comillas.
; ----------------------------------------------------------------------
DATA_texto_un_jugador:
	defb 001h,02fh,020h,01ch,011h,029h,02fh,02fh,020h,025h,023h,018h,02fh,02ah,001h,02ah	; 6cd7  ./ ..)// %#./*.*
	defb 02fh,01bh,015h,029h	; 6ce7

; ----------------------------------------------------------------------
; DATOS texto_dos_jugadores: 2 PLAY  PUSH "2" KEY
;   0x6ceb..0x6cff  (20 bytes)
DATA_texto_dos_jugadores:
	defb 002h,02fh,020h,01ch,011h,029h,02fh,02fh,020h,025h,023h,018h,02fh,02ah,002h,02ah	; 6ceb  ./ ..)// %#./*.*
	defb 02fh,01bh,015h,029h	; 6cfb

; ----------------------------------------------------------------------
; DATOS texto_original: ORIGINAL GAME:(C) SEGA 1984
;   0x6cff..0x6d18  (25 bytes)
DATA_texto_original:
	defb 01fh,022h,019h,017h,019h,01eh,011h,01ch,02fh,017h,011h,01dh,015h,02ch,02bh,02fh,023h,015h,017h,011h,02fh,001h,009h,008h,004h	; 6cff  ."....../....,+/#.../....

; ----------------------------------------------------------------------
; DATOS texto_version: REPROGRAMMED GAME:(C) SEGA 1985
;   0x6d18..0x6d35  (29 bytes)
DATA_texto_version:
	defb 022h,015h,020h,022h,01fh,017h,022h,011h,01dh,01dh,015h,014h,02fh,017h,011h,01dh,015h,02ch,02bh,02fh,023h,015h,017h,011h,02fh,001h,009h,008h,005h	; 6d18  ". ".."...../....,+/#.../....

; ----------------------------------------------------------------------
; DATOS texto_golpes: "  JAB   ", " UPPER  " y "STRAIGHT"
;   0x6d35..0x6d4d  (24 bytes)
DATA_texto_golpes:
	defb 02fh,02fh,01ah,011h,012h,02fh,02fh,02fh	; 6d35  //...///
	defb 02fh,025h,020h,020h,015h,022h,02fh,02fh	; 6d3d  /%  ."//
	defb 023h,024h,022h,011h,019h,017h,018h,024h	; 6d45  #$"....$

; ----------------------------------------------------------------------
; DATOS texto_sin_uso: "ROUND ": ninguna instruccion lo pide; el "ROUND" que
;   se ve es el del marcador (0xB64B)
;   0x6d4d..0x6d53  (6 bytes)
DATA_texto_sin_uso:
	defb 022h,01fh,025h,01eh,014h,02fh	; 6d4d

; ----------------------------------------------------------------------
; DATOS texto_elige: SELECT LEVEL
;   0x6d53..0x6d5f  (12 bytes)
DATA_texto_elige:
	defb 023h,015h,01ch,015h,013h,024h,02fh,01ch,015h,026h,015h,01ch	; 6d53  #....$/..&..

; ----------------------------------------------------------------------
; DATOS texto_nivel_1: LEVEL 1
;   0x6d5f..0x6d67  (8 bytes)
DATA_texto_nivel_1:
	defb 01ch,015h,026h,015h,01ch,02fh,001h,02fh	; 6d5f  ..&.././

; ----------------------------------------------------------------------
; DATOS texto_nivel_2: LEVEL 2
;   0x6d67..0x6d6f  (8 bytes)
DATA_texto_nivel_2:
	defb 01ch,015h,026h,015h,01ch,02fh,002h,02fh	; 6d67  ..&.././

; ----------------------------------------------------------------------
; DATOS texto_nivel_3: LEVEL 3
;   0x6d6f..0x6d77  (8 bytes)
DATA_texto_nivel_3:
	defb 01ch,015h,026h,015h,01ch,02fh,003h,02fh	; 6d6f  ..&.././

; ----------------------------------------------------------------------
; DATOS texto_nivel_4: LEVEL 4
;   0x6d77..0x6d7f  (8 bytes)
DATA_texto_nivel_4:
	defb 01ch,015h,026h,015h,01ch,02fh,004h,02fh	; 6d77  ..&.././

; ----------------------------------------------------------------------
; DATOS texto_nivel_5: LEVEL 5
;   0x6d7f..0x6d87  (8 bytes)
DATA_texto_nivel_5:
	defb 01ch,015h,026h,015h,01ch,02fh,005h,02fh	; 6d7f  ..&.././

; ----------------------------------------------------------------------
; DATOS texto_pausa: PAUSE
;   0x6d87..0x6d8c  (5 bytes)
DATA_texto_pausa:
	defb 020h,011h,025h,023h,015h	; 6d87

; ----------------------------------------------------------------------
; DATOS suelo_de_pausa: cinco casillas de suelo, para borrarla
;   0x6d8c..0x6d91  (5 bytes)
DATA_suelo_de_pausa:
	defb 057h,057h,057h,057h,057h	; 6d8c

; ----------------------------------------------------------------------
; DATOS texto_cpu: CPU, encima del 2UP cuando lo lleva el programa
;   0x6d91..0x6d94  (3 bytes)
DATA_texto_cpu:
	defb 013h,020h,025h	; 6d91

; ----------------------------------------------------------------------
; DATOS dibujos_letras: 185 caracteres: letras, numeros de la cuenta, campana,
;   publico, CHAMPION y BOXING
;   0x6d94..0x735c  (1480 bytes)

; ----------------------------------------------------------------------
; ===== LOS DIBUJOS =====
; Caracteres de 8 bytes, y sus colores aparte, en el mismo orden (medio byte la tinta, medio el fondo): en SCREEN 2 cada linea de 8 puntos tiene los suyos.
; ----------------------------------------------------------------------
DATA_dibujos_letras:
	defb 070h,088h,098h,0a8h,0c8h,088h,070h,000h	; 6d94  p.....p.
	defb 020h,060h,020h,020h,020h,020h,070h,000h	; 6d9c   `    p.
	defb 070h,088h,008h,030h,040h,080h,0f8h,000h	; 6da4  p..0@...
	defb 0f8h,008h,010h,030h,008h,088h,070h,000h	; 6dac  ...0..p.
	defb 010h,030h,050h,090h,0f8h,010h,010h,000h	; 6db4  .0P.....
	defb 0f8h,080h,0f0h,008h,008h,088h,070h,000h	; 6dbc  ......p.
	defb 038h,040h,080h,0f0h,088h,088h,070h,000h	; 6dc4  8@....p.
	defb 0f8h,008h,010h,020h,040h,040h,040h,000h	; 6dcc  ... @@@.
	defb 070h,088h,088h,070h,088h,088h,070h,000h	; 6dd4  p..p..p.
	defb 070h,088h,088h,078h,008h,010h,0e0h,000h	; 6ddc  p..x....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6de4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6dec  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6df4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6dfc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6e04  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6e0c  ........
	defb 070h,088h,0a8h,0b8h,0b0h,080h,078h,000h	; 6e14  p.....x.
	defb 020h,050h,088h,088h,0f8h,088h,088h,000h	; 6e1c   P......
	defb 0f0h,088h,088h,0f0h,088h,088h,0f0h,000h	; 6e24  ........
	defb 070h,088h,080h,080h,080h,088h,070h,000h	; 6e2c  p.....p.
	defb 0f0h,088h,088h,088h,088h,088h,0f0h,000h	; 6e34  ........
	defb 0f8h,080h,080h,0f0h,080h,080h,0f8h,000h	; 6e3c  ........
	defb 0f8h,080h,080h,0f0h,080h,080h,080h,000h	; 6e44  ........
	defb 078h,080h,080h,080h,098h,088h,078h,000h	; 6e4c  x.....x.
	defb 088h,088h,088h,0f8h,088h,088h,088h,000h	; 6e54  ........
	defb 070h,020h,020h,020h,020h,020h,070h,000h	; 6e5c  p     p.
	defb 008h,008h,008h,008h,008h,088h,070h,000h	; 6e64  ......p.
	defb 088h,090h,0a0h,0c0h,0a0h,090h,088h,000h	; 6e6c  ........
	defb 080h,080h,080h,080h,080h,080h,0f8h,000h	; 6e74  ........
	defb 088h,0d8h,0a8h,0a8h,088h,088h,088h,000h	; 6e7c  ........
	defb 088h,088h,0c8h,0a8h,098h,088h,088h,000h	; 6e84  ........
	defb 070h,088h,088h,088h,088h,088h,070h,000h	; 6e8c  p.....p.
	defb 0f0h,088h,088h,0f0h,080h,080h,080h,000h	; 6e94  ........
	defb 070h,088h,088h,088h,0a8h,090h,068h,000h	; 6e9c  p.....h.
	defb 0f0h,088h,088h,0f0h,0a0h,090h,088h,000h	; 6ea4  ........
	defb 070h,088h,080h,070h,008h,088h,070h,000h	; 6eac  p..p..p.
	defb 0f8h,020h,020h,020h,020h,020h,020h,000h	; 6eb4  .      .
	defb 088h,088h,088h,088h,088h,088h,070h,000h	; 6ebc  ......p.
	defb 088h,088h,088h,088h,088h,050h,020h,000h	; 6ec4  .....P .
	defb 088h,088h,088h,0a8h,0a8h,0d8h,088h,000h	; 6ecc  ........
	defb 088h,088h,050h,020h,050h,088h,088h,000h	; 6ed4  ..P P...
	defb 088h,088h,050h,020h,020h,020h,020h,000h	; 6edc  ..P    .
	defb 028h,028h,000h,000h,000h,000h,000h,000h	; 6ee4  ((......
	defb 07eh,081h,09dh,0a1h,0a1h,09dh,081h,07eh	; 6eec  ~......~
	defb 000h,030h,030h,000h,000h,030h,030h,000h	; 6ef4  .00..00.
	defb 000h,008h,010h,020h,040h,080h,000h,000h	; 6efc  ... @...
	defb 018h,01ch,0feh,0ffh,0ffh,0feh,01ch,018h	; 6f04  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 6f0c  ........
	defb 000h,000h,03fh,03eh,03ch,03eh,03eh,03eh	; 6f14  ..?><>>>
	defb 000h,000h,0fch,03ch,03ch,03ch,03ch,03ch	; 6f1c  ...<<<<<
	defb 03eh,03eh,03eh,03eh,03ch,03fh,000h,000h	; 6f24  >>>><?..
	defb 03ch,03ch,03ch,03ch,01ch,0fch,000h,000h	; 6f2c  <<<<....
	defb 000h,000h,03fh,038h,033h,033h,03fh,03eh	; 6f34  ..?833?>
	defb 000h,000h,0fch,01ch,0cch,0cch,0cch,01ch	; 6f3c  ........
	defb 038h,033h,033h,033h,030h,03fh,000h,000h	; 6f44  83330?..
	defb 07ch,0fch,0cch,0cch,00ch,0fch,000h,000h	; 6f4c  |.......
	defb 03fh,03fh,033h,033h,038h,03fh,000h,000h	; 6f54  ??338?..
	defb 0cch,0cch,0cch,0cch,01ch,0fch,000h,000h	; 6f5c  ........
	defb 000h,000h,03fh,03fh,03fh,03eh,03ch,039h	; 6f64  ..???><9
	defb 000h,000h,0fch,09ch,01ch,01ch,09ch,09ch	; 6f6c  ........
	defb 033h,033h,030h,03fh,03fh,03fh,000h,000h	; 6f74  330???..
	defb 09ch,09ch,00ch,09ch,09ch,0fch,000h,000h	; 6f7c  ........
	defb 000h,000h,03fh,030h,033h,033h,033h,030h	; 6f84  ..?03330
	defb 000h,000h,0fch,00ch,0fch,0fch,0fch,01ch	; 6f8c  ........
	defb 000h,000h,03fh,038h,033h,033h,033h,030h	; 6f94  ..?83330
	defb 000h,000h,0fch,01ch,0cch,0cch,0fch,00ch	; 6f9c  ........
	defb 033h,033h,033h,033h,038h,03fh,000h,000h	; 6fa4  33338?..
	defb 000h,000h,03fh,030h,033h,033h,03fh,03fh	; 6fac  ..?033??
	defb 000h,000h,0fch,00ch,0cch,0cch,0cch,09ch	; 6fb4  ........
	defb 03fh,03eh,03eh,03eh,03eh,03fh,000h,000h	; 6fbc  ?>>>>?..
	defb 03ch,07ch,07ch,07ch,07ch,0fch,000h,000h	; 6fc4  <||||...
	defb 000h,000h,03fh,038h,033h,033h,033h,038h	; 6fcc  ..?83338
	defb 000h,000h,0fch,01ch,0cch,0cch,0cch,0cch	; 6fd4  ........
	defb 038h,03fh,033h,033h,038h,03fh,000h,000h	; 6fdc  8?338?..
	defb 00ch,0cch,0cch,0cch,01ch,0fch,000h,000h	; 6fe4  ........
	defb 000h,000h,03fh,033h,022h,032h,032h,032h	; 6fec  ..?3"222
	defb 000h,000h,0fch,00ch,064h,064h,064h,064h	; 6ff4  ....dddd
	defb 032h,032h,032h,032h,033h,03fh,000h,000h	; 6ffc  22223?..
	defb 064h,064h,064h,064h,00ch,0fch,000h,000h	; 7004  dddd....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,001h,001h,001h	; 700c  ........
	defb 003h,01fh,07fh,0ffh,0ffh,0ffh,080h,060h	; 7014  .......`
	defb 098h,0e7h,0ffh,001h,006h,0ffh,0ffh,0ffh	; 701c  ........
	defb 0c0h,0f8h,0feh,0ffh,0ffh,002h,00ch,070h	; 7024  .......p
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,080h,080h,080h	; 702c  ........
	defb 001h,001h,003h,007h,00fh,01fh,01fh,01fh	; 7034  ........
	defb 01ch,0ffh,0ffh,01fh,0ffh,0ffh,0ffh,0ffh	; 703c  ........
	defb 007h,0ffh,0ffh,0ffh,0ffh,0fch,0ffh,0ffh	; 7044  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 704c  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 7054  ........
	defb 080h,0ffh,0ffh,0f8h,0ffh,001h,0ffh,0ffh	; 705c  ........
	defb 080h,080h,03fh,01fh,00fh,0f8h,0f8h,0f8h	; 7064  ..?.....
	defb 0ffh,003h,01fh,07fh,07fh,0ffh,020h,018h	; 706c  ...... .
	defb 0ffh,058h,0e7h,002h,00ch,0ffh,0ffh,0ffh	; 7074  .X......
	defb 0ffh,0c0h,0f8h,0feh,0feh,0ffh,0ffh,0ffh	; 707c  ........
	defb 0ffh,001h,003h,007h,00fh,01fh,01fh,01fh	; 7084  ........
	defb 0ffh,0ffh,07fh,00fh,0ffh,0ffh,0ffh,0ffh	; 708c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0f8h,0ffh,0ffh	; 7094  ........
	defb 0ffh,0ffh,0feh,0f0h,0ffh,0ffh,0ffh,0ffh	; 709c  ........
	defb 0ffh,07fh,03fh,01fh,00fh,0f8h,0f8h,0f8h	; 70a4  ..?.....
	defb 018h,0ffh,001h,0ffh,018h,018h,018h,018h	; 70ac  ........
	defb 0c1h,080h,09eh,0beh,0adh,0c0h,0b3h,01eh	; 70b4  ........
	defb 008h,0f3h,0f5h,067h,006h,001h,04eh,0dfh	; 70bc  ...g..N.
	defb 031h,0c0h,044h,0ceh,0f5h,09fh,01bh,071h	; 70c4  1.D....q
	defb 0c1h,080h,03fh,015h,01fh,01bh,00eh,0ffh	; 70cc  ..?.....
	defb 0ffh,0ffh,001h,049h,0fdh,0b5h,0fch,0cch	; 70d4  ...I....
	defb 0dfh,015h,04fh,04eh,04eh,04ah,004h,0ffh	; 70dc  ..ONNJ..
	defb 03fh,03eh,03eh,0beh,07fh,07fh,0c1h,02bh	; 70e4  ?>>....+
	defb 0c1h,0beh,0beh,06bh,07fh,063h,022h,0c1h	; 70ec  ...k.c".
	defb 087h,0dch,0fch,01ch,01ch,0cbh,0adh,0e0h	; 70f4  ........
	defb 0ffh,00ch,009h,00fh,08eh,009h,09fh,03fh	; 70fc  .......?
	defb 03fh,037h,0ffh,066h,066h,0ffh,066h,0e7h	; 7104  ?7.ff.f.
	defb 014h,014h,014h,0f0h,0f0h,0e0h,01dh,01fh	; 710c  ........
	defb 082h,001h,03dh,07dh,05bh,07eh,066h,03ch	; 7114  ..=}[~f<
	defb 0c8h,0f3h,0d5h,0e7h,026h,0c0h,04eh,0dfh	; 711c  ....&.N.
	defb 031h,0c0h,044h,0d7h,0ffh,09bh,01bh,041h	; 7124  1.D....A
	defb 0c1h,080h,03fh,095h,09fh,0c1h,0beh,0beh	; 712c  ..?.....
	defb 0ffh,001h,001h,067h,0dbh,06ch,0fch,0e4h	; 7134  ...g.l..
	defb 055h,01fh,00fh,06ah,06eh,06eh,0ffh,080h	; 713c  U..jnn..
	defb 0cfh,0cfh,0cfh,07fh,07fh,041h,02bh,03fh	; 7144  .....A+?
	defb 02bh,0c0h,023h,0c1h,0c1h,014h,014h,014h	; 714c  +.#.....
	defb 087h,0deh,0feh,01eh,01eh,0ceh,0a1h,0e1h	; 7154  ........
	defb 007h,005h,007h,027h,0ffh,027h,08fh,0ffh	; 715c  ...'.'..
	defb 037h,07fh,0fbh,0b9h,099h,006h,067h,0e0h	; 7164  7.....g.
	defb 014h,014h,0ffh,0f0h,0f0h,0e0h,01dh,01fh	; 716c  ........
	defb 01fh,03fh,078h,070h,070h,070h,070h,070h	; 7174  .?xppppp
	defb 0e7h,0f3h,03bh,01bh,01bh,003h,003h,003h	; 717c  ..;.....
	defb 0c3h,081h,081h,081h,081h,081h,0ffh,0ffh	; 7184  ........
	defb 0e0h,0c1h,0c1h,0c3h,0c3h,0c7h,0c7h,0c7h	; 718c  ........
	defb 0f0h,0f8h,0d8h,08ch,08ch,08eh,006h,006h	; 7194  ........
	defb 078h,03ch,03eh,03fh,03fh,03bh,039h,038h	; 719c  x<>??;98
	defb 003h,007h,00fh,01fh,0bfh,0fbh,0f3h,0e3h	; 71a4  ........
	defb 07fh,07fh,070h,070h,070h,070h,070h,070h	; 71ac  ..pppppp
	defb 0c3h,0f1h,071h,01dh,01dh,01dh,01dh,071h	; 71b4  ..q....q
	defb 0e3h,0c3h,0ceh,0ceh,0dch,0dch,0dch,0dch	; 71bc  ........
	defb 0f8h,0f8h,006h,006h,007h,003h,003h,003h	; 71c4  ........
	defb 0f0h,078h,07ch,07eh,07fh,077h,073h,071h	; 71cc  .x|~.wsq
	defb 01eh,00ch,00ch,00ch,00ch,08ch,0cch,0ech	; 71d4  ........
	defb 070h,070h,070h,038h,03fh,01fh,000h,000h	; 71dc  ppp8?...
	defb 003h,01bh,01bh,03bh,0f3h,0e7h,000h,000h	; 71e4  ...;....
	defb 081h,081h,081h,081h,081h,0c3h,000h,000h	; 71ec  ........
	defb 0cfh,0cfh,0ceh,0dch,0dch,0feh,000h,000h	; 71f4  ........
	defb 0ffh,0ffh,003h,001h,001h,003h,000h,000h	; 71fc  ........
	defb 038h,038h,038h,0b8h,0b8h,0fch,000h,000h	; 7204  888.....
	defb 043h,003h,003h,003h,003h,007h,000h,000h	; 720c  C.......
	defb 07fh,07fh,070h,070h,070h,0f8h,000h,000h	; 7214  ..ppp...
	defb 0f1h,0c1h,001h,001h,001h,003h,000h,000h	; 721c  ........
	defb 0dch,0dch,0ceh,0ceh,0c3h,0e3h,000h,000h	; 7224  ........
	defb 003h,003h,006h,006h,0f8h,0f8h,000h,000h	; 722c  ........
	defb 070h,070h,070h,070h,070h,0f8h,000h,000h	; 7234  ppppp...
	defb 0fch,07ch,03ch,01ch,00ch,004h,000h,000h	; 723c  .|<.....
	defb 0ffh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 7244  .???????
	defb 0e0h,0f8h,0fch,0feh,0feh,0feh,0feh,0feh	; 724c  ........
	defb 0feh,0feh,0feh,0feh,0feh,0fch,0f8h,0e0h	; 7254  ........
	defb 003h,00fh,01fh,03fh,07fh,07fh,0ffh,0ffh	; 725c  ...?....
	defb 0ffh,0ffh,07fh,07fh,03fh,01fh,00fh,003h	; 7264  ....?...
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 726c  ????????
	defb 087h,0e3h,0f9h,0fch,0feh,0feh,0ffh,0ffh	; 7274  ........
	defb 0feh,0ffh,0ffh,0ffh,07fh,03fh,01fh,00fh	; 727c  .....?..
	defb 000h,000h,081h,0c3h,0e7h,0cfh,09fh,03fh	; 7284  .......?
	defb 07fh,0ffh,0ffh,0ffh,0feh,0fch,0f8h,0f0h	; 728c  ........
	defb 0efh,0c5h,085h,005h,005h,005h,005h,005h	; 7294  ........
	defb 0fdh,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 729c  ........
	defb 007h,083h,043h,023h,033h,03bh,03fh,03fh	; 72a4  ..C#3;??
	defb 0feh,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 72ac  ........
	defb 0ffh,07fh,07fh,07fh,07fh,07fh,01fh,01fh	; 72b4  ........
	defb 03fh,03fh,03fh,000h,03fh,03fh,03fh,03fh	; 72bc  ???.????
	defb 0fch,0f8h,0e0h,000h,0e0h,0f8h,0fch,0feh	; 72c4  ........
	defb 006h,000h,001h,001h,001h,001h,000h,006h	; 72cc  ........
	defb 07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh	; 72d4  ........
	defb 0e0h,0c0h,080h,000h,000h,080h,0c0h,0e0h	; 72dc  ........
	defb 005h,005h,005h,005h,005h,005h,005h,005h	; 72e4  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 72ec  ........
	defb 0fdh,0fdh,0fdh,0fdh,0fdh,0fdh,0fdh,0fdh	; 72f4  ........
	defb 000h,000h,000h,03fh,03fh,03fh,03fh,03fh	; 72fc  ...?????
	defb 000h,000h,000h,0feh,0feh,0feh,0feh,0feh	; 7304  ........
	defb 0ffh,0ffh,0feh,0feh,0fch,0f9h,0f3h,0c7h	; 730c  ........
	defb 00fh,01fh,03fh,07fh,0ffh,0ffh,0ffh,0feh	; 7314  ..?.....
	defb 03fh,09fh,0cfh,0e7h,0c3h,081h,000h,000h	; 731c  ?.......
	defb 0f0h,0f8h,0fch,0feh,0ffh,0ffh,0ffh,07fh	; 7324  ........
	defb 005h,005h,005h,005h,005h,085h,0c5h,0edh	; 732c  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0fdh	; 7334  ........
	defb 03fh,03fh,01fh,00fh,007h,003h,001h,080h	; 733c  ??......
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 7344  ........
	defb 03fh,000h,000h,07fh,07fh,07fh,07fh,07fh	; 734c  ?.......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7354  ........

; ----------------------------------------------------------------------
; DATOS dibujos_ring: 192 caracteres: cuerdas, arbitro y boxeadores de pie
;   0x735c..0x795c  (1536 bytes)
DATA_dibujos_ring:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 735c  ........
	defb 000h,000h,000h,000h,000h,001h,003h,007h	; 7364  ........
	defb 00fh,01eh,03ch,078h,0f0h,0e1h,0c3h,087h	; 736c  ..<x....
	defb 00fh,01eh,03ch,078h,0f0h,0e0h,0c0h,080h	; 7374  ..<x....
	defb 000h,001h,003h,007h,00fh,01fh,03fh,07fh	; 737c  ......?.
	defb 0c3h,0c3h,0c3h,0c3h,0c3h,0c3h,0c3h,0c3h	; 7384  ........
	defb 000h,000h,000h,000h,0ffh,0ffh,0ffh,0ffh	; 738c  ........
	defb 000h,000h,000h,000h,000h,080h,0c0h,0e0h	; 7394  ........
	defb 0f0h,078h,03ch,01eh,00fh,087h,0c3h,0e1h	; 739c  .x<.....
	defb 0f0h,078h,03ch,01eh,00fh,007h,003h,001h	; 73a4  .x<.....
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; 73ac  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 73b4  ........
	defb 09fh,00fh,00fh,007h,003h,003h,0fch,0fch	; 73bc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73c4  ........
	defb 0f9h,0f0h,0e0h,0e0h,0c0h,0c0h,03fh,01fh	; 73cc  ......?.
	defb 0f8h,0f1h,0f4h,0f0h,0f8h,0f8h,0f8h,0fch	; 73d4  ........
	defb 0ffh,07eh,099h,0ffh,099h,018h,03ch,0ffh	; 73dc  .~....<.
	defb 01fh,00fh,02fh,00fh,00fh,01fh,03fh,03fh	; 73e4  ../...??
	defb 0fch,0feh,0feh,03fh,01fh,0dfh,01fh,00fh	; 73ec  ...?....
	defb 018h,03ch,0ffh,03ch,03ch,018h,0ffh,018h	; 73f4  .<.<<...
	defb 03fh,07fh,07fh,0feh,0feh,0fdh,0fch,0f8h	; 73fc  ?.......
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 7404  ........
	defb 07eh,07eh,07eh,07eh,07eh,07eh,07eh,07eh	; 740c  ~~~~~~~~
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7414  ........
	defb 00fh,0e0h,01fh,0e0h,0e0h,0e0h,0e0h,0e0h	; 741c  ........
	defb 03ch,081h,05ah,0ffh,0ffh,0ffh,0ffh,0ffh	; 7424  <.Z.....
	defb 0f0h,007h,0f8h,007h,007h,007h,007h,007h	; 742c  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 7434  ........
	defb 0ffh,0ffh,018h,018h,018h,018h,018h,018h	; 743c  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; 7444  ........
	defb 018h,018h,018h,018h,018h,018h,018h,018h	; 744c  ........
	defb 0e0h,0e0h,0f8h,01fh,03fh,03fh,0c0h,0ffh	; 7454  ....??..
	defb 018h,018h,018h,0c1h,0e3h,0e3h,0ffh,0ffh	; 745c  ........
	defb 007h,00fh,00fh,0fch,0feh,0feh,001h,0ffh	; 7464  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0fch	; 746c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,01fh	; 7474  ......?.
	defb 0f8h,0f1h,0f4h,0f0h,0f8h,0f8h,0f8h,0fch	; 747c  ........
	defb 01fh,00fh,02fh,00fh,00fh,01fh,03fh,03fh	; 7484  ../...??
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0ffh,001h	; 748c  ........
	defb 0fch,0fch,0feh,01fh,07fh,0ffh,0ffh,0ffh	; 7494  ........
	defb 03fh,07fh,07fh,0f8h,0feh,0ffh,0ffh,0ffh	; 749c  ?.......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,0ffh,080h	; 74a4  ........
	defb 001h,003h,003h,007h,007h,007h,00fh,0f0h	; 74ac  ........
	defb 0efh,0efh,0efh,0efh,0cfh,0cfh,08fh,00fh	; 74b4  ........
	defb 0f7h,0f7h,0f7h,0f7h,0f3h,0f1h,0f0h,0f0h	; 74bc  ........
	defb 080h,0c0h,0c0h,0e0h,0f0h,0f0h,00fh,007h	; 74c4  ........
	defb 00fh,01fh,01fh,01dh,01ch,00ch,0ffh,0ffh	; 74cc  ........
	defb 0fch,0bch,03ch,018h,0ffh,0ffh,0ffh,0ffh	; 74d4  ..<.....
	defb 0ffh,07eh,099h,0ffh,033h,018h,03ch,0ffh	; 74dc  .~..3.<.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 74e4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0e0h,0ffh,0ffh	; 74ec  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,01fh,007h,007h	; 74f4  ........
	defb 0fch,0fch,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 74fc  ........
	defb 0ffh,0ffh,060h,0f0h,0f1h,0f3h,0ffh,0ffh	; 7504  ..`.....
	defb 001h,001h,060h,080h,0e9h,037h,007h,003h	; 750c  ..`..7..
	defb 0fch,0fch,0feh,0feh,0ffh,0ffh,0feh,0fch	; 7514  ........
	defb 07fh,03fh,007h,00fh,01fh,080h,070h,060h	; 751c  .?....p`
	defb 001h,001h,013h,003h,003h,007h,01fh,001h	; 7524  ........
	defb 0f8h,0f0h,0e0h,0e0h,0e0h,0f0h,0f8h,0f0h	; 752c  ........
	defb 0feh,0e0h,0f4h,0f4h,0f0h,0f0h,0ffh,0ffh	; 7534  ........
	defb 0ffh,038h,07ch,07ch,038h,0ffh,0ffh,001h	; 753c  .8||8...
	defb 00fh,00fh,00fh,01fh,01fh,03fh,03fh,03fh	; 7544  .....???
	defb 0ffh,077h,077h,077h,0f0h,0f0h,0e0h,0e0h	; 754c  .www....
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 7554  ........
	defb 03fh,03fh,03fh,03fh,01fh,01fh,01fh,01fh	; 755c  ????....
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e2h,0e2h	; 7564  ........
	defb 0feh,0fch,0fch,0f8h,0f0h,0f0h,0f8h,0f8h	; 756c  ........
	defb 001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,001h	; 7574  ........
	defb 001h,001h,07fh,03fh,01fh,03fh,018h,018h	; 757c  ...?.?..
	defb 0f0h,0f0h,0e0h,0c0h,0e0h,0e0h,0e0h,0c0h	; 7584  ........
	defb 001h,001h,0ffh,0ffh,0ffh,0ffh,0fch,0ffh	; 758c  ........
	defb 018h,018h,018h,01fh,01fh,01fh,0ffh,0ffh	; 7594  ........
	defb 0c0h,080h,080h,0f0h,0f8h,0f8h,00fh,0ffh	; 759c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch,0f8h	; 75a4  ........
	defb 0ffh,0ffh,0e0h,0ffh,0ffh,0ffh,0ffh,060h	; 75ac  .......`
	defb 0ffh,0ffh,03fh,00fh,003h,001h,001h,060h	; 75b4  ..?....`
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0fch,0fch,0feh	; 75bc  ........
	defb 0f0h,0f1h,0f3h,0ffh,0ffh,07fh,03eh,006h	; 75c4  ......>.
	defb 090h,0e0h,007h,083h,001h,038h,07ch,07ch	; 75cc  .....8||
	defb 0feh,0ffh,0feh,0fch,0fch,0f8h,0f8h,0f8h	; 75d4  ........
	defb 00eh,01eh,0fch,0d8h,0e2h,0e7h,0efh,0cch	; 75dc  ........
	defb 038h,0ffh,0ffh,040h,060h,0fch,09fh,078h	; 75e4  8..@`..x
	defb 0f8h,0f0h,0f0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 75ec  ........
	defb 0ffh,0feh,07eh,0bdh,0c3h,0ffh,0ffh,0ffh	; 75f4  ..~.....
	defb 07ch,0fch,003h,003h,001h,001h,001h,001h	; 75fc  |.......
	defb 01fh,01fh,03fh,03fh,07fh,07fh,07fh,07fh	; 7604  ..??....
	defb 0ffh,077h,077h,077h,0f0h,0e0h,0e0h,0e0h	; 760c  .www....
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 7614  ........
	defb 07fh,07fh,07fh,03fh,03fh,03fh,03fh,003h	; 761c  ...????.
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e1h,0e1h,001h	; 7624  ........
	defb 0fch,0feh,018h,01ch,00eh,0ffh,0ffh,0feh	; 762c  ........
	defb 001h,0ffh,0ffh,001h,007h,01fh,03fh,03fh	; 7634  ......??
	defb 001h,001h,001h,001h,0c6h,09eh,07ch,0fbh	; 763c  ......|.
	defb 0fch,0fch,0fch,0fch,0f8h,0f8h,0f8h,0fch	; 7644  ........
	defb 03fh,01fh,01fh,00eh,007h,003h,0ffh,0f8h	; 764c  ?.......
	defb 0f3h,0c0h,0ffh,0ffh,0ffh,080h,081h,0ffh	; 7654  ........
	defb 0feh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,01fh	; 765c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch	; 7664  ........
	defb 0ffh,0ffh,0ffh,0f0h,080h,0ffh,0ffh,0ffh	; 766c  ........
	defb 0ffh,0ffh,0ffh,03fh,00fh,007h,003h,001h	; 7674  ...?....
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0fch,0fch	; 767c  ........
	defb 0ffh,060h,0f0h,0f3h,0ffh,0ffh,07fh,03fh	; 7684  .`.....?
	defb 060h,0d8h,0fch,0e4h,019h,038h,0ffh,001h	; 768c  `....8..
	defb 0feh,0feh,0ffh,0ffh,0feh,0fch,0f8h,0f0h	; 7694  ........
	defb 007h,00fh,01fh,080h,030h,060h,0feh,0fch	; 769c  ....0`..
	defb 001h,013h,003h,007h,01fh,003h,001h,001h	; 76a4  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0f0h,0f0h,0f0h	; 76ac  ........
	defb 0fch,0f0h,0f4h,0f4h,0f4h,0c0h,0ffh,0ffh	; 76b4  ........
	defb 030h,070h,020h,001h,001h,003h,003h,001h	; 76bc  0p .....
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,080h,0ffh,0ffh	; 76c4  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,007h,003h,001h	; 76cc  ........
	defb 0feh,0fch,0fch,0fch,0fch,0fch,0fch,0feh	; 76d4  ........
	defb 0ffh,030h,078h,078h,079h,07fh,07fh,03fh	; 76dc  .0xxy..?
	defb 001h,030h,040h,0e4h,01bh,0e1h,0c0h,080h	; 76e4  .0@.....
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0f8h	; 76ec  ........
	defb 01fh,003h,007h,01fh,0feh,0e0h,0f9h,0fdh	; 76f4  ........
	defb 00eh,01fh,00eh,040h,040h,09ch,0fch,078h	; 76fc  ...@@..x
	defb 0f8h,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7704  ........
	defb 03ch,018h,0ffh,0c0h,0ffh,0ffh,0ffh,0ffh	; 770c  <.......
	defb 0cdh,0deh,0deh,0c1h,001h,001h,001h,001h	; 7714  ........
	defb 0ffh,080h,0ffh,081h,00ch,030h,080h,0c7h	; 771c  .....0..
	defb 0ffh,00fh,003h,001h,0ffh,08fh,087h,007h	; 7724  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh	; 772c  ........
	defb 020h,0feh,0fch,080h,0ffh,0ffh,0f8h,0f8h	; 7734   .......
	defb 007h,00fh,01fh,00fh,003h,0ffh,0ffh,0ffh	; 773c  ........
	defb 07fh,07fh,07fh,0ffh,0ffh,0ffh,03fh,01fh	; 7744  ......?.
	defb 0f8h,0f8h,0f8h,0f0h,080h,06ch,06ch,020h	; 774c  .....ll 
	defb 0ffh,0ffh,03fh,00fh,007h,007h,0ffh,0ffh	; 7754  ..?.....
	defb 00fh,007h,007h,003h,003h,001h,081h,001h	; 775c  ........
	defb 0ffh,020h,0ffh,080h,0c0h,0f3h,0feh,0feh	; 7764  . ......
	defb 006h,006h,006h,0ffh,0ffh,0e0h,00fh,00fh	; 776c  ........
	defb 0feh,001h,001h,001h,003h,007h,003h,003h	; 7774  ........
	defb 001h,001h,003h,003h,003h,003h,003h,003h	; 777c  ........
	defb 0ffh,0ffh,07fh,085h,08fh,0dfh,0dfh,0dfh	; 7784  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0f8h,0f8h	; 778c  ........
	defb 003h,003h,003h,007h,007h,007h,007h,003h	; 7794  ........
	defb 03fh,0dfh,0dfh,0dfh,0bfh,0bfh,0bfh,0dfh	; 779c  ?.......
	defb 0f8h,0e0h,0c0h,0c0h,080h,080h,0c0h,0c0h	; 77a4  ........
	defb 003h,001h,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77ac  ........
	defb 0dfh,0efh,0efh,0f7h,0f7h,07bh,07bh,03fh	; 77b4  .....{{?
	defb 0c0h,0c0h,0c0h,0e0h,0e0h,0f0h,0f0h,0f0h	; 77bc  ........
	defb 0ffh,0ffh,0ffh,0feh,0fch,003h,0fch,0ffh	; 77c4  ........
	defb 03fh,07bh,01ch,039h,071h,0efh,01fh,0e0h	; 77cc  ?{.9q...
	defb 0f0h,0e0h,0e0h,0e0h,0e0h,0c0h,0c0h,00fh	; 77d4  ........
	defb 0ffh,080h,0e0h,081h,019h,060h,080h,080h	; 77dc  .....`..
	defb 0ffh,007h,001h,0ffh,0ffh,0cfh,047h,047h	; 77e4  ......GG
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 77ec  ........
	defb 0c7h,020h,0feh,0fch,080h,080h,0e0h,0c0h	; 77f4  . ......
	defb 007h,007h,01fh,007h,003h,0ffh,0ffh,03fh	; 77fc  .......?
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,03fh,01fh	; 7804  ......?.
	defb 080h,010h,038h,010h,0ffh,080h,040h,0ffh	; 780c  ..8...@.
	defb 01fh,01fh,00fh,00fh,00fh,003h,008h,01ch	; 7814  ........
	defb 00fh,007h,007h,003h,003h,003h,003h,003h	; 781c  ........
	defb 0f0h,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 7824  ........
	defb 009h,0c3h,0e7h,0f7h,0fbh,0fch,0ffh,0ffh	; 782c  ........
	defb 003h,003h,003h,003h,007h,007h,00fh,00fh	; 7834  ........
	defb 003h,003h,003h,003h,007h,007h,007h,007h	; 783c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0dfh,0d8h,0ffh,0efh	; 7844  ........
	defb 0f8h,0f8h,0f8h,0f8h,0fch,0fch,0fch,0fch	; 784c  ........
	defb 00fh,00fh,00fh,00fh,01fh,01fh,01fh,00fh	; 7854  ........
	defb 0efh,0f7h,0f7h,0e7h,0e7h,0c7h,0c7h,0e7h	; 785c  ........
	defb 0fch,0fch,0f8h,0f8h,0f8h,0f0h,0f0h,0f0h	; 7864  ........
	defb 00fh,00fh,007h,007h,007h,003h,003h,003h	; 786c  ........
	defb 0e3h,0f3h,0f3h,0f1h,0f1h,0f0h,0f0h,0f0h	; 7874  ........
	defb 0f8h,0f8h,0f8h,0fch,0fch,0fch,07ch,07ch	; 787c  ......||
	defb 003h,007h,007h,00fh,03fh,0c0h,0f8h,0ffh	; 7884  ....?...
	defb 0f0h,0f0h,0e0h,0e0h,0c1h,003h,003h,003h	; 788c  ........
	defb 07ch,03eh,07eh,07eh,0fch,0fch,0f8h,0f0h	; 7894  |>~~....
	defb 0c0h,0ffh,001h,019h,064h,080h,08fh,020h	; 789c  ....d.. 
	defb 00fh,003h,001h,0cfh,0c7h,0c7h,007h,007h	; 78a4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh	; 78ac  ........
	defb 0feh,0fch,0c0h,080h,080h,080h,0f8h,0f0h	; 78b4  ........
	defb 01fh,03fh,007h,0ffh,0ffh,0ffh,0ffh,07fh	; 78bc  .?......
	defb 07fh,0ffh,0ffh,0ffh,03fh,00fh,007h,007h	; 78c4  ....?...
	defb 0e0h,0e0h,098h,01ah,010h,010h,040h,0ffh	; 78cc  ......@.
	defb 01fh,00fh,00fh,00fh,007h,0ffh,0ffh,006h	; 78d4  ........
	defb 003h,003h,001h,001h,001h,001h,0c1h,001h	; 78dc  ........
	defb 010h,080h,01fh,0f2h,0feh,0feh,0feh,0feh	; 78e4  ........
	defb 006h,006h,0ffh,0f0h,0ffh,0ffh,0ffh,0ffh	; 78ec  ........
	defb 001h,003h,003h,0c3h,003h,003h,003h,003h	; 78f4  ........
	defb 0c0h,0e0h,001h,019h,060h,080h,08fh,020h	; 78fc  ....`.. 
	defb 007h,001h,0ffh,0cfh,047h,047h,007h,007h	; 7904  ....GG..
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 790c  ........
	defb 0feh,0c1h,080h,080h,060h,060h,0ffh,0ffh	; 7914  ....``..
	defb 00fh,003h,0ffh,07fh,03fh,03fh,03fh,03fh	; 791c  ....????
	defb 07fh,0ffh,0ffh,03fh,01fh,01fh,00fh,00fh	; 7924  ...?....
	defb 0ffh,080h,0c0h,0ffh,0cch,080h,0c0h,0e0h	; 792c  ........
	defb 03fh,01fh,00fh,013h,039h,012h,087h,0cfh	; 7934  ?...9...
	defb 00fh,00fh,007h,007h,007h,007h,007h,00fh	; 793c  ........
	defb 0f8h,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 7944  ........
	defb 0dfh,0efh,0f7h,0f9h,0feh,0bfh,0bfh,0bfh	; 794c  ........
	defb 00fh,00fh,01fh,01fh,00fh,00fh,00fh,00fh	; 7954  ........

; ----------------------------------------------------------------------
; DATOS dibujos_caidos: 143 caracteres
;   0x795c..0x7dd4  (1144 bytes)
DATA_dibujos_caidos:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,001h,003h	; 795c  ........
	defb 0ffh,0ffh,0ffh,0f3h,0f3h,0e1h,0e0h,0e0h	; 7964  ........
	defb 0ffh,0ffh,018h,01ch,03fh,07fh,0c3h,0e7h	; 796c  ....?...
	defb 0ffh,080h,020h,0ffh,040h,0e0h,0a0h,0e0h	; 7974  .. .@...
	defb 0ffh,0ffh,0ffh,0ffh,003h,00fh,03fh,003h	; 797c  ......?.
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,0feh,080h,080h	; 7984  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,080h,0c0h	; 798c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,060h,060h,0e0h	; 7994  .....``.
	defb 007h,007h,00fh,00fh,007h,007h,003h,0f1h	; 799c  ........
	defb 0c0h,0c0h,0c0h,080h,080h,080h,080h,08fh	; 79a4  ........
	defb 03ch,081h,0c3h,00fh,03fh,043h,052h,03ch	; 79ac  <...?CR<
	defb 0f1h,0f3h,0f7h,0ffh,0ffh,0ffh,018h,078h	; 79b4  .......x
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 79bc  ........
	defb 080h,081h,080h,080h,080h,080h,080h,080h	; 79c4  ........
	defb 0e0h,0e0h,0e0h,0e0h,078h,078h,078h,078h	; 79cc  ....xxxx
	defb 0e3h,0e7h,0e7h,0efh,0f8h,0e0h,084h,004h	; 79d4  ........
	defb 0f8h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79dc  ........
	defb 01fh,03fh,03fh,03fh,03fh,03fh,01fh,00fh	; 79e4  .?????..
	defb 0c0h,0e0h,0f0h,001h,001h,001h,001h,031h	; 79ec  .......1
	defb 07fh,07fh,0f8h,0f0h,0e0h,0ffh,0ffh,0feh	; 79f4  ........
	defb 003h,083h,003h,083h,083h,0ffh,01ch,07fh	; 79fc  ........
	defb 080h,07fh,0ffh,0ffh,080h,07fh,0ffh,0ffh	; 7a04  ........
	defb 078h,078h,078h,078h,080h,00eh,03fh,0ffh	; 7a0c  xxxx..?.
	defb 0ffh,0feh,0feh,0feh,00eh,0ffh,0ffh,0ffh	; 7a14  ........
	defb 0ffh,0ffh,0ffh,0ffh,0f8h,0e0h,0c0h,080h	; 7a1c  ........
	defb 0ffh,0ffh,0ffh,0ffh,007h,0ffh,0ffh,0ffh	; 7a24  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh	; 7a2c  .......?
	defb 080h,007h,007h,04ch,0ceh,0eeh,0fch,0ffh	; 7a34  ...L....
	defb 0ffh,0ffh,030h,03fh,0c7h,0f9h,0f9h,0e7h	; 7a3c  ..0?....
	defb 01fh,07fh,07fh,07fh,07fh,03fh,03fh,03fh	; 7a44  .....???
	defb 0ffh,0ffh,001h,0ffh,0ffh,0ffh,008h,0ffh	; 7a4c  ........
	defb 07fh,01fh,01fh,00fh,00fh,01fh,03fh,03fh	; 7a54  ......??
	defb 043h,0f0h,0efh,00ch,0feh,0fch,0f0h,0f8h	; 7a5c  C.......
	defb 0c0h,080h,080h,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a64  ........
	defb 0ffh,0ffh,007h,00fh,01fh,01fh,01fh,00fh	; 7a6c  ........
	defb 03fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh	; 7a74  ?.......
	defb 0f8h,0fch,0fch,0fch,0fch,0fch,003h,01fh	; 7a7c  ........
	defb 0ffh,0ffh,0ffh,0ffh,001h,00fh,070h,070h	; 7a84  ......pp
	defb 0ffh,0c0h,0e0h,0e0h,0e0h,0e0h,0f0h,0f0h	; 7a8c  ........
	defb 0ffh,0ffh,003h,003h,083h,007h,003h,0ffh	; 7a94  ........
	defb 0ffh,007h,00fh,01fh,0e0h,0c0h,080h,018h	; 7a9c  ........
	defb 0fch,0f8h,0f0h,0c0h,080h,0c0h,0c0h,0e0h	; 7aa4  ........
	defb 070h,070h,070h,070h,0c0h,078h,078h,078h	; 7aac  pppp.xxx
	defb 0f0h,0f0h,0c0h,00eh,01fh,004h,0eeh,0eeh	; 7ab4  ........
	defb 0ffh,0ffh,0ffh,0ffh,07ch,0ffh,080h,0ffh	; 7abc  ....|...
	defb 020h,0ffh,07fh,03fh,00fh,003h,0f8h,0ffh	; 7ac4   ..?....
	defb 0ffh,03fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7acc  .?......
	defb 078h,078h,078h,078h,078h,0ffh,03fh,0ffh	; 7ad4  xxxxx.?.
	defb 006h,0ffh,0ffh,0feh,0feh,0ffh,0f1h,0ffh	; 7adc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0e0h,0ffh	; 7ae4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,01fh,003h	; 7aec  ........
	defb 0feh,0fch,0fch,0f8h,0f8h,0f8h,0f8h,0f8h	; 7af4  ........
	defb 0ffh,0ffh,0ffh,03fh,027h,038h,07fh,079h	; 7afc  ...?'8.y
	defb 001h,0ffh,0ffh,0fch,0f4h,0cch,0fdh,0e7h	; 7b04  ........
	defb 0f8h,0fch,0e2h,0c0h,080h,080h,0fch,0f0h	; 7b0c  ........
	defb 0f9h,00eh,0ffh,0ffh,080h,07ch,03fh,00fh	; 7b14  .....|?.
	defb 0e7h,001h,001h,061h,001h,06ch,0f8h,0f0h	; 7b1c  ...a.l..
	defb 0e0h,0e0h,0c0h,080h,0c0h,0e0h,0f0h,0fch	; 7b24  ........
	defb 038h,007h,003h,003h,007h,007h,00fh,03fh	; 7b2c  8......?
	defb 0f0h,0f0h,0f0h,0f8h,0f9h,018h,0ffh,001h	; 7b34  ........
	defb 07fh,07fh,07fh,018h,018h,018h,018h,018h	; 7b3c  ........
	defb 0ffh,013h,013h,01ch,01fh,0ffh,07ch,0ffh	; 7b44  ......|.
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 7b4c  ........
	defb 018h,018h,018h,018h,018h,0ffh,07fh,07fh	; 7b54  ........
	defb 0feh,0feh,01ch,0f0h,0c0h,0e7h,0e7h,0e7h	; 7b5c  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f0h,0f0h,0f0h	; 7b64  ........
	defb 07fh,07fh,07fh,07fh,07fh,0ffh,0ffh,0ffh	; 7b6c  ........
	defb 0e3h,0c3h,0e3h,0c3h,0c3h,083h,083h,083h	; 7b74  ........
	defb 0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 7b7c  ........
	defb 0ffh,0ffh,007h,00fh,0ffh,07fh,01fh,080h	; 7b84  ........
	defb 083h,083h,083h,0c3h,0e1h,0e0h,080h,03fh	; 7b8c  .......?
	defb 0f8h,0f8h,0fch,01ch,0ffh,0ffh,0ffh,0ffh	; 7b94  ........
	defb 0ffh,001h,003h,007h,00fh,00fh,00fh,01fh	; 7b9c  ........
	defb 0f0h,0fch,001h,001h,0ffh,080h,0c0h,0c0h	; 7ba4  ........
	defb 0ffh,0ffh,080h,0e0h,0f8h,080h,080h,080h	; 7bac  ........
	defb 0ffh,0ffh,0feh,0fch,00fh,0c0h,0c0h,0c0h	; 7bb4  ........
	defb 0ffh,00eh,01fh,01fh,01eh,0deh,03fh,007h	; 7bbc  ......?.
	defb 0f0h,0fbh,0ffh,018h,024h,024h,03ch,099h	; 7bc4  ....$$<.
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 7bcc  ........
	defb 0ffh,0ffh,001h,007h,007h,003h,0ffh,00ch	; 7bd4  ........
	defb 01fh,07fh,0feh,0ffh,0ffh,0feh,001h,0ffh	; 7bdc  ........
	defb 00fh,001h,0feh,0ffh,003h,00fh,03fh,0c0h	; 7be4  ......?.
	defb 080h,080h,078h,01fh,080h,080h,080h,080h	; 7bec  ..x.....
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 7bf4  ........
	defb 007h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7bfc  ........
	defb 004h,01eh,003h,043h,043h,0e7h,07ch,080h	; 7c04  ...CC.|.
	defb 0e0h,0e0h,0c0h,0c0h,0c1h,080h,0ffh,0ffh	; 7c0c  ........
	defb 01eh,03fh,03fh,03fh,03fh,01fh,003h,0fch	; 7c14  .????...
	defb 003h,08fh,0ffh,0ffh,0ffh,0ffh,080h,07ch	; 7c1c  .......|
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0ffh,0ffh	; 7c24  ........
	defb 080h,080h,080h,081h,081h,081h,0ffh,001h	; 7c2c  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0ffh,0ffh	; 7c34  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,00fh,003h,0c0h	; 7c3c  ........
	defb 0feh,0c0h,0ech,0ech,0ech,0e8h,0e0h,00fh	; 7c44  ........
	defb 00ch,00ch,0ffh,008h,001h,001h,003h,0ffh	; 7c4c  ........
	defb 0c0h,0f0h,041h,001h,084h,018h,030h,086h	; 7c54  ..A...0.
	defb 00fh,003h,001h,0e7h,043h,043h,003h,003h	; 7c5c  ....CC..
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 7c64  ........
	defb 0ffh,0ffh,0ffh,008h,018h,01eh,018h,008h	; 7c6c  ........
	defb 020h,021h,04eh,080h,0ffh,0c2h,0f3h,0f0h	; 7c74   !N.....
	defb 007h,01fh,003h,0bfh,07fh,0ffh,0ffh,0efh	; 7c7c  ........
	defb 07fh,0ffh,0ffh,0ffh,07fh,07fh,07fh,03fh	; 7c84  .......?
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 7c8c  ........
	defb 0dfh,0dfh,0dfh,0dfh,0dfh,0efh,0efh,0efh	; 7c94  ........
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,0f0h,0f0h	; 7c9c  ........
	defb 0ffh,0ffh,001h,001h,003h,003h,007h,007h	; 7ca4  ........
	defb 007h,0fbh,0fbh,0fdh,0fdh,0feh,0feh,0e0h	; 7cac  ........
	defb 0f7h,0f7h,0fbh,0fdh,0fdh,0fdh,0feh,07eh	; 7cb4  .......~
	defb 0f0h,0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,007h	; 7cbc  ........
	defb 0ffh,003h,007h,00fh,00fh,00fh,007h,0f0h	; 7cc4  ........
	defb 0ffh,0f0h,0f0h,0e0h,0c0h,0c0h,0feh,07eh	; 7ccc  .......~
	defb 0e0h,0e0h,0c0h,0c0h,01fh,01fh,00fh,007h	; 7cd4  ........
	defb 07eh,07eh,0fch,0fch,0f8h,0f8h,0f8h,0f8h	; 7cdc  ~~......
	defb 067h,067h,003h,001h,0ffh,0ffh,0ffh,02ch	; 7ce4  gg.....,
	defb 0ffh,001h,007h,01fh,01fh,0e0h,0ffh,0ffh	; 7cec  ........
	defb 0fch,0fch,0fch,0fch,0f8h,0ffh,0ffh,0ffh	; 7cf4  ........
	defb 007h,003h,001h,0ffh,0ffh,0ffh,0ffh,0ffh	; 7cfc  ........
	defb 0f8h,0fch,0fch,07eh,0ffh,0ffh,0ffh,0ffh	; 7d04  ...~....
	defb 00ch,0ffh,0ffh,001h,003h,0ffh,0ffh,0ffh	; 7d0c  ........
	defb 080h,0ffh,0ffh,038h,040h,080h,087h,020h	; 7d14  ...8@.. 
	defb 001h,00fh,07fh,0f3h,0e1h,061h,021h,001h	; 7d1c  .....a!.
	defb 0ffh,07fh,03fh,03fh,01fh,01fh,01fh,01fh	; 7d24  ..??....
	defb 0feh,0ffh,084h,078h,0ffh,0ffh,0ffh,0f0h	; 7d2c  ...x....
	defb 001h,001h,007h,0e7h,0dfh,03fh,0ffh,0ffh	; 7d34  .....?..
	defb 03fh,07fh,0ffh,00fh,0c0h,080h,0ffh,0ffh	; 7d3c  ?.......
	defb 0c0h,080h,080h,080h,080h,080h,080h,080h	; 7d44  ........
	defb 0ffh,0ffh,07fh,07fh,07fh,07fh,09fh,0ffh	; 7d4c  ........
	defb 030h,030h,0ffh,0ffh,0ffh,080h,0c0h,0dfh	; 7d54  00......
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,01fh,01fh,01fh	; 7d5c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0f8h,0f8h,0ffh	; 7d64  ........
	defb 0dfh,021h,03fh,03fh,03fh,01fh,01fh,00fh	; 7d6c  .!???...
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 7d74  ????????
	defb 0ffh,0ffh,0ffh,0ffh,0dfh,018h,097h,0cfh	; 7d7c  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7d84  ........
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 7d8c  ????????
	defb 08fh,01fh,0efh,0efh,0efh,0efh,0c7h,0c7h	; 7d94  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7d9c  ........
	defb 01fh,01fh,01fh,00fh,00fh,00fh,00fh,00fh	; 7da4  ........
	defb 0c3h,0c3h,0c3h,0c3h,0c3h,0c3h,0c3h,0c3h	; 7dac  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7db4  ........
	defb 00fh,00fh,01fh,03fh,0ffh,007h,0ffh,0ffh	; 7dbc  ...?....
	defb 0c3h,0c3h,0c3h,0c3h,03ch,0c3h,0c3h,001h	; 7dc4  ....<...
	defb 0f8h,0f8h,0f8h,007h,003h,0fch,0fch,0f8h	; 7dcc  ........

; ----------------------------------------------------------------------
; DATOS dibujos_ganadores: 64 caracteres
;   0x7dd4..0x7fd4  (512 bytes)
DATA_dibujos_ganadores:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0f8h	; 7dd4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0c0h,0ffh,0ffh	; 7ddc  ........
	defb 0f8h,0f0h,0f0h,0e0h,0e0h,0e0h,01fh,01fh	; 7de4  ........
	defb 01fh,007h,001h,0e0h,0fch,07ch,07ch,038h	; 7dec  .....||8
	defb 0f0h,0e0h,0c0h,0fch,0fch,0fch,0fch,0f8h	; 7df4  ........
	defb 0ffh,0ffh,0ffh,0ffh,018h,0ffh,0bch,05bh	; 7dfc  .......[
	defb 00fh,007h,0c3h,0e3h,079h,0f9h,0f9h,07ah	; 7e04  ....y..z
	defb 0ffh,001h,003h,007h,007h,007h,007h,007h	; 7e0c  ........
	defb 0f8h,0f8h,0f9h,0f9h,0f8h,0fch,0feh,0ffh	; 7e14  ........
	defb 038h,038h,0ffh,0ffh,007h,03eh,01ch,01fh	; 7e1c  88...>..
	defb 0fah,0fdh,07dh,07bh,0fbh,0fbh,0f7h,0cfh	; 7e24  ..}{....
	defb 007h,007h,00fh,00fh,00fh,01fh,01fh,03fh	; 7e2c  .......?
	defb 0ffh,0ffh,0fch,0f8h,0f0h,0e0h,0e0h,0c0h	; 7e34  ........
	defb 00fh,0ffh,03ch,07eh,080h,080h,080h,080h	; 7e3c  ..<~....
	defb 03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7e44  ?.......
	defb 03fh,03fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; 7e4c  ????....
	defb 03eh,03eh,07fh,07fh,001h,079h,039h,001h	; 7e54  >>...y9.
	defb 03fh,03fh,03fh,0ffh,01fh,007h,09fh,07fh	; 7e5c  ???.....
	defb 072h,072h,072h,0ffh,0ffh,0fch,0fch,0f8h	; 7e64  rrr.....
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; 7e6c  ........
	defb 07fh,07fh,03dh,001h,001h,001h,001h,0ffh	; 7e74  ..=.....
	defb 03fh,00fh,003h,061h,01fh,004h,0ffh,007h	; 7e7c  ?..a....
	defb 0c6h,0fch,0e0h,08eh,0f8h,0e0h,0c0h,003h	; 7e84  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; 7e8c  ........
	defb 0ffh,0ffh,0ffh,001h,001h,001h,001h,001h	; 7e94  ........
	defb 007h,007h,007h,0ffh,0ffh,0f0h,0e0h,0c2h	; 7e9c  ........
	defb 07fh,07fh,03fh,03fh,03fh,01fh,00fh,00fh	; 7ea4  ..???...
	defb 080h,080h,080h,080h,080h,0c0h,0e0h,0f0h	; 7eac  ........
	defb 001h,001h,001h,007h,00fh,00fh,0f0h,0ffh	; 7eb4  ........
	defb 0c2h,0c2h,0c0h,0e0h,0f8h,0ffh,0ffh,0ffh	; 7ebc  ........
	defb 007h,007h,003h,003h,001h,0ffh,0e0h,0ffh	; 7ec4  ........
	defb 0f8h,0fch,0feh,07eh,007h,01fh,0ffh,081h	; 7ecc  ...~....
	defb 0ffh,0ffh,081h,030h,030h,0ffh,0ffh,0ffh	; 7ed4  ...00...
	defb 0f0h,0c0h,080h,0feh,0e7h,0c3h,0c2h,0c2h	; 7edc  ........
	defb 003h,08fh,002h,0ffh,021h,018h,08ch,0cch	; 7ee4  ....!...
	defb 0ffh,0ffh,07fh,07fh,07fh,07fh,07fh,07fh	; 7eec  ........
	defb 0ffh,0ffh,001h,081h,0ffh,001h,07ch,07ch	; 7ef4  ......||
	defb 0c0h,0e0h,0f8h,0e3h,0f3h,0ffh,030h,070h	; 7efc  ......0p
	defb 004h,004h,080h,07eh,0ffh,0ffh,0c2h,0f7h	; 7f04  ...~....
	defb 07fh,07fh,0ffh,0ffh,07fh,003h,001h,021h	; 7f0c  .......!
	defb 0feh,0feh,0feh,0feh,0fdh,0ffh,07eh,0c0h	; 7f14  ......~.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,08fh,00fh,0f7h	; 7f1c  ........
	defb 0ffh,020h,0ffh,0feh,0f6h,0f7h,0ceh,0feh	; 7f24  . ......
	defb 001h,001h,001h,001h,003h,003h,003h,007h	; 7f2c  ........
	defb 0feh,0feh,0ffh,0ffh,0ffh,0ffh,0feh,0feh	; 7f34  ........
	defb 0ffh,07fh,07fh,07fh,007h,007h,0ffh,0ffh	; 7f3c  ........
	defb 004h,00ch,0ffh,0ffh,0feh,0feh,0ffh,0dfh	; 7f44  ........
	defb 07fh,07fh,07fh,07fh,07fh,07fh,03fh,03fh	; 7f4c  ......??
	defb 001h,001h,001h,001h,001h,001h,003h,003h	; 7f54  ........
	defb 0ffh,0ffh,0ffh,0f1h,0feh,0ffh,0ffh,0ffh	; 7f5c  ........
	defb 0dfh,0dfh,0ffh,0fdh,0f3h,0cfh,0bfh,09fh	; 7f64  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0e0h,0e0h,0e0h	; 7f6c  ........
	defb 003h,003h,003h,007h,007h,007h,007h,007h	; 7f74  ........
	defb 0ffh,0fch,0feh,0fch,0f8h,0f8h,0f0h,0f0h	; 7f7c  ........
	defb 0ffh,07fh,07fh,03fh,03fh,03fh,01fh,01fh	; 7f84  ...???..
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0e0h,0e0h	; 7f8c  ........
	defb 00fh,01fh,01fh,03fh,03fh,03fh,03fh,03fh	; 7f94  ...?????
	defb 0e0h,0c0h,0c0h,080h,0ffh,0ffh,0ffh,0ffh	; 7f9c  ........
	defb 00fh,00fh,00fh,007h,007h,007h,003h,003h	; 7fa4  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0f0h	; 7fac  ........
	defb 03fh,03fh,07fh,07fh,0ffh,0e1h,0ffh,07fh	; 7fb4  ??......
	defb 0ffh,0ffh,0ffh,0ffh,080h,080h,080h,0ffh	; 7fbc  ........
	defb 003h,003h,003h,003h,003h,003h,0ffh,03fh	; 7fc4  .......?
	defb 0f0h,0f0h,0f8h,0feh,0e3h,0ffh,001h,0ffh	; 7fcc  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_jab_abajo: 12 caracteres
;   0x7fd4..0x8034  (96 bytes)
DATA_golpe_1_jab_abajo:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7fd4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f0h,080h	; 7fdc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,01fh	; 7fe4  ........
	defb 0feh,0fch,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h	; 7fec  ........
	defb 0ffh,0ffh,0ffh,0ffh,00ch,048h,0deh,0dfh	; 7ff4  .....H..
	defb 007h,003h,001h,0ffh,0ffh,0f8h,032h,0feh	; 7ffc  ......2.
	defb 0f0h,0f0h,0f8h,0f8h,0f8h,0fch,0feh,0fch	; 8004  ........
	defb 003h,003h,0ffh,03fh,01fh,03fh,07fh,0e0h	; 800c  ...?.?..
	defb 033h,033h,0ffh,009h,021h,003h,007h,03eh	; 8014  33..!..>
	defb 0f8h,0e0h,0c0h,0c0h,0c0h,0e0h,0f0h,0f0h	; 801c  ........
	defb 0c0h,0c0h,003h,047h,047h,003h,0ffh,0e0h	; 8024  ...GG...
	defb 01fh,00fh,00fh,00dh,00eh,01eh,01fh,03fh	; 802c  .......?

; ----------------------------------------------------------------------
; DATOS golpe_1_upper_abajo_sale: 32 caracteres
;   0x8034..0x8134  (256 bytes)
DATA_golpe_1_upper_abajo_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8034  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 803c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8044  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 804c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 8054  ........
	defb 0ffh,0f8h,0e0h,0c0h,080h,0ffh,0ffh,060h	; 805c  .......`
	defb 0ffh,00fh,003h,001h,0ffh,0ffh,0ffh,0ffh	; 8064  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh,03fh	; 806c  ......??
	defb 0feh,0feh,0feh,001h,0ffh,0ffh,0ffh,0feh	; 8074  ........
	defb 0e1h,0f3h,0f3h,07fh,03fh,01fh,0ffh,0ffh	; 807c  ....?...
	defb 080h,0cdh,08ch,08ch,073h,006h,0ffh,0ffh	; 8084  ....s...
	defb 07fh,0ffh,0ffh,0ffh,0ffh,0c1h,0ffh,0ffh	; 808c  ........
	defb 0feh,0fch,0fch,0f8h,0f8h,0f0h,0f0h,0f0h	; 8094  ........
	defb 0f7h,0fbh,0fch,060h,0e0h,0c0h,0ffh,0efh	; 809c  ...`....
	defb 0f7h,0feh,0fch,002h,0ffh,00ch,01eh,03eh	; 80a4  .......>
	defb 00ch,01eh,01eh,00ch,0ffh,081h,0c3h,07fh	; 80ac  ........
	defb 01fh,01fh,01fh,01fh,03fh,03fh,03fh,00ch	; 80b4  ....???.
	defb 0dfh,0dfh,0bfh,0bfh,0bfh,040h,070h,07fh	; 80bc  .....@p.
	defb 01eh,00ch,0ffh,0ffh,0ffh,001h,007h,0ffh	; 80c4  ........
	defb 080h,080h,080h,080h,080h,080h,080h,0c0h	; 80cc  ........
	defb 01ch,07fh,07fh,0ffh,01eh,03fh,03fh,03fh	; 80d4  .....???
	defb 07fh,060h,060h,060h,060h,060h,060h,060h	; 80dc  .```````
	defb 0fch,018h,0f8h,0f0h,0c0h,0ffh,0ffh,0fch	; 80e4  ........
	defb 01eh,01fh,03fh,03fh,07fh,07fh,001h,0ffh	; 80ec  ..??....
	defb 01eh,00ch,07fh,001h,001h,003h,003h,003h	; 80f4  ........
	defb 070h,07fh,080h,0ffh,0ffh,0feh,0fch,0f8h	; 80fc  p.......
	defb 0e0h,0c0h,080h,080h,0ffh,001h,001h,003h	; 8104  ........
	defb 0ffh,0feh,0feh,0fch,0fch,0f8h,0f8h,0ffh	; 810c  ........
	defb 007h,007h,00fh,00fh,01fh,01fh,007h,0f8h	; 8114  ........
	defb 0f0h,0f0h,0e0h,0e0h,0f0h,0fch,0fch,003h	; 811c  ........
	defb 003h,007h,007h,003h,0ffh,0c0h,003h,0ffh	; 8124  ........
	defb 01ch,0ffh,0fch,080h,0ffh,03fh,0ffh,0ffh	; 812c  .....?..

; ----------------------------------------------------------------------
; DATOS golpe_1_upper_abajo_llega: 24 caracteres
;   0x8134..0x81f4  (192 bytes)
DATA_golpe_1_upper_abajo_llega:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 8134  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,083h,0ffh	; 813c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8144  ........
	defb 0fch,0f8h,0f0h,0f0h,0e0h,0e0h,0e0h,0e0h	; 814c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,002h,002h,003h	; 8154  ........
	defb 077h,007h,00fh,00fh,01fh,01fh,01fh,01fh	; 815c  w.......
	defb 0e0h,0f0h,0f0h,0f8h,0f8h,0fch,080h,031h	; 8164  .......1
	defb 003h,002h,001h,001h,003h,00fh,007h,003h	; 816c  ........
	defb 01fh,00fh,00fh,01fh,01fh,03fh,0ffh,0ffh	; 8174  .....?..
	defb 003h,077h,0f7h,0efh,0efh,0dfh,0dfh,080h	; 817c  .w......
	defb 0feh,0ffh,00eh,01fh,00fh,003h,0dfh,0e7h	; 8184  ........
	defb 0ffh,07fh,038h,0ffh,0ffh,0ffh,0ffh,0ffh	; 818c  ..8.....
	defb 03fh,03fh,03fh,03fh,03fh,07fh,07fh,07fh	; 8194  ?????...
	defb 0f8h,0ffh,0ffh,0ffh,0ffh,0efh,0efh,0ffh	; 819c  ........
	defb 0f8h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 81a4  ........
	defb 07fh,07fh,07fh,07fh,07fh,07fh,03fh,03fh	; 81ac  ......??
	defb 070h,070h,070h,070h,070h,070h,070h,070h	; 81b4  pppppppp
	defb 0f0h,0f0h,0f0h,0f8h,0fch,0feh,007h,01fh	; 81bc  ........
	defb 01fh,01fh,01fh,007h,003h,007h,00fh,00fh	; 81c4  ........
	defb 070h,070h,070h,0feh,0feh,0feh,0feh,0feh	; 81cc  ppp.....
	defb 07fh,003h,007h,0ffh,0ffh,07fh,0ffh,0feh	; 81d4  ........
	defb 01fh,01fh,03fh,07fh,07eh,03fh,00fh,0e0h	; 81dc  ..?.~?..
	defb 0fch,0f1h,0c1h,001h,003h,083h,080h,003h	; 81e4  ........
	defb 0fch,0fch,0f8h,0f8h,0feh,00eh,0ffh,0ffh	; 81ec  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_directo_abajo_sale: 32 caracteres
;   0x81f4..0x82f4  (256 bytes)
DATA_golpe_1_directo_abajo_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 81f4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0e0h,080h,0ffh	; 81fc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,03fh,00fh,007h	; 8204  .....?..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 820c  ........
	defb 0feh,0fch,0fch,0fch,0f8h,0f8h,0f8h,0f8h	; 8214  ........
	defb 0ffh,0ffh,011h,014h,0bfh,001h,003h,0ffh	; 821c  ........
	defb 003h,001h,080h,060h,030h,060h,033h,007h	; 8224  ...`0`3.
	defb 0ffh,0ffh,0ffh,07fh,07fh,0ffh,0ffh,0ffh	; 822c  ........
	defb 0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0feh	; 8234  ........
	defb 00eh,00eh,0ffh,0feh,0cfh,003h,001h,038h	; 823c  .......8
	defb 037h,007h,0e7h,0e7h,00fh,00fh,01fh,03fh	; 8244  7......?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 824c  ........
	defb 0feh,0feh,0f8h,0fah,0fah,0f8h,0f8h,0feh	; 8254  ........
	defb 07ch,07ch,07ch,038h,0ffh,0ffh,0ffh,003h	; 825c  |||8....
	defb 01fh,076h,078h,07ch,07ch,0feh,0feh,0ffh	; 8264  .vx||...
	defb 00fh,007h,007h,007h,007h,007h,00fh,03fh	; 826c  .......?
	defb 00fh,00fh,00fh,01fh,03fh,03fh,03fh,03fh	; 8274  ....????
	defb 0ffh,0dch,0dch,0dch,0f0h,0c0h,0c0h,0c0h	; 827c  ........
	defb 0ffh,060h,060h,060h,0ffh,0ffh,0e0h,0fch	; 8284  .```....
	defb 0ffh,0ffh,0ffh,0ffh,080h,080h,080h,0f8h	; 828c  ........
	defb 03fh,03fh,03fh,01fh,00fh,00fh,00fh,00fh	; 8294  ???.....
	defb 0e0h,07ch,01fh,003h,0ffh,0ffh,0ffh,0feh	; 829c  .|......
	defb 003h,007h,0f8h,0f8h,00fh,00fh,00fh,003h	; 82a4  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0feh,0fch	; 82ac  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; 82b4  ........
	defb 0fch,0fch,0f8h,0f0h,0f0h,0f0h,0f0h,0f0h	; 82bc  ........
	defb 003h,003h,003h,003h,003h,003h,001h,0ffh	; 82c4  ........
	defb 0fch,0fch,0fch,0fch,03fh,003h,0ffh,0ffh	; 82cc  ....?...
	defb 007h,007h,007h,00fh,00fh,00fh,0fch,0ffh	; 82d4  ........
	defb 0f0h,0f0h,0f8h,00fh,003h,0ffh,0ffh,0ffh	; 82dc  ........
	defb 0ffh,0ffh,0ffh,0ffh,080h,03eh,00fh,0ffh	; 82e4  .....>..
	defb 0ffh,0ffh,0ffh,0ffh,09fh,007h,0ffh,0ffh	; 82ec  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_directo_abajo_llega: 24 caracteres
;   0x82f4..0x83b4  (192 bytes)
DATA_golpe_1_directo_abajo_llega:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 82f4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 82fc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8304  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 830c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,0c0h,080h,0ffh	; 8314  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,007h,003h,003h	; 831c  ........
	defb 0ffh,0ffh,0feh,0feh,0feh,0feh,083h,007h	; 8324  ........
	defb 0ffh,0ffh,003h,007h,00fh,00fh,079h,00fh	; 832c  ......y.
	defb 001h,001h,001h,0ffh,060h,0f0h,0d8h,088h	; 8334  ....`...
	defb 03dh,0fbh,0f7h,0f7h,0efh,0efh,0e0h,0c0h	; 833c  =.......
	defb 001h,0ffh,0ffh,0ffh,0ffh,0f8h,0ffh,0ffh	; 8344  ........
	defb 0ffh,030h,0ffh,0ffh,0ffh,03fh,07fh,07fh	; 834c  .0...?..
	defb 03fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; 8354  ?.......
	defb 0ffh,073h,073h,073h,0ffh,006h,006h,006h	; 835c  .sss....
	defb 080h,0c0h,0c0h,0c0h,0e0h,0e0h,0e0h,0e0h	; 8364  ........
	defb 07fh,07fh,03fh,01fh,03fh,03fh,01fh,01fh	; 836c  ..?.??..
	defb 006h,003h,003h,003h,03ch,01eh,0ffh,08fh	; 8374  ....<...
	defb 0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h,0f0h	; 837c  ........
	defb 01fh,01fh,01fh,03fh,03fh,03fh,03fh,07fh	; 8384  ...????.
	defb 08fh,08fh,08fh,08fh,09fh,09fh,03fh,03fh	; 838c  ......??
	defb 0f0h,0e0h,0e0h,0c0h,0c0h,080h,080h,0ffh	; 8394  ........
	defb 07fh,07fh,001h,0ffh,07fh,001h,0feh,0ffh	; 839c  ........
	defb 07fh,07fh,003h,00fh,0ffh,0ffh,0ffh,0ffh	; 83a4  ........
	defb 0ffh,080h,0e0h,0f0h,0f0h,0f0h,003h,0ffh	; 83ac  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_jab_arriba: 12 caracteres
;   0x83b4..0x8414  (96 bytes)
DATA_golpe_1_jab_arriba:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 83b4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,080h,0ffh,0ffh	; 83bc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,01fh,003h,001h	; 83c4  ........
	defb 0feh,0fch,0fch,0feh,0feh,0feh,0feh,0feh	; 83cc  ........
	defb 0ffh,0ffh,01fh,06fh,051h,07fh,00eh,0f1h	; 83d4  ...oQ...
	defb 0ffh,0f0h,0e1h,0cdh,0fdh,018h,0e7h,0e6h	; 83dc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0f8h,0e0h	; 83e4  ........
	defb 0ffh,07fh,03fh,07fh,0c3h,080h,0ffh,00eh	; 83ec  ..?.....
	defb 09eh,0feh,062h,0fdh,0fbh,0f7h,07bh,03dh	; 83f4  ..b...{=
	defb 0c0h,0c0h,080h,0fdh,0fdh,0fdh,07ch,0f0h	; 83fc  ......|.
	defb 01eh,03fh,03eh,01eh,0ffh,0ffh,0c3h,0ffh	; 8404  .?>.....
	defb 03eh,03eh,03fh,03fh,07fh,0ffh,0ffh,0ffh	; 840c  >>??....

; ----------------------------------------------------------------------
; DATOS dibujos_sin_uso: 12 caracteres: otras piernas para el JAB del 1;
;   ninguna direccion de carga las alcanza
;   0x8414..0x8474  (96 bytes)
DATA_dibujos_sin_uso:
	defb 00fh,00fh,00fh,01fh,03fh,03fh,03fh,03fh	; 8414  ....????
	defb 0ffh,07bh,07bh,07bh,0f0h,0f0h,0e0h,0e0h	; 841c  .{{{....
	defb 0ffh,010h,010h,010h,0ffh,0ffh,0e0h,0e0h	; 8424  ........
	defb 03fh,03fh,03fh,03fh,01fh,01fh,01fh,01fh	; 842c  ????....
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e2h,0e2h	; 8434  ........
	defb 0c0h,0feh,0feh,0fch,0fch,0f8h,0fch,0fch	; 843c  ........
	defb 001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,001h	; 8444  ........
	defb 001h,001h,07fh,03fh,01fh,03fh,018h,018h	; 844c  ...?.?..
	defb 0f0h,0f0h,0e0h,0c0h,0e0h,0e0h,0e0h,0c0h	; 8454  ........
	defb 001h,001h,0ffh,0ffh,0ffh,0ffh,0fch,0ffh	; 845c  ........
	defb 018h,018h,018h,01fh,01fh,01fh,0ffh,0ffh	; 8464  ........
	defb 0c0h,080h,080h,0f0h,0f8h,0f8h,00fh,0ffh	; 846c  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_upper_arriba_sale: 32 caracteres
;   0x8474..0x8574  (256 bytes)
DATA_golpe_1_upper_arriba_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8474  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 847c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8484  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 848c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8494  ........
	defb 0fch,0e0h,0c0h,080h,080h,0ffh,006h,099h	; 849c  ........
	defb 01fh,003h,0ffh,0ffh,0ffh,0ffh,0ffh,0c0h	; 84a4  ........
	defb 0ffh,0ffh,0ffh,07fh,03fh,01fh,01fh,03fh	; 84ac  ....?..?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 84b4  ........
	defb 0d4h,0dfh,001h,001h,03fh,03fh,0e0h,0f0h	; 84bc  ....??..
	defb 07dh,03eh,03eh,0c1h,0fbh,0ffh,008h,0e7h	; 84c4  }>>.....
	defb 07fh,03fh,03fh,07fh,07fh,07fh,0ffh,03fh	; 84cc  .??....?
	defb 0ffh,0ffh,0feh,0fch,0f8h,0f0h,0f0h,0e0h	; 84d4  ........
	defb 084h,0fch,060h,0f0h,0e0h,040h,0ffh,0ffh	; 84dc  ..`..@..
	defb 0feh,079h,087h,0ffh,0ffh,0ffh,0ffh,0ffh	; 84e4  .y......
	defb 03fh,00fh,047h,021h,0c0h,0c4h,0c0h,0e0h	; 84ec  ?.G!....
	defb 03fh,03fh,03fh,03fh,01fh,00fh,007h,003h	; 84f4  ????....
	defb 0f8h,0e0h,080h,003h,003h,040h,040h,040h	; 84fc  .....@@@
	defb 07fh,01fh,00fh,08fh,08fh,00fh,00fh,01fh	; 8504  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0f0h,0f8h,0fch	; 850c  ........
	defb 001h,003h,003h,001h,001h,001h,001h,003h	; 8514  ........
	defb 0ffh,0e0h,0ffh,005h,07ch,007h,004h,0ffh	; 851c  ....|...
	defb 01fh,013h,021h,080h,001h,081h,003h,0e0h	; 8524  ..!.....
	defb 00fh,03fh,07fh,0ffh,0feh,0feh,0feh,0feh	; 852c  .?......
	defb 003h,003h,003h,007h,007h,007h,00fh,00fh	; 8534  ........
	defb 080h,080h,0ffh,0feh,0fch,0f8h,0f0h,0e0h	; 853c  ........
	defb 0c1h,081h,001h,001h,003h,003h,003h,0ffh	; 8544  ........
	defb 0fch,0fch,0f8h,0f8h,0f8h,0fch,01eh,0ffh	; 854c  ........
	defb 01fh,01fh,03fh,03fh,07fh,007h,01ch,07fh	; 8554  ..??....
	defb 0c0h,080h,0ffh,0ffh,080h,0c0h,0c0h,080h	; 855c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,003h,00fh,0ffh	; 8564  ........
	defb 03eh,0ffh,0ffh,08bh,07fh,0ffh,0ffh,0ffh	; 856c  >.......

; ----------------------------------------------------------------------
; DATOS golpe_1_upper_arriba_llega: 24 caracteres
;   0x8574..0x8634  (192 bytes)
DATA_golpe_1_upper_arriba_llega:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8574  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f0h	; 857c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh	; 8584  .......?
	defb 0ffh,0ffh,0ffh,0feh,0feh,0fch,0fch,0fch	; 858c  ........
	defb 0c0h,080h,0ffh,0ffh,0ffh,038h,04ch,074h	; 8594  .....8Lt
	defb 007h,001h,0ffh,00ch,03ch,003h,003h,0f3h	; 859c  ....<...
	defb 0fch,0fch,0feh,0feh,0ffh,0ffh,0ffh,0feh	; 85a4  ........
	defb 047h,067h,03fh,003h,03fh,0feh,00eh,01fh	; 85ac  Gg?.?...
	defb 0f3h,00ch,001h,0f9h,0e7h,01fh,01eh,03ch	; 85b4  .......<
	defb 0fch,0fch,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h	; 85bc  ........
	defb 01fh,00ch,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 85c4  ........
	defb 0ffh,0ffh,0feh,0f0h,08ch,0fch,001h,001h	; 85cc  ........
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 85d4  ........
	defb 0ffh,0c0h,0f8h,0ffh,007h,0ffh,0c0h,0c0h	; 85dc  ........
	defb 0feh,01fh,0e0h,0fch,0f0h,080h,0ffh,0ffh	; 85e4  ........
	defb 01fh,00fh,007h,00fh,00fh,00fh,007h,007h	; 85ec  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,003h,0ffh	; 85f4  ........
	defb 0ffh,001h,003h,00fh,03fh,0ffh,0feh,07eh	; 85fc  ....?..~
	defb 007h,00fh,00fh,00fh,01fh,01fh,03fh,03fh	; 8604  ......??
	defb 0ffh,0feh,0fch,0fch,0f8h,0f1h,0e1h,0c3h	; 860c  ........
	defb 07eh,0feh,0feh,0feh,0feh,0feh,0fch,0fch	; 8614  ~.......
	defb 07fh,07fh,07eh,0feh,0ffh,00eh,01eh,07fh	; 861c  ..~.....
	defb 083h,007h,007h,007h,003h,0ffh,080h,0c0h	; 8624  ........
	defb 0f8h,0feh,00eh,002h,0ffh,001h,03fh,0ffh	; 862c  ......?.

; ----------------------------------------------------------------------
; DATOS golpe_1_directo_arriba_sale: 32 caracteres
;   0x8634..0x8734  (256 bytes)
DATA_golpe_1_directo_arriba_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 8634  ........
	defb 0ffh,0ffh,0ffh,0ffh,0e0h,080h,0ffh,0ffh	; 863c  ........
	defb 0ffh,0ffh,0ffh,0ffh,03fh,00fh,007h,003h	; 8644  ....?...
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 864c  ........
	defb 0fch,0fch,0fch,0f8h,0f8h,0f8h,0f8h,0f8h	; 8654  ........
	defb 001h,007h,01ch,0bfh,003h,003h,0e3h,081h	; 865c  ........
	defb 001h,0e0h,070h,030h,060h,033h,007h,037h	; 8664  ..p0`3.7
	defb 0ffh,0ffh,07fh,07fh,0ffh,0ffh,0ffh,07fh	; 866c  ........
	defb 0fch,07ch,0fdh,0fch,0fch,080h,0c0h,0c0h	; 8674  .|......
	defb 0ffh,00ch,01eh,008h,0ffh,0ffh,001h,083h	; 867c  ........
	defb 007h,047h,007h,077h,07fh,0e0h,0c0h,082h	; 8684  .G.w....
	defb 0ffh,0ffh,0ffh,07fh,03fh,03fh,03fh,03fh	; 868c  ....????
	defb 0e0h,0f0h,0f8h,0fch,0fch,0fch,0f8h,0f8h	; 8694  ........
	defb 0ffh,0ffh,0ffh,001h,003h,001h,0ffh,0ffh	; 869c  ........
	defb 080h,080h,080h,0c0h,003h,001h,001h,0ffh	; 86a4  ........
	defb 03fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 86ac  ?.......
	defb 007h,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 86b4  ........
	defb 0ffh,0dch,0dch,0dch,0f0h,038h,038h,038h	; 86bc  .....888
	defb 0ffh,060h,060h,060h,0ffh,0ffh,0c0h,0c0h	; 86c4  .```....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 86cc  ........
	defb 00fh,00fh,00fh,00fh,00fh,007h,007h,007h	; 86d4  ........
	defb 038h,038h,038h,038h,038h,038h,078h,078h	; 86dc  888888xx
	defb 080h,001h,003h,007h,00fh,00fh,00fh,007h	; 86e4  ........
	defb 080h,0e0h,0f0h,0f0h,0f8h,0f8h,0f8h,0fch	; 86ec  ........
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 86f4  ........
	defb 003h,0feh,0fch,0fch,0fch,0f8h,0f0h,0f0h	; 86fc  ........
	defb 007h,003h,003h,003h,003h,003h,003h,001h	; 8704  ........
	defb 0fch,0fch,0fch,0fch,0feh,003h,0c0h,080h	; 870c  ........
	defb 003h,007h,007h,007h,007h,007h,0fch,0ffh	; 8714  ........
	defb 0f0h,0f0h,0f8h,00fh,003h,0ffh,0ffh,0ffh	; 871c  ........
	defb 0ffh,0ffh,0ffh,0ffh,080h,03eh,00fh,0ffh	; 8724  .....>..
	defb 0ffh,0ffh,0ffh,0ffh,09fh,007h,0ffh,0ffh	; 872c  ........

; ----------------------------------------------------------------------
; DATOS golpe_1_directo_arriba_llega: 24 caracteres
;   0x8734..0x87f4  (192 bytes)
DATA_golpe_1_directo_arriba_llega:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8734  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 873c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8744  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 874c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0f8h,0e0h,0c0h	; 8754  ........
	defb 0ffh,0ffh,0ffh,0ffh,00fh,003h,001h,01fh	; 875c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch	; 8764  ........
	defb 080h,003h,00fh,03fh,07fh,0ffh,0ffh,0ffh	; 876c  ...?....
	defb 0ffh,01ch,03eh,01ch,0ffh,0ffh,0ffh,0f8h	; 8774  ..>.....
	defb 0fch,0f8h,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h	; 877c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8784  ........
	defb 0c0h,0f8h,0f8h,0fch,0fch,0fch,003h,003h	; 878c  ........
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 8794  ........
	defb 0b8h,0b8h,0b8h,0f0h,038h,038h,038h,038h	; 879c  ....8888
	defb 0fch,0fch,0fch,0f8h,0f8h,0f8h,0f8h,0f8h	; 87a4  ........
	defb 01fh,01fh,00fh,007h,007h,007h,007h,003h	; 87ac  ........
	defb 038h,038h,038h,038h,038h,078h,086h,0fch	; 87b4  88888x..
	defb 0fch,0fch,0fch,0feh,01eh,03fh,07fh,07fh	; 87bc  .....?..
	defb 007h,007h,007h,007h,00fh,01fh,01fh,03fh	; 87c4  .......?
	defb 0fch,0fch,0fch,0f8h,0f8h,0f0h,0e1h,0c1h	; 87cc  ........
	defb 0ffh,0ffh,0ffh,0feh,0feh,0feh,0fch,0fch	; 87d4  ........
	defb 07fh,07fh,0feh,01fh,00fh,007h,01fh,0ffh	; 87dc  ........
	defb 083h,007h,007h,007h,081h,0c0h,0c0h,0ffh	; 87e4  ........
	defb 0fch,0f8h,0f8h,0fch,00fh,07fh,0ffh,0ffh	; 87ec  ........

; ----------------------------------------------------------------------
; DATOS golpe_2_jab_abajo: 12 caracteres
;   0x87f4..0x8854  (96 bytes)
DATA_golpe_2_jab_abajo:
	defb 0ffh,0c0h,0f8h,0c0h,001h,00dh,030h,080h	; 87f4  ......0.
	defb 0ffh,00fh,003h,001h,0ffh,0e7h,0c3h,043h	; 87fc  .......C
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh	; 8804  ........
	defb 080h,0c3h,010h,0ffh,0feh,0fch,03fh,0ffh	; 880c  ......?.
	defb 043h,003h,007h,00fh,001h,0ffh,0dfh,0bfh	; 8814  C.......
	defb 07fh,07fh,07fh,0ffh,0ffh,0ffh,03fh,01fh	; 881c  ......?.
	defb 0f8h,00fh,0f7h,0f4h,0f0h,0f0h,0b0h,0d0h	; 8824  ........
	defb 07fh,0ffh,00fh,007h,0c3h,0c0h,0ffh,003h	; 882c  ........
	defb 00fh,007h,007h,003h,07eh,03eh,07eh,07fh	; 8834  ....~>~.
	defb 0e0h,0e0h,0f0h,0f8h,0fch,0fch,0feh,0feh	; 883c  ........
	defb 003h,003h,0ffh,0ffh,003h,0ffh,00fh,00fh	; 8844  ........
	defb 07fh,07fh,001h,001h,003h,003h,003h,003h	; 884c  ........

; ----------------------------------------------------------------------
; DATOS golpe_2_upper_abajo_sale: 32 caracteres
;   0x8854..0x8954  (256 bytes)
DATA_golpe_2_upper_abajo_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8854  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,080h,0f0h	; 885c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,00fh,003h	; 8864  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 886c  ........
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0feh	; 8874  ........
	defb 0c0h,001h,033h,043h,081h,09fh,040h,0fdh	; 887c  ..3C..@.
	defb 001h,0ffh,0c7h,083h,083h,083h,003h,007h	; 8884  ........
	defb 0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh,0ffh	; 888c  ........
	defb 0feh,0ffh,0ffh,0feh,0feh,0ffh,0ffh,0feh	; 8894  ........
	defb 0f9h,0ffh,0ffh,0ffh,0fdh,0e0h,007h,007h	; 889c  ........
	defb 001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88a4  ........
	defb 0ffh,03fh,01fh,01fh,00fh,007h,007h,003h	; 88ac  .?......
	defb 0feh,0feh,0feh,0feh,0feh,0ffh,0ffh,0ffh	; 88b4  ........
	defb 047h,047h,007h,007h,007h,007h,0fch,0fch	; 88bc  GG......
	defb 0f7h,0fbh,0f9h,0fdh,0feh,0ffh,0ffh,0ffh	; 88c4  ........
	defb 003h,001h,001h,0ffh,0dfh,03fh,0bfh,0bfh	; 88cc  .....?..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88d4  ........
	defb 001h,001h,001h,001h,003h,007h,01fh,07fh	; 88dc  ........
	defb 0ffh,0ffh,0ffh,0c0h,03fh,0ffh,07fh,0ffh	; 88e4  ....?...
	defb 0bfh,0bfh,0bfh,03fh,03eh,080h,03ch,001h	; 88ec  ...?>.<.
	defb 001h,003h,003h,003h,003h,001h,001h,001h	; 88f4  ........
	defb 0feh,0f8h,0fch,0feh,0feh,03fh,0ffh,0ffh	; 88fc  .....?..
	defb 0feh,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 8904  ........
	defb 001h,0ffh,0ffh,0ffh,008h,0ffh,018h,018h	; 890c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8914  ........
	defb 0ffh,0ffh,0feh,0feh,0feh,0feh,0feh,0feh	; 891c  ........
	defb 0feh,0ffh,0ffh,0ffh,0ffh,001h,001h,003h	; 8924  ........
	defb 001h,003h,0c0h,080h,080h,0fch,0ffh,0ffh	; 892c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,003h,00fh,00fh	; 8934  ........
	defb 0feh,0fch,0fch,0fch,0feh,0feh,0feh,0e0h	; 893c  ........
	defb 003h,007h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8944  ........
	defb 0ffh,0ffh,03fh,01fh,03eh,081h,07eh,0ffh	; 894c  ..?.>.~.

; ----------------------------------------------------------------------
; DATOS golpe_2_upper_abajo_llega: 24 caracteres
;   0x8954..0x8a14  (192 bytes)
DATA_golpe_2_upper_abajo_llega:
	defb 0ffh,0ffh,0ffh,080h,0ffh,0c7h,00fh,019h	; 8954  ........
	defb 0ffh,0ffh,0ffh,03fh,00fh,007h,003h,001h	; 895c  ...?....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8964  ........
	defb 011h,010h,010h,03fh,07fh,001h,0ffh,0ffh	; 896c  ...?....
	defb 0feh,0feh,0feh,0feh,0feh,0fch,0fch,0f8h	; 8974  ........
	defb 01fh,007h,01eh,03fh,037h,00fh,09fh,0f7h	; 897c  ...?7...
	defb 080h,0fdh,0f3h,0f8h,0f8h,0f0h,0f0h,0f0h	; 8984  ........
	defb 070h,0ffh,0bfh,0ffh,0ffh,0ffh,0ffh,0ffh	; 898c  p.......
	defb 0bfh,0dfh,001h,003h,003h,003h,003h,001h	; 8994  ........
	defb 0e0h,0e0h,0ffh,0ffh,0ffh,0ffh,0feh,0feh	; 899c  ........
	defb 0ffh,0ffh,0ffh,0dfh,0bfh,07fh,07fh,07fh	; 89a4  ........
	defb 0feh,0feh,001h,001h,001h,001h,003h,007h	; 89ac  ........
	defb 0f8h,0ffh,0ffh,001h,003h,007h,007h,00fh	; 89b4  ........
	defb 0ffh,080h,03fh,07fh,0ffh,03fh,038h,0a3h	; 89bc  ..?..?8.
	defb 007h,01fh,0f0h,080h,0ffh,0ffh,01fh,0feh	; 89c4  ........
	defb 00fh,01fh,01fh,03fh,03fh,07fh,07fh,001h	; 89cc  ...??...
	defb 0ffh,00fh,003h,03fh,0ffh,0ffh,0ffh,0ffh	; 89d4  ...?....
	defb 0feh,0feh,0fch,0fch,0fch,0f8h,0f8h,0f8h	; 89dc  ........
	defb 0feh,0feh,07fh,03fh,03fh,01fh,01fh,00fh	; 89e4  ...??...
	defb 0ffh,0ffh,0ffh,0ffh,001h,001h,003h,08fh	; 89ec  ........
	defb 0c0h,0c0h,080h,0c0h,0f0h,0f8h,0fch,0feh	; 89f4  ........
	defb 007h,007h,007h,00fh,03fh,07fh,08fh,0ffh	; 89fc  ....?...
	defb 07eh,038h,0efh,0e1h,0f0h,0f0h,0e0h,0ffh	; 8a04  ~8......
	defb 0feh,0ffh,0ffh,0ffh,07fh,0ffh,0feh,001h	; 8a0c  ........

; ----------------------------------------------------------------------
; DATOS golpe_2_directo_abajo_sale: 32 caracteres
;   0x8a14..0x8b14  (256 bytes)
DATA_golpe_2_directo_abajo_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a14  ........
	defb 0c0h,0f0h,041h,001h,084h,018h,030h,086h	; 8a1c  ..A...0.
	defb 00fh,003h,001h,0e7h,043h,043h,003h,003h	; 8a24  ....CC..
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 8a2c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a34  ........
	defb 020h,020h,0cfh,080h,0ffh,0ffh,0f8h,0f0h	; 8a3c    ......
	defb 007h,01fh,003h,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a44  ........
	defb 07fh,0ffh,0ffh,0ffh,07fh,03fh,03fh,01fh	; 8a4c  .....??.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0feh	; 8a54  ........
	defb 0e0h,0e0h,0e0h,0e0h,01fh,01fh,08fh,00fh	; 8a5c  ........
	defb 0ffh,0ffh,0f9h,0fch,0feh,0ffh,0ffh,0e0h	; 8a64  ........
	defb 00fh,007h,007h,003h,07fh,01eh,03fh,01fh	; 8a6c  ......?.
	defb 0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a74  ........
	defb 00fh,007h,007h,0f8h,0fch,0fch,0fch,0fch	; 8a7c  ........
	defb 080h,080h,0ffh,018h,018h,0ffh,080h,080h	; 8a84  ........
	defb 02fh,016h,001h,003h,007h,00fh,00fh,01fh	; 8a8c  /.......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a94  ........
	defb 003h,003h,003h,003h,003h,003h,007h,007h	; 8a9c  ........
	defb 0c0h,0ffh,0ffh,0ffh,0dfh,0fdh,038h,010h	; 8aa4  ......8.
	defb 03fh,0f0h,0f0h,0f0h,0f0h,0f8h,0f8h,0f8h	; 8aac  ?.......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8ab4  ........
	defb 007h,007h,007h,007h,003h,003h,003h,003h	; 8abc  ........
	defb 0efh,00fh,0efh,0efh,0efh,0efh,0efh,0f7h	; 8ac4  ........
	defb 0fch,0fch,0fch,0fch,0f0h,0e0h,0e0h,0e0h	; 8acc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8ad4  ........
	defb 001h,001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8adc  ........
	defb 0f7h,0f9h,0fbh,0fdh,07eh,03eh,01fh,00fh	; 8ae4  ....~>..
	defb 0f0h,0f8h,0f8h,0fch,0fch,0fch,07ch,07ch	; 8aec  ......||
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8af4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8afc  ........
	defb 00fh,00fh,01fh,01fh,03eh,07eh,0c0h,0f8h	; 8b04  ....>~..
	defb 07ch,07ch,07eh,07eh,0ffh,087h,0ffh,0ffh	; 8b0c  ||~~....

; ----------------------------------------------------------------------
; DATOS golpe_2_directo_abajo_llega: 24 caracteres
;   0x8b14..0x8bd4  (192 bytes)
DATA_golpe_2_directo_abajo_llega:
	defb 0ffh,0ffh,0ffh,0f0h,080h,0e1h,083h,033h	; 8b14  .......3
	defb 0ffh,0ffh,0ffh,00fh,003h,001h,0cfh,087h	; 8b1c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8b24  ........
	defb 0c1h,00fh,040h,0fdh,0f9h,0ffh,07fh,0fch	; 8b2c  ..@.....
	defb 087h,087h,007h,00fh,0ffh,0ffh,07fh,0ffh	; 8b34  ........
	defb 07fh,07fh,07fh,07fh,07fh,07fh,03fh,03fh	; 8b3c  ......??
	defb 0f3h,00fh,03fh,0ffh,0ffh,0ffh,0ffh,0feh	; 8b44  ..?.....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh,03fh	; 8b4c  .......?
	defb 01fh,00fh,00fh,007h,007h,003h,003h,003h	; 8b54  ........
	defb 0f0h,070h,0f8h,0fch,0ffh,0ffh,0ffh,0ffh	; 8b5c  .p......
	defb 03fh,07fh,07fh,07fh,03fh,05fh,07fh,03fh	; 8b64  ?...?_.?
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 8b6c  ........
	defb 0ffh,0ffh,0ffh,0ffh,001h,001h,001h,003h	; 8b74  ........
	defb 07fh,07fh,07fh,0ffh,0ffh,0ffh,0dfh,0deh	; 8b7c  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0feh	; 8b84  ........
	defb 003h,007h,00fh,01fh,03fh,03fh,03fh,07fh	; 8b8c  ....???.
	defb 019h,087h,0c7h,007h,00fh,08fh,0cfh,0efh	; 8b94  ........
	defb 0feh,0feh,0feh,0feh,0feh,0fch,0f8h,0f0h	; 8b9c  ........
	defb 07fh,0ffh,0ffh,0ffh,07fh,03fh,03fh,01fh	; 8ba4  .....??.
	defb 0cfh,00fh,007h,003h,081h,080h,080h,0c0h	; 8bac  ........
	defb 0f8h,0fch,0feh,0feh,0feh,0feh,07eh,03fh	; 8bb4  ......~?
	defb 01fh,00fh,00fh,007h,01fh,080h,0e7h,080h	; 8bbc  ........
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,0c0h,0ffh	; 8bc4  ........
	defb 03fh,01fh,01fh,01fh,03fh,081h,07eh,0ffh	; 8bcc  ?...?.~.

; ----------------------------------------------------------------------
; DATOS golpe_2_jab_arriba: 12 caracteres
;   0x8bd4..0x8c34  (96 bytes)
DATA_golpe_2_jab_arriba:
	defb 0ffh,080h,0f0h,0c1h,001h,00ch,030h,080h	; 8bd4  ......0.
	defb 0ffh,007h,001h,0ffh,0ffh,0cfh,087h,087h	; 8bdc  ........
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 8be4  ........
	defb 0e3h,010h,0feh,0fch,0ffh,030h,0e0h,0c0h	; 8bec  .....0..
	defb 007h,007h,01fh,007h,003h,07fh,01fh,00fh	; 8bf4  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,03fh,01fh	; 8bfc  ......?.
	defb 086h,086h,080h,080h,040h,040h,0e0h,0f0h	; 8c04  ....@@..
	defb 007h,007h,007h,007h,003h,005h,00eh,004h	; 8c0c  ........
	defb 00fh,007h,007h,003h,003h,003h,003h,003h	; 8c14  ........
	defb 0ffh,004h,00ch,03ch,0fch,0fch,0fch,0fch	; 8c1c  ...<....
	defb 0c1h,0e3h,0e7h,0f7h,0fbh,0fdh,0feh,0ffh	; 8c24  ........
	defb 003h,003h,007h,007h,007h,00fh,00fh,00fh	; 8c2c  ........

; ----------------------------------------------------------------------
; DATOS golpe_2_upper_arriba_sale: 32 caracteres
;   0x8c34..0x8d34  (256 bytes)
DATA_golpe_2_upper_arriba_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0feh	; 8c34  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0e0h,080h,001h	; 8c3c  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,007h,001h,0ffh	; 8c44  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8c4c  ........
	defb 0feh,0ffh,0ffh,0fch,0fch,0fch,0fch,0feh	; 8c54  ........
	defb 063h,083h,001h,01fh,080h,0fbh,0f3h,0ffh	; 8c5c  c.......
	defb 0cfh,087h,087h,087h,007h,00fh,003h,0ffh	; 8c64  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8c6c  ........
	defb 0feh,0fch,0fch,0ffh,0feh,0feh,0feh,0feh	; 8c74  ........
	defb 0ffh,0ffh,0fbh,007h,007h,00fh,04fh,00fh	; 8c7c  ......O.
	defb 0ffh,0ffh,0ffh,0ffh,0dfh,0dfh,0dfh,0efh	; 8c84  ........
	defb 07fh,03fh,01fh,01fh,00fh,00fh,007h,007h	; 8c8c  .?......
	defb 0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8c94  ........
	defb 00fh,00fh,007h,0f8h,0fch,0fch,0fch,0f8h	; 8c9c  ........
	defb 0fbh,0fbh,0fdh,0feh,0ffh,003h,0ffh,0ffh	; 8ca4  ........
	defb 003h,003h,001h,001h,01fh,0bfh,03fh,03fh	; 8cac  ......??
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8cb4  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0fch,007h,01fh	; 8cbc  ........
	defb 0c0h,0d0h,0ffh,0ffh,0ffh,0ffh,003h,0cch	; 8cc4  ........
	defb 09fh,09eh,09ch,00fh,03fh,0ffh,0ffh,01fh	; 8ccc  ....?...
	defb 0ffh,001h,001h,003h,003h,003h,003h,001h	; 8cd4  ........
	defb 07fh,0f8h,0feh,0ffh,0fch,003h,0fch,0feh	; 8cdc  ........
	defb 040h,08fh,0efh,08fh,0efh,01fh,01fh,01fh	; 8ce4  @.......
	defb 0ffh,0ffh,0feh,0fch,0fch,0fch,0f0h,0f0h	; 8cec  ........
	defb 001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8cf4  ........
	defb 0feh,0ffh,0ffh,0f0h,07fh,07fh,03fh,03fh	; 8cfc  ......??
	defb 01fh,01fh,01fh,01fh,00fh,007h,003h,081h	; 8d04  ........
	defb 0e0h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 8d0c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,001h,003h,0fch	; 8d14  ........
	defb 01fh,01fh,00fh,01fh,07fh,00fh,0ffh,0ffh	; 8d1c  ........
	defb 081h,080h,0c0h,0c1h,0c1h,0c3h,0c3h,0ffh	; 8d24  ........
	defb 0f0h,0f8h,0f8h,0fch,0fch,0fch,0f8h,001h	; 8d2c  ........

; ----------------------------------------------------------------------
; DATOS golpe_2_upper_arriba_llega: 24 caracteres
;   0x8d34..0x8df4  (192 bytes)
DATA_golpe_2_upper_arriba_llega:
	defb 0ffh,0ffh,0c0h,0ffh,00fh,019h,030h,010h	; 8d34  ......0.
	defb 0ffh,0ffh,03fh,00fh,007h,003h,003h,003h	; 8d3c  ..?.....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8d44  ........
	defb 080h,0ffh,0dfh,001h,0ffh,0c7h,03fh,07fh	; 8d4c  ......?.
	defb 003h,007h,00fh,01fh,003h,0ffh,0ffh,0ffh	; 8d54  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh	; 8d5c  .......?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f3h,0e0h	; 8d64  ........
	defb 0ffh,0ffh,0efh,0ffh,0efh,0dfh,09fh,03fh	; 8d6c  .......?
	defb 03fh,01fh,05fh,04fh,007h,003h,003h,003h	; 8d74  ?._O....
	defb 0f0h,0f0h,0f8h,0f8h,0fch,0feh,0ffh,0ffh	; 8d7c  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,07fh,03fh,03fh	; 8d84  ......??
	defb 017h,00fh,007h,007h,007h,003h,003h,003h	; 8d8c  ........
	defb 0ffh,001h,001h,003h,003h,007h,007h,00fh	; 8d94  ........
	defb 0ffh,0ffh,0f9h,0a7h,01fh,09fh,05fh,0cfh	; 8d9c  ......_.
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 8da4  ........
	defb 00fh,01fh,01fh,03fh,07fh,07fh,0ffh,0ffh	; 8dac  ...?....
	defb 0cfh,00fh,007h,0cfh,0e7h,0c7h,083h,003h	; 8db4  ........
	defb 0fch,0fch,0fch,0f8h,0f8h,0fch,0fch,0feh	; 8dbc  ........
	defb 0e0h,0ffh,07fh,03fh,03fh,01fh,01fh,00fh	; 8dc4  ...??...
	defb 003h,003h,081h,081h,080h,080h,080h,0c0h	; 8dcc  ........
	defb 0feh,0feh,0feh,0feh,0feh,0feh,07eh,07fh	; 8dd4  ......~.
	defb 00fh,007h,00fh,01fh,07fh,070h,0ffh,080h	; 8ddc  .....p..
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e1h,0c1h,0ffh	; 8de4  ........
	defb 03fh,03fh,07fh,07fh,0feh,0feh,0fch,003h	; 8dec  ??......

; ----------------------------------------------------------------------
; DATOS golpe_2_directo_arriba_sale: 32 caracteres
;   0x8df4..0x8ef4  (256 bytes)
DATA_golpe_2_directo_arriba_sale:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8df4  ........
	defb 080h,090h,0ffh,083h,06ch,010h,046h,020h	; 8dfc  ....l.F 
	defb 007h,001h,0ffh,067h,023h,023h,003h,0feh	; 8e04  ...g##..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,003h	; 8e0c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8e14  ........
	defb 020h,0b0h,080h,0ffh,0ffh,0f0h,0e0h,00fh	; 8e1c   .......
	defb 0dch,038h,0f8h,0f8h,0f0h,0f8h,0f8h,0f8h	; 8e24  .8......
	defb 001h,0ffh,0c0h,0c0h,0ffh,0ffh,0ffh,0ffh	; 8e2c  ........
	defb 0feh,0fch,0fch,0fch,0fch,0fch,0f8h,0f8h	; 8e34  ........
	defb 003h,001h,001h,0c0h,0c0h,001h,001h,083h	; 8e3c  ........
	defb 0fch,0feh,078h,070h,0ffh,0ffh,0ffh,0ffh	; 8e44  ..xp....
	defb 0ffh,001h,087h,0bfh,0bfh,0feh,0c0h,00fh	; 8e4c  ........
	defb 0f8h,0f8h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8e54  ........
	defb 0dfh,020h,0e0h,0e0h,0e0h,0c0h,0c0h,0c0h	; 8e5c  . ......
	defb 0ffh,0c0h,0c0h,0ffh,0ffh,0ffh,0ffh,0ffh	; 8e64  ........
	defb 01fh,01fh,03fh,03fh,03fh,01fh,01fh,00fh	; 8e6c  ..???...
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8e74  ........
	defb 03fh,03fh,07fh,07fh,07fh,07fh,0f0h,0feh	; 8e7c  ??......
	defb 0bfh,0beh,0f9h,0f7h,030h,0dfh,0dfh,0cfh	; 8e84  ....0...
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0fch,0fch,0fch	; 8e8c  ........
	defb 0ffh,0ffh,0ffh,0ffh,001h,001h,001h,001h	; 8e94  ........
	defb 0c0h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 8e9c  ........
	defb 0cfh,0cfh,08fh,08fh,007h,007h,003h,003h	; 8ea4  ........
	defb 0fch,0fch,0f8h,0f8h,0f8h,0f8h,0fch,0fch	; 8eac  ........
	defb 001h,001h,001h,001h,001h,001h,0ffh,0ffh	; 8eb4  ........
	defb 0feh,0feh,0fch,0fch,0fch,0fch,0fch,0fch	; 8ebc  ........
	defb 001h,001h,001h,0ffh,0ffh,0ffh,0ffh,0ffh	; 8ec4  ........
	defb 0fch,0fch,0fch,0feh,0feh,07fh,07fh,03fh	; 8ecc  .......?
	defb 0ffh,0ffh,0ffh,001h,0fch,007h,007h,0fch	; 8ed4  ........
	defb 0feh,07eh,07fh,0ffh,00fh,0fch,0f8h,0ffh	; 8edc  .~......
	defb 0ffh,0ffh,0ffh,0ffh,07eh,0ffh,00eh,07fh	; 8ee4  ....~...
	defb 03eh,03eh,03eh,07eh,0fch,0f0h,007h,0ffh	; 8eec  >>>~....

; ----------------------------------------------------------------------
; DATOS golpe_2_directo_arriba_llega: 24 caracteres
;   0x8ef4..0x8fb4  (192 bytes)
DATA_golpe_2_directo_arriba_llega:
	defb 0ffh,0ffh,0e0h,080h,0e3h,087h,00fh,062h	; 8ef4  .......b
	defb 0ffh,0ffh,00fh,003h,003h,001h,03fh,01fh	; 8efc  ......?.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f04  ........
	defb 082h,01fh,080h,0f9h,0f3h,0f8h,0c3h,0ffh	; 8f0c  ........
	defb 01fh,01fh,01fh,01fh,03fh,00fh,0ffh,0ffh	; 8f14  ....?...
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh	; 8f1c  .......?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0f0h,0f0h,0f8h	; 8f24  ........
	defb 0ffh,0ffh,0ffh,0ffh,0fdh,073h,01fh,0ffh	; 8f2c  .....s..
	defb 01fh,00fh,00fh,007h,007h,003h,003h,003h	; 8f34  ........
	defb 0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f3c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f44  ........
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 8f4c  ........
	defb 001h,001h,001h,003h,003h,003h,007h,007h	; 8f54  ........
	defb 0ffh,0dfh,0dfh,0dfh,0ffh,07eh,090h,01fh	; 8f5c  .....~..
	defb 0fch,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 8f64  ........
	defb 007h,00fh,00fh,00fh,01fh,03fh,03fh,07fh	; 8f6c  .....??.
	defb 0cfh,0cfh,00fh,00fh,0cfh,0efh,0cfh,087h	; 8f74  ........
	defb 0fch,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h,0f8h	; 8f7c  ........
	defb 07fh,07eh,07fh,03fh,01fh,00fh,00fh,007h	; 8f84  .~.?....
	defb 007h,003h,001h,081h,080h,0c0h,0c0h,0e0h	; 8f8c  ........
	defb 0f8h,0fch,0fch,0feh,0feh,0feh,07eh,03fh	; 8f94  ......~?
	defb 003h,003h,007h,00fh,03fh,0c3h,0ffh,0ffh	; 8f9c  ....?...
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0c0h,080h,0ffh	; 8fa4  ........
	defb 01fh,00fh,00fh,01fh,03fh,07fh,087h,07ch	; 8fac  ....?..|

; ----------------------------------------------------------------------
; DATOS encaja_1: 32 caracteres
;   0x8fb4..0x90b4  (256 bytes)
DATA_encaja_1:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch	; 8fb4  ........
	defb 0ffh,0ffh,0f8h,0c0h,0ffh,0ffh,0ffh,001h	; 8fbc  ........
	defb 0ffh,0ffh,01fh,003h,001h,0ffh,0ffh,0f8h	; 8fc4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,07fh	; 8fcc  ......?.
	defb 0f0h,0feh,0feh,0feh,0feh,0ffh,0f8h,0e0h	; 8fd4  ........
	defb 018h,03fh,03fh,0b8h,0feh,0fch,07fh,0bfh	; 8fdc  .??.....
	defb 0f6h,06eh,0c2h,006h,03bh,006h,0cfh,0f2h	; 8fe4  .n..;...
	defb 03fh,07fh,07fh,07fh,07fh,01fh,00fh,007h	; 8fec  ?.......
	defb 0c0h,080h,080h,080h,080h,080h,0c2h,0c6h	; 8ff4  ........
	defb 040h,0dfh,0efh,0f3h,0fch,0ffh,0ffh,0ffh	; 8ffc  @.......
	defb 0deh,08eh,0ddh,0f3h,0efh,01fh,0ffh,0ffh	; 9004  ........
	defb 007h,007h,007h,087h,007h,030h,070h,060h	; 900c  .....0p`
	defb 0c2h,0c2h,0c2h,0c2h,0c2h,03dh,082h,020h	; 9014  .....=. 
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0c0h,07fh,01fh	; 901c  ........
	defb 030h,078h,0f8h,0f0h,003h,00fh,03fh,0fch	; 9024  0x....?.
	defb 082h,080h,080h,080h,080h,003h,03fh,03fh	; 902c  ......??
	defb 013h,0ffh,007h,047h,047h,003h,037h,007h	; 9034  ...GG.7.
	defb 0ffh,060h,060h,0c0h,0c0h,0c0h,0c0h,0e0h	; 903c  .``.....
	defb 0e0h,0ffh,08ch,030h,0f0h,0c0h,088h,070h	; 9044  ...0...p
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 904c  ........
	defb 007h,007h,003h,0ffh,0ffh,0ffh,0ffh,0ffh	; 9054  ........
	defb 0e0h,078h,07fh,0ffh,07fh,07fh,07fh,03fh	; 905c  .x.....?
	defb 003h,00fh,0dfh,0cfh,0c7h,0c7h,0c3h,0e3h	; 9064  ........
	defb 0f0h,0f0h,0f0h,0f8h,0f8h,0f0h,0f0h,0f0h	; 906c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9074  ........
	defb 01fh,01fh,00fh,00fh,007h,007h,003h,003h	; 907c  ........
	defb 0e1h,0f1h,00ch,03eh,07eh,01eh,03fh,07fh	; 9084  ...>~.?.
	defb 0f8h,0f8h,0f8h,0f8h,0fch,0feh,006h,03fh	; 908c  .......?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9094  ........
	defb 001h,0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0ffh	; 909c  ........
	defb 07fh,07eh,07eh,03ch,0fch,0ffh,0ffh,0ffh	; 90a4  .~~<....
	defb 00eh,0ffh,0ffh,0f0h,001h,07fh,0ffh,0ffh	; 90ac  ........

; ----------------------------------------------------------------------
; DATOS encaja_2: 32 caracteres
;   0x90b4..0x91b4  (256 bytes)
DATA_encaja_2:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90b4  ........
	defb 0ffh,040h,0fdh,0feh,0ffh,0ffh,0feh,0feh	; 90bc  .@......
	defb 0bbh,0ddh,041h,080h,090h,023h,09fh,09fh	; 90c4  ..A..#..
	defb 0ffh,0dfh,0efh,003h,01fh,007h,00fh,09fh	; 90cc  ........
	defb 0ffh,0ffh,020h,0ffh,0ffh,0ffh,0ffh,0ffh	; 90d4  .. .....
	defb 0feh,0fch,0fch,0feh,0fch,0fch,0fch,0fch	; 90dc  ........
	defb 066h,007h,0f9h,099h,01ch,01ch,0ffh,0ffh	; 90e4  f.......
	defb 019h,019h,010h,010h,0bfh,03fh,001h,003h	; 90ec  .....?..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 90f4  ........
	defb 0ffh,0ffh,0f8h,0e2h,0c4h,080h,0f7h,0efh	; 90fc  ........
	defb 0ffh,0c0h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9104  ........
	defb 007h,001h,0ffh,0ffh,0ffh,0ffh,0ffh,001h	; 910c  ........
	defb 0fch,0f8h,0f8h,0f0h,0e0h,0c0h,080h,0ffh	; 9114  ........
	defb 0efh,0efh,0dfh,0dfh,040h,040h,080h,07fh	; 911c  ....@@..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0e0h	; 9124  ........
	defb 001h,001h,081h,081h,081h,081h,081h,0ffh	; 912c  ........
	defb 0ffh,030h,030h,0ffh,001h,081h,001h,001h	; 9134  .00.....
	defb 07fh,07fh,0ffh,0ffh,0fbh,0e1h,0f9h,0f9h	; 913c  ........
	defb 0c0h,0ffh,0ffh,0feh,0fch,0fdh,0fch,0fch	; 9144  ........
	defb 07ch,001h,001h,0ffh,0ffh,008h,0ffh,018h	; 914c  |.......
	defb 001h,0ffh,001h,001h,001h,003h,003h,003h	; 9154  ........
	defb 0fdh,0fdh,0fbh,0fbh,0fbh,0f7h,0f7h,0efh	; 915c  ........
	defb 0fch,0feh,0f8h,0f8h,0f0h,0f0h,0e0h,0e0h	; 9164  ........
	defb 018h,0ffh,001h,0c7h,0ffh,0ffh,0ffh,0ffh	; 916c  ........
	defb 007h,007h,00fh,00fh,00fh,070h,0f8h,0f8h	; 9174  .....p..
	defb 0efh,0efh,0dfh,0dfh,0ffh,07ch,0fch,0feh	; 917c  .....|..
	defb 0c0h,080h,080h,080h,080h,080h,080h,080h	; 9184  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 918c  ........
	defb 0fch,0fch,0feh,07eh,03fh,03fh,01eh,0c0h	; 9194  ...~??..
	defb 0feh,0feh,07eh,07eh,07ch,07ch,038h,003h	; 919c  ..~~||8.
	defb 080h,080h,080h,0e0h,001h,01fh,0ffh,0ffh	; 91a4  ........
	defb 0ffh,0ffh,0ffh,00fh,0ffh,0ffh,0ffh,0ffh	; 91ac  ........

; ----------------------------------------------------------------------
; DATOS colores_campana_y_publico: los de los caracteres 0x4F a 0x7B
;   0x91b4..0x931c  (360 bytes)
DATA_colores_campana_y_publico:
	defb 066h,066h,066h,066h,066h,0e6h,0e6h,0e6h	; 91b4  fffff...
	defb 0e6h,0e6h,0e6h,0eeh,0eeh,0eeh,0feh,0feh	; 91bc  ........
	defb 0feh,0e1h,0eeh,0feh,0feh,0eeh,0eeh,0eeh	; 91c4  ........
	defb 0e6h,0e6h,0e6h,0eeh,0eeh,0feh,0feh,0feh	; 91cc  ........
	defb 066h,066h,066h,066h,066h,0e6h,0e6h,0e6h	; 91d4  fffff...
	defb 0e6h,0e6h,0a6h,0a6h,0a6h,0a6h,096h,096h	; 91dc  ........
	defb 0feh,0eeh,0eeh,0eah,0aah,0aah,099h,099h	; 91e4  ........
	defb 0feh,0eeh,0eeh,0eeh,011h,0a1h,099h,099h	; 91ec  ........
	defb 004h,004h,004h,004h,00eh,00fh,00eh,00eh	; 91f4  ........
	defb 066h,066h,066h,066h,066h,066h,066h,066h	; 91fc  ffffffff
	defb 0feh,0eeh,0eeh,0e1h,011h,0a1h,099h,099h	; 9204  ........
	defb 0e6h,0e6h,061h,061h,061h,0a6h,096h,096h	; 920c  ..aaa...
	defb 066h,0e6h,0e6h,0e6h,0e6h,0eeh,0feh,0feh	; 9214  f.......
	defb 066h,0feh,0e1h,0feh,0feh,0eeh,0eeh,0eeh	; 921c  f.......
	defb 066h,0e6h,0e6h,0e6h,0e6h,0eeh,0eeh,0eeh	; 9224  f.......
	defb 066h,0a6h,0a6h,0a6h,0a6h,0a6h,096h,096h	; 922c  f.......
	defb 0eeh,0eeh,0eah,0eah,0aah,0aah,099h,099h	; 9234  ........
	defb 0eeh,0eeh,0eeh,0eeh,011h,0a1h,099h,099h	; 923c  ........
	defb 0eeh,0eeh,0e1h,0e1h,011h,011h,099h,099h	; 9244  ........
	defb 066h,061h,061h,061h,061h,0a6h,096h,096h	; 924c  faaaa...
	defb 0b6h,011h,01eh,011h,0b6h,0b6h,0b6h,0b6h	; 9254  ........
	defb 0c1h,0c1h,0a1h,0a1h,0a1h,0cah,0a6h,0a7h	; 925c  ........
	defb 0a1h,0a1h,0a1h,0a4h,0a4h,0a1h,0a1h,0a1h	; 9264  ........
	defb 0c1h,0a1h,0a1h,0a1h,0a4h,0a1h,0a9h,0dah	; 926c  ........
	defb 0c1h,0c1h,0a1h,0a1h,0a1h,0a1h,0a1h,033h	; 9274  .......3
	defb 077h,077h,071h,0a1h,0a7h,0a1h,0a6h,0a6h	; 927c  wwq.....
	defb 0a6h,0a1h,0a6h,0a6h,0a6h,0a6h,0a6h,066h	; 9284  .......f
	defb 0d4h,0d4h,0d4h,0d4h,0e6h,0e6h,0eah,0a1h	; 928c  ........
	defb 031h,0a1h,0a1h,0a1h,0a3h,0a1h,0a6h,0eah	; 9294  1.......
	defb 0dah,0d1h,0dah,0d1h,0d1h,0a1h,0a1h,0a1h	; 929c  ........
	defb 066h,061h,0cah,0a1h,0a1h,0cah,0cah,0cah	; 92a4  fa......
	defb 0a1h,0a1h,055h,0a5h,0a5h,044h,065h,064h	; 92ac  ..U..Ded
	defb 0feh,0feh,0feh,0e1h,0e1h,0eah,0a1h,0a1h	; 92b4  ........
	defb 0c1h,0a1h,0a1h,0a1h,0a1h,0a7h,0a6h,0a7h	; 92bc  ........
	defb 0a1h,0a1h,0a1h,0a4h,0a4h,071h,0a1h,0a1h	; 92c4  .....q..
	defb 0c1h,0a1h,0a1h,0a1h,0aah,0a1h,0a9h,0dah	; 92cc  ........
	defb 0c1h,0c1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 92d4  ........
	defb 077h,071h,071h,0a1h,0a1h,0eah,0a6h,0a6h	; 92dc  wqq.....
	defb 0a1h,0a1h,0a6h,0a6h,0a6h,0a6h,066h,0d6h	; 92e4  ......f.
	defb 0dah,0dah,0d4h,0edh,0e6h,0eah,0a1h,0a1h	; 92ec  ........
	defb 0a1h,0eah,0a1h,0eah,0eah,0feh,0feh,0feh	; 92f4  ........
	defb 0dah,0d1h,0d1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 92fc  ........
	defb 061h,0cah,0a1h,0a1h,0aah,0cah,0cah,0cch	; 9304  a.......
	defb 0a1h,051h,054h,054h,054h,064h,065h,064h	; 930c  .QTTTded
	defb 0feh,0feh,0eeh,0e1h,0e1h,0eah,0a1h,0a1h	; 9314  ........

; ----------------------------------------------------------------------
; DATOS colores_ring
;   0x931c..0x991c  (1536 bytes)
DATA_colores_ring:
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; 931c  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 9324  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 932c  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 9334  ........
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 933c  LLLLLLLL
	defb 0ebh,0ebh,0ebh,0ebh,0ebh,0ebh,0ebh,0ebh	; 9344  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; 934c  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 9354  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 935c  ........
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 9364  ........
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 936c  LLLLLLLL
	defb 004h,004h,004h,004h,004h,004h,004h,004h	; 9374  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0a1h,0a1h	; 937c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,011h,011h,011h	; 9384  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0a1h,0a1h	; 938c  ........
	defb 0a1h,0e1h,0eah,0fah,0fah,0fah,0fah,0fah	; 9394  ........
	defb 0aah,0a1h,0a1h,0aah,0f1h,0bah,0bah,0aah	; 939c  ........
	defb 0a1h,0e1h,0eah,0fah,0fah,0fah,0fah,0fah	; 93a4  ........
	defb 0fah,0fah,0fah,0fch,0feh,0feh,0feh,0feh	; 93ac  ........
	defb 0d6h,0bah,0aah,0bah,0bah,0e1h,011h,0e1h	; 93b4  ........
	defb 0fah,0fah,0fah,0fch,0feh,0feh,0feh,0feh	; 93bc  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 93c4  ........
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0f6h	; 93cc  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 93d4  ........
	defb 0f4h,041h,0e4h,041h,041h,041h,041h,041h	; 93dc  .A.AAAAA
	defb 0f6h,091h,0e1h,011h,011h,011h,011h,011h	; 93e4  ........
	defb 0f4h,041h,0e4h,041h,041h,041h,041h,041h	; 93ec  .A.AAAAA
	defb 041h,041h,041h,041h,041h,041h,041h,041h	; 93f4  AAAAAAAA
	defb 011h,011h,041h,041h,041h,041h,041h,041h	; 93fc  ..AAAAAA
	defb 041h,041h,041h,041h,041h,041h,041h,041h	; 9404  AAAAAAAA
	defb 041h,041h,041h,041h,041h,041h,041h,041h	; 940c  AAAAAAAA
	defb 041h,041h,041h,074h,074h,0e4h,041h,044h	; 9414  AAAtt.AD
	defb 041h,041h,041h,074h,074h,0e1h,011h,044h	; 941c  AAAtt..D
	defb 041h,041h,041h,074h,074h,0e4h,041h,044h	; 9424  AAAtt.AD
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 942c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 9434  ........
	defb 0c1h,0c1h,0cah,0cah,0eah,0fah,0eah,0eah	; 943c  ........
	defb 0c1h,0c1h,0cah,0cah,0eah,0fah,0eah,0eah	; 9444  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0feh,0eeh,0feh	; 944c  ........
	defb 0cah,0cah,0cah,0fch,0feh,0ffh,0ffh,0ffh	; 9454  ........
	defb 0cah,0cah,0cah,0fch,0feh,0ffh,0ffh,0ffh	; 945c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0feh,0eeh,0feh	; 9464  ........
	defb 0fch,0fch,0fch,0fch,0fch,0ech,0ech,0cah	; 946c  ........
	defb 0feh,0feh,0fch,0fch,0fch,0fch,0fch,0fch	; 9474  ........
	defb 0feh,0feh,0fch,0fch,0fch,0fch,0fch,0fch	; 947c  ........
	defb 0fch,0fch,0fch,0fch,0ech,0ech,0cah,0cah	; 9484  ........
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,044h,044h	; 948c  ......DD
	defb 0a4h,0a4h,0a4h,0a4h,044h,044h,044h,044h	; 9494  ....DDDD
	defb 0aah,0a1h,0a1h,0aah,0f1h,0bah,0bah,0aah	; 949c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; 94a4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,011h,011h	; 94ac  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; 94b4  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; 94bc  ........
	defb 011h,011h,0a1h,0a1h,0a1h,0a1h,0aah,0aah	; 94c4  ........
	defb 0c1h,0c1h,0a1h,0a1h,0a1h,0fah,0eah,0eah	; 94cc  ........
	defb 0c1h,0c1h,0c1h,0c1h,0eeh,0ffh,0eah,0eah	; 94d4  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0fah,0bah,0bah	; 94dc  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0eah,0e6h	; 94e4  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0c6h,0cah	; 94ec  ........
	defb 0a6h,0b6h,0b6h,0a6h,0a6h,0a6h,066h,0aah	; 94f4  ......f.
	defb 066h,096h,096h,096h,096h,066h,066h,0c6h	; 94fc  f....ff.
	defb 0a4h,0f4h,0f4h,0f4h,064h,064h,084h,094h	; 9504  ....dd..
	defb 0aah,0feh,0feh,0feh,0e6h,0f6h,0f8h,0e9h	; 950c  ........
	defb 0a4h,0e4h,0e4h,0e4h,064h,064h,064h,064h	; 9514  ....dddd
	defb 094h,084h,084h,094h,094h,084h,084h,064h	; 951c  .......d
	defb 0f9h,0f9h,0e6h,0e6h,0f6h,0f6h,0e8h,0e6h	; 9524  ........
	defb 064h,064h,064h,064h,064h,064h,064h,064h	; 952c  dddddddd
	defb 0a4h,044h,044h,044h,044h,044h,044h,064h	; 9534  .DDDDDDd
	defb 0ebh,0ebh,0b4h,0d4h,0d4h,064h,096h,096h	; 953c  .....d..
	defb 0a4h,0a4h,0b4h,0d4h,0d4h,094h,094h,094h	; 9544  ........
	defb 064h,064h,044h,044h,044h,044h,041h,044h	; 954c  ddDDDDAD
	defb 096h,096h,096h,064h,064h,061h,011h,044h	; 9554  ...dda.D
	defb 064h,064h,064h,094h,064h,064h,041h,044h	; 955c  ddd.ddAD
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,0e1h	; 9564  ........
	defb 0cch,0cch,0c1h,011h,011h,011h,011h,0a1h	; 956c  ........
	defb 0cch,0cch,0c1h,0c1h,0e1h,0f1h,0e1h,0a1h	; 9574  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; 957c  ........
	defb 0a1h,0a1h,0a1h,0aah,0aah,0a1h,0a1h,0a1h	; 9584  ........
	defb 0a1h,0a1h,0cah,0c6h,0a6h,096h,096h,096h	; 958c  ........
	defb 0c1h,0cch,0cah,0cah,0eah,0fah,0eah,0eah	; 9594  ........
	defb 0a1h,0a1h,0a1h,0a6h,0a6h,0a6h,0a6h,0bah	; 959c  ........
	defb 096h,066h,066h,0a6h,0a6h,061h,0a1h,0a6h	; 95a4  .ff..a..
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; 95ac  ........
	defb 0aah,0a6h,0a6h,0a6h,0a6h,0aah,0aah,0aah	; 95b4  ........
	defb 0a6h,0a6h,0cah,0cah,0cah,0cah,0cah,0cah	; 95bc  ........
	defb 0a4h,0f4h,0f4h,0f4h,064h,094h,094h,094h	; 95c4  ....d...
	defb 0aah,0feh,0feh,0feh,0e6h,0f9h,0f9h,0f9h	; 95cc  ........
	defb 0a4h,0e4h,0e4h,0e4h,064h,064h,064h,064h	; 95d4  ....dddd
	defb 094h,094h,094h,064h,094h,094h,064h,0a4h	; 95dc  ...d..d.
	defb 0f9h,0f6h,0e6h,0f9h,0f9h,0e9h,0e6h,0ebh	; 95e4  ........
	defb 064h,064h,096h,096h,096h,066h,0aah,0a4h	; 95ec  dd...f..
	defb 0a4h,044h,044h,094h,094h,094h,094h,094h	; 95f4  .DD.....
	defb 0ebh,0ebh,0edh,0edh,096h,096h,096h,094h	; 95fc  ........
	defb 0a4h,0d4h,0d4h,064h,064h,064h,064h,064h	; 9604  ...ddddd
	defb 094h,094h,094h,094h,094h,094h,044h,041h	; 960c  ......DA
	defb 094h,094h,044h,044h,044h,094h,041h,011h	; 9614  ..DDD.A.
	defb 064h,064h,044h,044h,044h,044h,044h,041h	; 961c  ddDDDDDA
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; 9624  ........
	defb 0cch,0cch,0cch,0c1h,0e1h,011h,011h,011h	; 962c  ........
	defb 0cch,0cch,0cch,0c1h,0e1h,0f1h,0e1h,0e1h	; 9634  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; 963c  ........
	defb 011h,0a1h,0a1h,0a1h,0aah,0aah,0a1h,0a1h	; 9644  ........
	defb 0a1h,0a1h,0a1h,0a1h,0eah,0fah,0aah,0eah	; 964c  ........
	defb 0c1h,0c1h,0cch,0cch,0eah,0fah,0eah,0eah	; 9654  ........
	defb 0a1h,0a1h,0a1h,0cah,0bah,0bah,0a6h,0a6h	; 965c  ........
	defb 0cah,0cah,0cah,0cah,0eah,0f6h,0e6h,0e6h	; 9664  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; 966c  ........
	defb 0a6h,0b6h,0a6h,0a6h,0a6h,0a6h,0aah,0aah	; 9674  ........
	defb 096h,096h,096h,0c6h,0c6h,0c6h,0cah,0cah	; 967c  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,011h,011h	; 9684  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,0e1h	; 968c  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; 9694  ........
	defb 011h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 969c  ........
	defb 0c1h,0a1h,0a1h,0a1h,0eah,0a6h,0a6h,0a6h	; 96a4  ........
	defb 0c1h,0cch,0cch,0cch,0eeh,0fah,0eah,0eah	; 96ac  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a6h,0a6h,0a6h,0a6h	; 96b4  ........
	defb 096h,096h,096h,0a6h,0a6h,061h,06ah,06ah	; 96bc  .....ajj
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; 96c4  ........
	defb 0bah,0bah,0aah,0a6h,0aah,0aah,0aah,0aah	; 96cc  ........
	defb 0a6h,0a6h,0a6h,0cah,0cah,0cah,0cah,0cah	; 96d4  ........
	defb 0cch,0cbh,0bbh,0b6h,0b6h,0a6h,0c6h,061h	; 96dc  .......a
	defb 0cch,0cbh,0cbh,0cbh,0bbh,0b6h,0b6h,0b6h	; 96e4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0ebh,0ebh	; 96ec  ........
	defb 076h,061h,061h,0c6h,066h,066h,0e6h,0e6h	; 96f4  vaa.ff..
	defb 0b6h,0b6h,0b6h,0b6h,0e6h,066h,066h,066h	; 96fc  .....fff
	defb 0cbh,0cbh,0cbh,0cch,0eeh,0ffh,0e6h,0e6h	; 9704  ........
	defb 0c6h,0c6h,0c1h,0c1h,0c1h,0c1h,0c1h,0c1h	; 970c  ........
	defb 066h,066h,061h,061h,061h,061h,011h,011h	; 9714  ffaaaa..
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; 971c  ........
	defb 011h,0c1h,011h,0c1h,0c1h,0c1h,0cah,0cah	; 9724  ........
	defb 061h,061h,061h,011h,011h,061h,0bah,0bah	; 972c  aaa..a..
	defb 061h,0c6h,0c6h,0c6h,0c1h,0c6h,0cah,0cah	; 9734  a.......
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 973c  tttttttt
	defb 077h,077h,075h,075h,075h,075h,075h,075h	; 9744  wwuuuuuu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 974c  tttttttt
	defb 0a4h,064h,064h,064h,064h,064h,064h,064h	; 9754  .ddddddd
	defb 0bah,061h,061h,061h,061h,061h,061h,061h	; 975c  .aaaaaaa
	defb 0a4h,064h,064h,064h,064h,064h,064h,064h	; 9764  .ddddddd
	defb 0f4h,0c4h,043h,044h,044h,044h,044h,044h	; 976c  ..CDDDDD
	defb 0f1h,0e1h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9774  ........
	defb 0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 977c  ........
	defb 044h,044h,044h,043h,043h,0c4h,041h,044h	; 9784  DDDCC.AD
	defb 0c4h,0c4h,0c3h,0c3h,0c3h,0c1h,0c1h,041h	; 978c  .......A
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,041h	; 9794  .......A
	defb 0cch,0cbh,0b6h,0b6h,0b6h,0b6h,0c6h,0c6h	; 979c  ........
	defb 0cch,0cbh,0cbh,0bbh,0bbh,0b6h,0b6h,0b6h	; 97a4  ........
	defb 0cch,0cch,0cch,0cch,0ebh,0fbh,0ebh,0ebh	; 97ac  ........
	defb 061h,076h,061h,061h,0e6h,0f6h,061h,061h	; 97b4  avaa..aa
	defb 0b6h,0b6h,0b6h,0b6h,0e6h,066h,066h,061h	; 97bc  .....ffa
	defb 0cbh,0cbh,0cch,0cch,0eeh,0ffh,0e6h,0e6h	; 97c4  ........
	defb 0c1h,0c1h,0c1h,0c1h,011h,0c1h,0c1h,011h	; 97cc  ........
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; 97d4  aaaaaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; 97dc  ........
	defb 0c1h,0c6h,0c6h,0c6h,0c6h,0c6h,0cah,0cah	; 97e4  ........
	defb 061h,061h,061h,061h,061h,061h,0bbh,0bbh	; 97ec  aaaaaa..
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0cah	; 97f4  ........
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 97fc  tttttttt
	defb 077h,077h,077h,077h,075h,075h,055h,075h	; 9804  wwwwuuUu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 980c  tttttttt
	defb 074h,0a4h,064h,064h,064h,064h,064h,064h	; 9814  t.dddddd
	defb 075h,0b4h,064h,064h,064h,064h,064h,064h	; 981c  u.dddddd
	defb 074h,0b4h,064h,064h,064h,064h,064h,064h	; 9824  t.dddddd
	defb 064h,0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 982c  d.......
	defb 064h,0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9834  d.......
	defb 064h,0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 983c  d.......
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,041h,041h,044h	; 9844  .....AAD
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,031h,0c1h	; 984c  ......1.
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h	; 9854  ........
	defb 0cbh,0bbh,0b6h,0b6h,0b6h,0c6h,061h,076h	; 985c  ......av
	defb 0cbh,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h	; 9864  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0fbh,0ebh,0ebh	; 986c  ........
	defb 061h,061h,0c6h,0c6h,0e6h,0f6h,0e6h,0e1h	; 9874  aa......
	defb 0b6h,0b6h,0c6h,066h,066h,066h,066h,061h	; 987c  ...ffffa
	defb 0cbh,0cch,0cch,0cch,0e6h,0f6h,0e6h,0e6h	; 9884  ........
	defb 0c1h,0c1h,0c1h,0c1h,0c1h,0c1h,041h,011h	; 988c  ......A.
	defb 061h,061h,061h,061h,061h,011h,011h,061h	; 9894  aaaaa..a
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; 989c  ........
	defb 0c1h,0c1h,06ch,0c6h,0c6h,0cah,0cah,0cah	; 98a4  ..l.....
	defb 061h,061h,011h,061h,066h,0bbh,0bbh,0aah	; 98ac  aa.af...
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0cah,0cah,0cah	; 98b4  ........
	defb 0cbh,0b6h,0b6h,0b6h,0a6h,0c6h,061h,076h	; 98bc  ......av
	defb 0cbh,0cbh,0bbh,0b6h,0b6h,0b6h,0b6h,0a6h	; 98c4  ........
	defb 0cch,0cch,0cch,0cch,0eah,0fah,0eah,0eah	; 98cc  ........
	defb 061h,061h,0c1h,061h,0c1h,0c1h,011h,011h	; 98d4  aa.a....
	defb 0a6h,0a6h,066h,061h,061h,061h,061h,061h	; 98dc  ..faaaaa
	defb 0cah,0cch,0cch,0c6h,0e6h,0f6h,0e6h,0e6h	; 98e4  ........
	defb 011h,041h,0c1h,011h,061h,0f6h,0e6h,0e6h	; 98ec  .A..a...
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; 98f4  aaaaaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; 98fc  ........
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0cah,0cah,0cah	; 9904  ........
	defb 061h,061h,061h,061h,061h,0bah,0bah,0bah	; 990c  aaaaa...
	defb 0c6h,0c6h,0c6h,0c6h,0c1h,0cah,0cah,0cah	; 9914  ........

; ----------------------------------------------------------------------
; DATOS colores_caidos
;   0x991c..0x9d94  (1144 bytes)
DATA_colores_caidos:
	defb 044h,044h,044h,044h,044h,044h,064h,094h	; 991c  DDDDDDd.
	defb 044h,044h,044h,041h,041h,041h,061h,091h	; 9924  DDDAAAa.
	defb 044h,044h,0a4h,0a4h,0a4h,0a4h,0a6h,091h	; 992c  DD......
	defb 044h,0f4h,0f4h,044h,0f4h,0f4h,0a4h,0a4h	; 9934  D..D....
	defb 044h,044h,044h,044h,0f4h,0f4h,0f4h,0fah	; 993c  DDDD....
	defb 044h,044h,044h,044h,084h,084h,0e6h,0e6h	; 9944  DDDD....
	defb 044h,044h,044h,044h,044h,044h,0b4h,0b4h	; 994c  DDDDDD..
	defb 044h,044h,044h,044h,044h,094h,064h,064h	; 9954  DDDDD.dd
	defb 094h,064h,064h,064h,064h,064h,064h,041h	; 995c  .ddddddA
	defb 091h,091h,091h,061h,061h,061h,061h,091h	; 9964  ...aaaa.
	defb 0f8h,0a8h,0a6h,0a1h,0a1h,0a1h,0a1h,0a1h	; 996c  ........
	defb 0a4h,0a4h,0a4h,0aah,0aah,0aah,0bah,0bah	; 9974  ........
	defb 0fah,0eah,0fah,0fah,0fah,0eah,0eah,0fah	; 997c  ........
	defb 0e6h,0e8h,0e9h,0e9h,0e8h,0e8h,0e6h,0f6h	; 9984  ........
	defb 0b9h,0a6h,0a6h,0a6h,0b9h,0b9h,0a6h,0a6h	; 998c  ........
	defb 064h,064h,064h,064h,096h,096h,096h,096h	; 9994  dddd....
	defb 041h,044h,044h,044h,044h,044h,044h,044h	; 999c  ADDDDDDD
	defb 091h,061h,064h,064h,064h,064h,064h,061h	; 99a4  .addddda
	defb 091h,091h,091h,0a8h,0a8h,0a6h,0a6h,0a6h	; 99ac  ........
	defb 0a1h,0a1h,0bah,0bah,0bah,0aah,0aah,0a1h	; 99b4  ........
	defb 0eah,0eah,0fah,0eah,0eah,011h,041h,041h	; 99bc  ......AA
	defb 0e6h,0feh,0ffh,0eeh,0e6h,061h,011h,044h	; 99c4  .....a.D
	defb 0a6h,0a6h,0a6h,0a6h,061h,041h,041h,044h	; 99cc  ....aAAD
	defb 066h,064h,064h,064h,061h,011h,044h,044h	; 99d4  fddda.DD
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,0e1h	; 99dc  ........
	defb 0cch,0cch,0cch,0cch,0e1h,011h,011h,011h	; 99e4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 99ec  ........
	defb 0c1h,0a1h,0b1h,0a1h,0a1h,0a1h,0a9h,0aah	; 99f4  ........
	defb 011h,0aah,0a1h,0a9h,0fah,0a1h,0b1h,0a1h	; 99fc  ........
	defb 0c1h,0cah,0cah,0c1h,0cah,0cah,0cbh,0cbh	; 9a04  ........
	defb 044h,044h,0f4h,044h,044h,044h,0f4h,044h	; 9a0c  DD.DDD.D
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,0a4h	; 9a14  ........
	defb 0bah,0a6h,0a6h,0fah,0a4h,0a4h,094h,0a4h	; 9a1c  ........
	defb 0b4h,0a4h,0a4h,044h,044h,044h,044h,044h	; 9a24  ...DDDDD
	defb 044h,044h,094h,064h,064h,064h,064h,061h	; 9a2c  DD.dddda
	defb 0a4h,0a4h,0a9h,0a9h,0aah,0aah,0aah,0aah	; 9a34  ........
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0a6h,0eah,0fah	; 9a3c  ........
	defb 044h,044h,044h,044h,094h,094h,0b9h,0b8h	; 9a44  DDDD....
	defb 044h,094h,094h,094h,064h,064h,064h,064h	; 9a4c  D...dddd
	defb 044h,044h,0a4h,0a4h,0a6h,0a6h,0a6h,066h	; 9a54  DD.....f
	defb 0aah,0fah,0fah,0eah,0a9h,0a9h,0a8h,086h	; 9a5c  ........
	defb 0e9h,0f8h,0f6h,0f8h,0f9h,0f8h,0e8h,0f6h	; 9a64  ........
	defb 0a6h,0a6h,0a6h,0a6h,091h,0b6h,0b9h,0b9h	; 9a6c  ........
	defb 064h,064h,064h,061h,064h,096h,096h,096h	; 9a74  dddad...
	defb 066h,066h,066h,066h,064h,011h,041h,044h	; 9a7c  ffffd.AD
	defb 086h,066h,064h,064h,061h,061h,041h,044h	; 9a84  .fddaaAD
	defb 0ffh,0feh,0e6h,066h,066h,066h,011h,044h	; 9a8c  ...fff.D
	defb 0b6h,0a6h,0a6h,0a6h,0a6h,011h,041h,044h	; 9a94  ......AD
	defb 096h,066h,066h,064h,064h,011h,041h,044h	; 9a9c  .ffdd.AD
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,011h	; 9aa4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 9aac  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0fah,0eah,0eah	; 9ab4  ........
	defb 011h,011h,011h,0a1h,0a1h,0a1h,0a1h,0a1h	; 9abc  ........
	defb 0c1h,011h,011h,0a1h,0a1h,0a1h,0a1h,0a1h	; 9ac4  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0a9h,0a9h	; 9acc  ........
	defb 0a1h,0fah,0aah,0aah,0eah,0a6h,0a9h,0a9h	; 9ad4  ........
	defb 0a1h,0cah,0cah,0cah,0cah,0a6h,0b9h,0b6h	; 9adc  ........
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h	; 9ae4  ........
	defb 096h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h	; 9aec  ........
	defb 096h,0a6h,0a6h,0a6h,0a6h,0bah,0aah,0cah	; 9af4  ........
	defb 0a4h,0e4h,0e4h,0f6h,0f8h,0f8h,0f9h,0f9h	; 9afc  ........
	defb 0aah,0feh,0feh,086h,098h,099h,086h,099h	; 9b04  ........
	defb 0a4h,0f4h,0f4h,064h,064h,064h,064h,064h	; 9b0c  ...ddddd
	defb 0e8h,0e8h,0f6h,0f6h,0f6h,0eeh,0a4h,0a4h	; 9b14  ........
	defb 096h,086h,096h,096h,096h,0e6h,0a4h,0a4h	; 9b1c  ........
	defb 064h,064h,064h,064h,064h,0a4h,0a4h,0a4h	; 9b24  ddddd...
	defb 0a4h,0a4h,0d4h,0d4h,094h,066h,066h,066h	; 9b2c  .....fff
	defb 0a4h,0a4h,0d4h,0d4h,094h,084h,064h,064h	; 9b34  ......dd
	defb 0a4h,0a4h,0d4h,0d4h,094h,064h,064h,064h	; 9b3c  .....ddd
	defb 066h,066h,096h,096h,066h,061h,061h,041h	; 9b44  ff..faaA
	defb 064h,064h,064h,064h,061h,061h,061h,041h	; 9b4c  ddddaaaA
	defb 064h,064h,064h,096h,066h,011h,044h,044h	; 9b54  ddd.f.DD
	defb 044h,064h,064h,0e4h,0e4h,0c4h,0c4h,0c4h	; 9b5c  Ddd.....
	defb 084h,064h,0b6h,0b6h,066h,0f6h,0e6h,0e6h	; 9b64  .d..f...
	defb 044h,044h,074h,074h,074h,0b7h,0b7h,0b7h	; 9b6c  DDttt...
	defb 044h,044h,041h,041h,064h,0a1h,0b6h,0b6h	; 9b74  DDAAd...
	defb 044h,064h,061h,061h,061h,061h,061h,096h	; 9b7c  Ddaaaaa.
	defb 064h,064h,066h,0f1h,0f1h,0f1h,0f1h,061h	; 9b84  ddf....a
	defb 0b4h,0b4h,0b4h,0b4h,0b4h,0b4h,0b4h,0b4h	; 9b8c  ........
	defb 044h,044h,0c4h,0e4h,0e4h,0e4h,044h,0c4h	; 9b94  DD....D.
	defb 0c4h,0c4h,0c1h,0eeh,0eeh,0e4h,041h,044h	; 9b9c  ......AD
	defb 061h,061h,041h,044h,064h,064h,064h,0f6h	; 9ba4  aaADddd.
	defb 0b7h,0b7h,075h,075h,0b7h,0b7h,0b7h,0b7h	; 9bac  ..uu....
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h	; 9bb4  ........
	defb 096h,066h,066h,066h,066h,066h,066h,066h	; 9bbc  .fffffff
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,0b1h,061h	; 9bc4  .......a
	defb 0b4h,0b4h,0b4h,0b4h,041h,041h,011h,011h	; 9bcc  ....AA..
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,041h	; 9bd4  .......A
	defb 0c4h,0c4h,0cch,0cch,0cch,0cch,0c1h,041h	; 9bdc  .......A
	defb 0f6h,0f6h,0f6h,0e6h,0e6h,0e6h,011h,011h	; 9be4  ........
	defb 0b7h,0b7h,0b7h,0b7h,0a7h,0a7h,011h,041h	; 9bec  .......A
	defb 0b6h,0b6h,0b6h,0b6h,0a6h,0a1h,011h,044h	; 9bf4  .......D
	defb 066h,066h,066h,066h,061h,061h,061h,041h	; 9bfc  ffffaaaA
	defb 041h,061h,061h,061h,061h,061h,061h,041h	; 9c04  AaaaaaaA
	defb 0c1h,0c1h,011h,0c1h,041h,041h,041h,044h	; 9c0c  ....AAAD
	defb 0cbh,0b6h,0b6h,0b6h,0b6h,0b6h,061h,0f6h	; 9c14  ......a.
	defb 0cbh,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h	; 9c1c  ........
	defb 0cch,0cch,0cch,0cch,0ebh,0fbh,0ebh,0ebh	; 9c24  ........
	defb 0cch,0cch,0cch,0fch,0fch,0fch,0fch,0fch	; 9c2c  ........
	defb 096h,096h,061h,0c6h,066h,0c6h,061h,0c6h	; 9c34  ..a.f.a.
	defb 0b6h,0b6h,0b6h,061h,061h,066h,066h,061h	; 9c3c  ...aaffa
	defb 0cbh,0cch,0cch,0cch,0c6h,0c6h,0c6h,0c6h	; 9c44  ........
	defb 064h,064h,064h,064h,064h,064h,064h,064h	; 9c4c  dddddddd
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; 9c54  aaaaaaaa
	defb 064h,064h,064h,064h,064h,064h,064h,064h	; 9c5c  dddddddd
	defb 044h,044h,064h,064h,064h,064h,0e4h,0f4h	; 9c64  DDdddd..
	defb 061h,061h,061h,061h,061h,061h,061h,0f6h	; 9c6c  aaaaaaa.
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; 9c74  aaaaaaaa
	defb 064h,064h,064h,064h,064h,064h,064h,041h	; 9c7c  dddddddA
	defb 044h,0e4h,0e4h,0e4h,0e4h,0e4h,0e4h,041h	; 9c84  D......A
	defb 0cch,0ech,0ech,0ech,0ech,0ech,0c1h,0c1h	; 9c8c  ........
	defb 0c6h,0c6h,0c6h,0c6h,064h,064h,061h,061h	; 9c94  ....ddaa
	defb 0b1h,0b1h,051h,071h,071h,071h,071h,071h	; 9c9c  ..Qqqqqq
	defb 041h,041h,041h,041h,011h,011h,011h,0c1h	; 9ca4  AAAA....
	defb 044h,0c4h,0c4h,0c4h,0c4h,041h,044h,044h	; 9cac  D....ADD
	defb 0c4h,0c4h,0c4h,0c4h,0c1h,011h,044h,044h	; 9cb4  ......DD
	defb 064h,074h,074h,044h,011h,011h,044h,044h	; 9cbc  dttD..DD
	defb 071h,071h,071h,071h,011h,011h,044h,044h	; 9cc4  qqqq..DD
	defb 0c1h,011h,011h,041h,041h,011h,044h,044h	; 9ccc  ...AA.DD
	defb 0cbh,066h,066h,0b6h,0b6h,0c6h,061h,076h	; 9cd4  .ff...av
	defb 0cbh,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h	; 9cdc  ........
	defb 0cch,0cbh,0cbh,0cbh,0ebh,0fbh,0ebh,0ebh	; 9ce4  ........
	defb 061h,066h,0c6h,0e6h,066h,066h,011h,0c6h	; 9cec  af..ff..
	defb 0b6h,0b6h,0b6h,061h,061h,061h,066h,066h	; 9cf4  ...aaaff
	defb 0cbh,0cbh,0cch,0c6h,061h,061h,011h,011h	; 9cfc  ....aa..
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; 9d04  ........
	defb 066h,066h,061h,061h,061h,061h,061h,066h	; 9d0c  ffaaaaaf
	defb 0e1h,0e1h,011h,011h,011h,061h,061h,061h	; 9d14  .....aaa
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0a1h,0a1h,071h	; 9d1c  .......q
	defb 066h,066h,066h,066h,066h,0bah,0bah,077h	; 9d24  fffff..w
	defb 061h,0c6h,0c6h,0c6h,0c6h,0cah,0cah,0c7h	; 9d2c  a.......
	defb 071h,071h,071h,071h,071h,071h,074h,074h	; 9d34  qqqqqqtt
	defb 077h,077h,077h,077h,075h,075h,075h,075h	; 9d3c  wwwwuuuu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 9d44  tttttttt
	defb 074h,0a4h,064h,064h,064h,064h,064h,064h	; 9d4c  t.dddddd
	defb 075h,0bah,064h,064h,064h,064h,064h,064h	; 9d54  u.dddddd
	defb 074h,0b4h,064h,064h,064h,064h,064h,064h	; 9d5c  t.dddddd
	defb 0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9d64  ........
	defb 0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9d6c  ........
	defb 0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9d74  ........
	defb 0c4h,0c4h,0c4h,0c4h,0cch,0c2h,0cch,011h	; 9d7c  ........
	defb 0c4h,0c4h,0c4h,0c4h,042h,021h,0c1h,0c1h	; 9d84  ....B!..
	defb 0c4h,0c4h,0c4h,042h,042h,0c4h,0c1h,0c1h	; 9d8c  ...BB...

; ----------------------------------------------------------------------
; DATOS colores_ganadores
;   0x9d94..0x9f94  (512 bytes)
DATA_colores_ganadores:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 9d94  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,011h,011h	; 9d9c  ........
	defb 0c6h,0c6h,0c9h,0c6h,0e6h,0f6h,061h,061h	; 9da4  ......aa
	defb 0c6h,0c6h,0c6h,096h,096h,096h,096h,096h	; 9dac  ........
	defb 0c1h,0c1h,0c1h,0cah,0eah,0fah,0eah,0eah	; 9db4  ........
	defb 011h,011h,0aah,0aah,0a1h,0aah,0a1h,0a1h	; 9dbc  ........
	defb 061h,061h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 9dc4  aa......
	defb 066h,0c6h,0c6h,0cah,0eah,0fah,0eah,0eah	; 9dcc  f.......
	defb 0cah,0cah,0cbh,0cbh,0eah,0fah,0eah,0eeh	; 9dd4  ........
	defb 0bah,0bah,066h,066h,0d6h,0dah,0bah,0bah	; 9ddc  ..ff....
	defb 0a1h,0a1h,0b1h,0b1h,0a1h,0a1h,0a1h,0a6h	; 9de4  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0eah,0eah	; 9dec  ........
	defb 0cch,0cch,0cah,0cah,0cah,0cah,0cah,0cah	; 9df4  ........
	defb 0a6h,0aah,0bah,0bah,0fbh,0fbh,0fbh,0fbh	; 9dfc  ........
	defb 0a6h,0aah,0aah,0aah,0aah,0aah,0aah,0aah	; 9e04  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cch,0cch	; 9e0c  ........
	defb 0a4h,0a4h,064h,064h,0f6h,086h,086h,0f6h	; 9e14  ..dd....
	defb 0feh,0feh,0feh,066h,096h,096h,096h,096h	; 9e1c  ...f....
	defb 0feh,0feh,0feh,066h,099h,096h,096h,096h	; 9e24  ...f....
	defb 0e4h,0e4h,0e4h,0e4h,0f4h,0f4h,0f4h,0e4h	; 9e2c  ........
	defb 065h,065h,065h,0f4h,0f4h,094h,094h,044h	; 9e34  eee....D
	defb 096h,096h,096h,096h,096h,096h,066h,0bah	; 9e3c  ......f.
	defb 096h,096h,096h,096h,096h,096h,096h,0bah	; 9e44  ........
	defb 0e4h,0e4h,0f4h,0f4h,0f4h,0e4h,0e4h,0b4h	; 9e4c  ........
	defb 044h,044h,044h,0d4h,0d4h,094h,094h,094h	; 9e54  DDD.....
	defb 0bah,0bah,0bah,0ddh,0ddh,096h,096h,096h	; 9e5c  ........
	defb 0a4h,0a4h,0a4h,0d4h,0d4h,064h,064h,064h	; 9e64  .....ddd
	defb 0b4h,0b4h,0b4h,0d4h,0d4h,064h,064h,064h	; 9e6c  .....ddd
	defb 094h,094h,094h,094h,094h,064h,041h,044h	; 9e74  .....dAD
	defb 096h,096h,096h,096h,096h,066h,011h,044h	; 9e7c  .....f.D
	defb 064h,064h,064h,064h,061h,011h,041h,044h	; 9e84  dddda.AD
	defb 064h,064h,064h,096h,096h,096h,011h,041h	; 9e8c  ddd....A
	defb 0cch,0cch,0c1h,0e1h,0e1h,011h,011h,011h	; 9e94  ........
	defb 0cbh,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h	; 9e9c  ........
	defb 0cbh,0b6h,0b6h,066h,0b6h,0b6h,061h,065h	; 9ea4  ...f..ae
	defb 0cch,0cch,0c6h,0c6h,0ebh,0f6h,0e1h,0e6h	; 9eac  ........
	defb 011h,011h,0c1h,0c1h,011h,061h,061h,061h	; 9eb4  .....aaa
	defb 0b6h,0b6h,0a6h,061h,061h,066h,096h,096h	; 9ebc  ...aaf..
	defb 096h,096h,0e6h,0f6h,066h,066h,061h,061h	; 9ec4  ....ffaa
	defb 0c6h,0c6h,0cch,0cch,0e6h,0f1h,0e1h,0e1h	; 9ecc  ........
	defb 061h,061h,061h,061h,061h,066h,061h,0c1h	; 9ed4  aaaaafa.
	defb 066h,066h,066h,066h,066h,061h,061h,061h	; 9edc  fffffaaa
	defb 066h,096h,066h,061h,061h,061h,061h,061h	; 9ee4  f.faaaaa
	defb 0c1h,0c1h,0c1h,0c1h,0e6h,0f6h,0e6h,0e1h	; 9eec  ........
	defb 0c1h,0c1h,0cch,0cch,0cch,0cch,0c5h,0c7h	; 9ef4  ........
	defb 066h,061h,061h,061h,0bah,0bah,077h,077h	; 9efc  faaa..ww
	defb 096h,096h,066h,066h,0bah,0bah,077h,075h	; 9f04  ..ff..wu
	defb 0c1h,0c1h,0c1h,0c1h,0cbh,0cbh,0c7h,0c7h	; 9f0c  ........
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 9f14  tttttttt
	defb 077h,077h,077h,075h,075h,077h,077h,077h	; 9f1c  wwwuuwww
	defb 075h,075h,077h,075h,075h,075h,075h,075h	; 9f24  uuwuuuuu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; 9f2c  tttttttt
	defb 074h,0a4h,064h,064h,064h,064h,064h,064h	; 9f34  t.dddddd
	defb 077h,0bah,064h,064h,064h,064h,064h,064h	; 9f3c  w.dddddd
	defb 0aah,064h,064h,064h,064h,064h,064h,064h	; 9f44  .ddddddd
	defb 0a4h,064h,064h,064h,064h,064h,064h,064h	; 9f4c  .ddddddd
	defb 064h,0e4h,0f4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9f54  d.......
	defb 064h,0e4h,0f4h,0c4h,044h,044h,044h,044h	; 9f5c  d...DDDD
	defb 0e4h,0f4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9f64  ........
	defb 0e4h,0f4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; 9f6c  ........
	defb 0c4h,0c4h,0c4h,0c4h,0cch,0c3h,0cch,0c1h	; 9f74  ........
	defb 044h,044h,044h,044h,0c4h,0c4h,0c1h,011h	; 9f7c  DDDD....
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,011h,041h	; 9f84  .......A
	defb 0c4h,0c4h,0c4h,0c4h,0c2h,0cch,041h,044h	; 9f8c  ......AD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_jab_abajo
;   0x9f94..0x9ff4  (96 bytes)
DATA_colores_golpe_1_jab_abajo:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; 9f94  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; 9f9c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; 9fa4  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; 9fac  ........
	defb 011h,011h,011h,011h,0a1h,0a1h,0a1h,0a1h	; 9fb4  ........
	defb 0c1h,0c1h,0c1h,011h,011h,0a1h,0a1h,0a1h	; 9fbc  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0eah	; 9fc4  ........
	defb 0fah,0fah,0aah,0a1h,0a1h,0a1h,061h,0a6h	; 9fcc  ......a.
	defb 0a1h,0a1h,0aah,0cah,0eah,0fah,0eah,0a6h	; 9fd4  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0c6h,0cah	; 9fdc  ........
	defb 0a6h,0a6h,096h,096h,096h,096h,066h,0a6h	; 9fe4  ......f.
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h	; 9fec  ........

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_upper_abajo_sale
;   0x9ff4..0xa0f4  (256 bytes)
DATA_colores_golpe_1_upper_abajo_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; 9ff4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; 9ffc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a004  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a00c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a014  ........
	defb 0cch,0c1h,0c1h,0c1h,0e1h,011h,011h,0a1h	; a01c  ........
	defb 0cch,0c1h,0c1h,0c1h,011h,011h,011h,011h	; a024  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; a02c  ........
	defb 0c1h,0c1h,0c1h,0ech,0eeh,0ffh,0eeh,0eah	; a034  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0aah,0aah	; a03c  ........
	defb 0a1h,0a1h,0a1h,0a1h,0fah,0bah,0aah,0aah	; a044  ........
	defb 0c1h,0cch,0cch,0cch,0eeh,0f6h,066h,066h	; a04c  ......ff
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; a054  ........
	defb 0a1h,0a1h,0a1h,0bah,0bah,0bah,0aah,0a6h	; a05c  ........
	defb 0a1h,0a1h,0a1h,0a1h,0aah,0bah,0bah,0bah	; a064  ........
	defb 096h,096h,096h,096h,066h,0c6h,0c6h,0cah	; a06c  ....f...
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,096h	; a074  ........
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0fah,0fah,0f6h	; a07c  ........
	defb 0bah,0bah,0aah,0aah,0aah,0fah,0fah,0ffh	; a084  ........
	defb 0a4h,0a4h,0a4h,0a4h,0f4h,0f4h,0f4h,064h	; a08c  .......d
	defb 0a6h,064h,064h,066h,096h,096h,096h,096h	; a094  .ddf....
	defb 0f6h,0e9h,0e6h,0f9h,0f6h,0f6h,0f9h,0e6h	; a09c  ........
	defb 0f9h,096h,096h,096h,096h,066h,066h,064h	; a0a4  .....ffd
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0dah,0ddh	; a0ac  ........
	defb 096h,086h,064h,0d4h,094h,084h,064h,064h	; a0b4  ..d...dd
	defb 0a6h,0a6h,0dah,0ddh,099h,084h,084h,064h	; a0bc  .......d
	defb 064h,0a4h,0a4h,0d4h,044h,064h,064h,064h	; a0c4  d...Dddd
	defb 0ddh,094h,084h,064h,064h,064h,064h,066h	; a0cc  ...ddddf
	defb 064h,064h,064h,064h,064h,061h,061h,041h	; a0d4  dddddaaA
	defb 064h,064h,064h,064h,084h,091h,061h,041h	; a0dc  dddd..aA
	defb 064h,064h,064h,064h,044h,041h,041h,044h	; a0e4  ddddDAAD
	defb 096h,066h,064h,064h,044h,041h,044h,044h	; a0ec  .fddDADD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_upper_abajo_llega
;   0xa0f4..0xa1b4  (192 bytes)
DATA_colores_golpe_1_upper_abajo_llega:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a0f4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,011h	; a0fc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a104  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e1h,0e1h	; a10c  ........
	defb 011h,011h,011h,011h,011h,0a1h,0a1h,0a1h	; a114  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0fah,0eah,0eah	; a11c  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e6h,0a6h	; a124  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0eah	; a12c  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0eeh,0eeh	; a134  ........
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0cah	; a13c  ........
	defb 0a6h,0aah,0bah,0bah,0bah,0bah,0a6h,0a6h	; a144  ........
	defb 0cch,0cah,0cah,0aah,0aah,0aah,0aah,0aah	; a14c  ........
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0e4h,0f4h,0e4h	; a154  ........
	defb 0a6h,0aah,0aah,0aah,0aah,0feh,0feh,0eeh	; a15c  ........
	defb 0a4h,064h,0a4h,0a4h,0a4h,0e4h,0f4h,0e4h	; a164  .d......
	defb 064h,064h,094h,084h,094h,094h,094h,094h	; a16c  dd......
	defb 0f6h,0f8h,0f8h,0f9h,0e6h,0e6h,0f9h,0f9h	; a174  ........
	defb 064h,064h,064h,064h,064h,064h,0a6h,0a6h	; a17c  dddddd..
	defb 094h,094h,064h,0a4h,0a4h,0d4h,0d4h,084h	; a184  ..d.....
	defb 0f9h,0e6h,0e6h,0b4h,0a4h,0a4h,0d4h,0d4h	; a18c  ........
	defb 0a6h,0bah,0bah,0ddh,0ddh,094h,088h,064h	; a194  .......d
	defb 064h,064h,064h,064h,064h,064h,061h,041h	; a19c  ddddddaA
	defb 094h,084h,064h,084h,084h,084h,061h,041h	; a1a4  ..d...aA
	defb 064h,064h,064h,064h,064h,096h,011h,044h	; a1ac  ddddd..D

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_directo_abajo_sale
;   0xa1b4..0xa2b4  (256 bytes)
DATA_colores_golpe_1_directo_abajo_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a1b4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,011h	; a1bc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; a1c4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a1cc  ........
	defb 0c1h,0c1h,0c1h,0cah,0eah,0fah,0eah,0eah	; a1d4  ........
	defb 011h,011h,0a1h,0a1h,0a1h,0fah,0fah,0aah	; a1dc  ........
	defb 0c1h,0c1h,0a1h,0a1h,0a1h,0a1h,0e1h,0eah	; a1e4  ........
	defb 0cch,0cch,0cch,0c1h,0e1h,0ffh,0eeh,0eeh	; a1ec  ........
	defb 0cah,0cah,0c1h,0c1h,0eeh,0ffh,0eeh,0e6h	; a1f4  ........
	defb 0bah,0bah,0aah,0a6h,0a6h,0a6h,0a6h,096h	; a1fc  ........
	defb 0cah,0cah,0cah,0cah,0eah,0fah,0eah,0eah	; a204  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a20c  ........
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,0a6h,0a6h,0a6h	; a214  ........
	defb 096h,096h,096h,096h,066h,066h,066h,0a6h	; a21c  ....fff.
	defb 0cah,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0aah	; a224  ........
	defb 0c6h,0c9h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h	; a22c  ........
	defb 0a4h,0f4h,0f4h,0f4h,064h,094h,094h,094h	; a234  ....d...
	defb 0aah,0feh,0feh,0feh,0e6h,0e9h,0f9h,0f9h	; a23c  ........
	defb 0aah,0feh,0feh,0feh,066h,066h,096h,096h	; a244  ....ff..
	defb 044h,044h,044h,044h,064h,064h,064h,0b4h	; a24c  DDDDddd.
	defb 094h,094h,094h,094h,064h,064h,064h,064h	; a254  ....dddd
	defb 0f9h,0f9h,0f9h,0e9h,099h,066h,066h,064h	; a25c  .....ffd
	defb 0a9h,0a9h,0eah,0fah,0a9h,0a9h,0a6h,0d4h	; a264  ........
	defb 0b4h,0b4h,0b4h,0a4h,0a4h,0a4h,0d4h,094h	; a26c  ........
	defb 0a4h,0a4h,0a4h,0d4h,0d4h,094h,064h,064h	; a274  ......dd
	defb 0a4h,0a4h,0a4h,0d4h,0d4h,094h,064h,064h	; a27c  ......dd
	defb 094h,064h,064h,064h,064h,064h,064h,044h	; a284  .ddddddD
	defb 094h,064h,064h,064h,096h,096h,066h,044h	; a28c  .ddd..fD
	defb 064h,064h,064h,064h,064h,064h,041h,044h	; a294  ddddddAD
	defb 064h,064h,064h,096h,096h,066h,011h,044h	; a29c  ddd..f.D
	defb 044h,044h,044h,044h,094h,041h,041h,044h	; a2a4  DDDD.AAD
	defb 044h,044h,044h,044h,041h,041h,044h,044h	; a2ac  DDDDAADD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_directo_abajo_llega
;   0xa2b4..0xa374  (192 bytes)
DATA_colores_golpe_1_directo_abajo_llega:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a2b4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a2bc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a2c4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a2cc  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,011h	; a2d4  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,0e1h	; a2dc  ........
	defb 0cch,0cch,0c1h,0c1h,0e1h,0f1h,0e6h,0a6h	; a2e4  ........
	defb 011h,011h,0a1h,0a1h,0a1h,0a1h,0b1h,0bah	; a2ec  ........
	defb 0c1h,0c1h,0c1h,011h,0a1h,0a1h,0a1h,0a1h	; a2f4  ........
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0cah,0cah	; a2fc  ........
	defb 0bah,0aah,0aah,0aah,0aah,0a6h,0aah,0aah	; a304  ........
	defb 0bbh,0bah,0aah,0aah,0aah,0c6h,0cah,0cah	; a30c  ........
	defb 0a4h,0f4h,0f4h,0f4h,064h,064h,094h,094h	; a314  ....dd..
	defb 0aah,0feh,0feh,0feh,066h,0f6h,0f9h,0f9h	; a31c  ....f...
	defb 0a4h,0e4h,0e4h,0e4h,064h,094h,094h,094h	; a324  ....d...
	defb 094h,064h,064h,064h,064h,064h,0a4h,0a4h	; a32c  .ddddd..
	defb 0f9h,0e9h,0e9h,0f6h,096h,096h,066h,0a4h	; a334  ......f.
	defb 064h,094h,094h,094h,094h,094h,064h,0b4h	; a33c  d.....d.
	defb 0a4h,0a4h,0d4h,0d4h,064h,064h,064h,064h	; a344  ....dddd
	defb 0a4h,0d4h,0d4h,064h,064h,064h,064h,064h	; a34c  ...ddddd
	defb 0b4h,0d4h,0d4h,094h,094h,094h,094h,044h	; a354  .......D
	defb 064h,064h,096h,066h,061h,061h,041h,044h	; a35c  dd.faaAD
	defb 064h,064h,096h,096h,066h,066h,011h,044h	; a364  dd..ff.D
	defb 044h,094h,094h,094h,064h,061h,041h,044h	; a36c  D...daAD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_jab_arriba
;   0xa374..0xa3d4  (96 bytes)
DATA_colores_golpe_1_jab_arriba:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a374  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,011h,011h	; a37c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; a384  ........
	defb 0c1h,0c1h,0c1h,0c1h,0eah,0fah,0eah,0eah	; a38c  ........
	defb 011h,011h,0a1h,0a1h,0a1h,0a1h,0fah,0a1h	; a394  ........
	defb 011h,0a1h,0a1h,0a1h,0a1h,0fah,0a1h,0a1h	; a39c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0fah,0eah,0eah	; a3a4  ........
	defb 0aah,0a1h,0a1h,0a1h,0a6h,0a6h,066h,096h	; a3ac  ......f.
	defb 0a6h,0a6h,0eah,0a1h,0a6h,0a6h,0a6h,0a6h	; a3b4  ........
	defb 0cah,0c6h,0cah,0a6h,0a6h,0a6h,0a6h,0cah	; a3bc  ........
	defb 096h,096h,096h,096h,066h,066h,0a6h,0aah	; a3c4  ....ff..
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0aah,0aah,0aah	; a3cc  ........

; ----------------------------------------------------------------------
; DATOS colores_sin_uso
;   0xa3d4..0xa434  (96 bytes)
DATA_colores_sin_uso:
	defb 0a4h,0f4h,0f4h,0f4h,064h,064h,084h,094h	; a3d4  ....dd..
	defb 0aah,0feh,0feh,0feh,0e6h,0f6h,0f8h,0f9h	; a3dc  ........
	defb 0aah,0feh,0feh,0feh,066h,066h,086h,096h	; a3e4  ....ff..
	defb 094h,094h,094h,094h,094h,084h,084h,064h	; a3ec  .......d
	defb 0f9h,0f9h,0f9h,0f9h,0f9h,0f9h,0e8h,0e6h	; a3f4  ........
	defb 096h,064h,064h,064h,064h,064h,064h,064h	; a3fc  .ddddddd
	defb 0a4h,044h,044h,044h,044h,044h,044h,064h	; a404  .DDDDDDd
	defb 0ebh,0ebh,0b4h,0d4h,0d4h,064h,096h,096h	; a40c  .....d..
	defb 0a4h,0a4h,0b4h,0d4h,0d4h,094h,094h,094h	; a414  ........
	defb 064h,064h,044h,044h,044h,044h,041h,044h	; a41c  ddDDDDAD
	defb 096h,096h,096h,064h,064h,061h,011h,044h	; a424  ...dda.D
	defb 064h,064h,064h,094h,064h,064h,041h,044h	; a42c  ddd.ddAD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_upper_arriba_sale
;   0xa434..0xa534  (256 bytes)
DATA_colores_golpe_1_upper_arriba_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a434  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a43c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a444  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a44c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a454  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,011h,0a1h,0a1h	; a45c  ........
	defb 0c1h,0c1h,011h,011h,011h,011h,011h,0a1h	; a464  ........
	defb 0cch,0cch,0cch,0c1h,0e1h,0f1h,0e1h,0e1h	; a46c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a474  ........
	defb 0a1h,0a1h,0fah,0fah,0a1h,0a1h,0eah,0eah	; a47c  ........
	defb 0a1h,0a1h,0a1h,0fah,0a1h,0aah,0eah,0a1h	; a484  ........
	defb 0c1h,0cah,0cah,0cah,0eah,0fah,0eeh,0eah	; a48c  ........
	defb 0cch,0cch,0cah,0cah,0cah,0cah,0cah,0cah	; a494  ........
	defb 0cah,0a6h,0bah,0bah,0bah,0bah,0aah,0aah	; a49c  ........
	defb 0a6h,0a6h,0a6h,0aah,0aah,0aah,0aah,0aah	; a4a4  ........
	defb 0cah,0cah,0cah,0cah,0a6h,0a6h,0a6h,0a6h	; a4ac  ........
	defb 0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,0a4h,0a4h	; a4b4  ........
	defb 0a6h,0a6h,0a6h,096h,096h,0a6h,0a6h,0a6h	; a4bc  ........
	defb 0a6h,0a6h,0a6h,0a6h,0f6h,0f6h,0e6h,096h	; a4c4  ........
	defb 0a6h,0a6h,0a6h,0e4h,0f4h,094h,094h,094h	; a4cc  ........
	defb 0a4h,0e4h,0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; a4d4  ........
	defb 066h,0e6h,066h,096h,096h,096h,096h,099h	; a4dc  f.f.....
	defb 096h,096h,096h,096h,0a6h,0a6h,0a6h,064h	; a4e4  .......d
	defb 0a9h,0a9h,0a9h,0aah,0a4h,0a4h,0d4h,0d4h	; a4ec  ........
	defb 0f4h,0e4h,0a4h,0a4h,0d4h,0d4h,094h,084h	; a4f4  ........
	defb 0f9h,0e6h,0aah,0a4h,0a4h,0d4h,0d4h,064h	; a4fc  .......d
	defb 064h,064h,064h,064h,064h,064h,064h,044h	; a504  dddddddD
	defb 094h,064h,064h,064h,064h,064h,096h,066h	; a50c  .ddddd.f
	defb 064h,064h,064h,064h,064h,096h,096h,064h	; a514  ddddd..d
	defb 064h,064h,044h,044h,064h,061h,061h,061h	; a51c  ddDDdaaa
	defb 044h,044h,044h,044h,011h,041h,041h,044h	; a524  DDDD.AAD
	defb 064h,044h,044h,041h,041h,044h,044h,044h	; a52c  dDDAADDD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_upper_arriba_llega
;   0xa534..0xa5f4  (192 bytes)
DATA_colores_golpe_1_upper_arriba_llega:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a534  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a53c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a544  ........
	defb 0cch,0cch,0cch,0c1h,0e1h,0f1h,0e1h,0e1h	; a54c  ........
	defb 0c1h,0c1h,011h,011h,011h,0a1h,0a1h,0a1h	; a554  ........
	defb 0c1h,0c1h,011h,0a1h,0a1h,0f1h,0eah,0a1h	; a55c  ........
	defb 0c1h,0c1h,0c1h,0c1h,0eeh,0ffh,0eeh,0eah	; a564  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0bah,0bah	; a56c  ........
	defb 0a1h,0fah,0cah,0a1h,0a1h,0a1h,0bah,0bah	; a574  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; a57c  ........
	defb 0bah,0bah,0aah,0aah,0aah,0aah,0aah,0aah	; a584  ........
	defb 0aah,0aah,0a6h,0a6h,0a6h,0a6h,0cah,0cah	; a58c  ........
	defb 0f4h,0e4h,0e4h,094h,094h,084h,084h,064h	; a594  .......d
	defb 0aah,0fah,0fah,0ffh,0feh,0eeh,0e9h,0e8h	; a59c  ........
	defb 0a4h,0fah,0feh,0e6h,0e6h,0e6h,066h,066h	; a5a4  ......ff
	defb 064h,084h,084h,084h,064h,064h,0a4h,0a4h	; a5ac  d...dd..
	defb 0e8h,0f8h,0f8h,0f8h,0e6h,0f6h,0a6h,0aah	; a5b4  ........
	defb 066h,0a6h,0a6h,0a6h,0a6h,0aah,0a4h,0a4h	; a5bc  f.......
	defb 0a4h,0a4h,0d4h,0d4h,094h,084h,064h,064h	; a5c4  ......dd
	defb 0aah,0a4h,0a4h,0d4h,0d4h,064h,064h,064h	; a5cc  .....ddd
	defb 0a4h,0d4h,0d4h,064h,064h,064h,064h,064h	; a5d4  ...ddddd
	defb 064h,064h,064h,064h,066h,096h,096h,061h	; a5dc  ddddf..a
	defb 064h,064h,064h,064h,061h,011h,061h,064h	; a5e4  dddda.ad
	defb 064h,064h,096h,096h,066h,041h,041h,044h	; a5ec  dd..fAAD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_directo_arriba_sale
;   0xa5f4..0xa6f4  (256 bytes)
DATA_colores_golpe_1_directo_arriba_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; a5f4  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,011h,011h	; a5fc  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0e1h,0e1h	; a604  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a60c  ........
	defb 0c1h,0c1h,0cah,0cah,0eah,0fah,0eah,0eah	; a614  ........
	defb 0a1h,0a1h,0a1h,0a1h,0fah,0fah,0a6h,0a6h	; a61c  ........
	defb 0c1h,0a1h,0a1h,0a1h,0a1h,0f1h,0eah,0cah	; a624  ........
	defb 0cch,0cch,0c1h,0c1h,0eeh,0ffh,0eeh,0ech	; a62c  ........
	defb 0cah,0b6h,0b6h,0b6h,0a6h,0fah,0eah,0eah	; a634  ........
	defb 066h,096h,096h,096h,066h,066h,0a6h,0a6h	; a63c  f...ff..
	defb 0cah,0cah,0cah,0a6h,0a6h,0a6h,0a6h,0a6h	; a644  ........
	defb 0cch,0cch,0cch,0cah,0eah,0fah,0e6h,0e6h	; a64c  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; a654  ........
	defb 0aah,0aah,0aah,0bah,0bah,0bah,0aah,0aah	; a65c  ........
	defb 0a6h,0a6h,0a6h,0a6h,0cah,0cah,0cah,0aah	; a664  ........
	defb 0c6h,0c6h,0cch,0cch,0cch,0cch,0cch,0cch	; a66c  ........
	defb 0a4h,0f4h,0f4h,0f4h,064h,064h,094h,094h	; a674  ....dd..
	defb 0aah,0feh,0feh,0feh,0e6h,0e6h,0f9h,0f9h	; a67c  ........
	defb 0aah,0feh,0feh,0feh,066h,066h,096h,096h	; a684  ....ff..
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; a68c  DDDDDDDD
	defb 094h,094h,064h,094h,094h,094h,094h,094h	; a694  ..d.....
	defb 0f9h,0f9h,0f9h,0f6h,0e9h,0f9h,0f9h,0e9h	; a69c  ........
	defb 096h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h	; a6a4  ........
	defb 064h,0b4h,0a4h,0a4h,0a4h,0a4h,0a4h,0d4h	; a6ac  d.......
	defb 0a4h,0a4h,0a4h,0d4h,094h,094h,064h,064h	; a6b4  ......dd
	defb 0bah,0a4h,0a4h,0d4h,0d4h,094h,064h,064h	; a6bc  ......dd
	defb 0d4h,094h,094h,094h,094h,094h,094h,094h	; a6c4  ........
	defb 0d4h,064h,064h,064h,064h,096h,096h,096h	; a6cc  .dddd...
	defb 064h,064h,064h,064h,064h,064h,041h,044h	; a6d4  ddddddAD
	defb 064h,064h,064h,096h,096h,066h,011h,044h	; a6dc  ddd..f.D
	defb 044h,044h,044h,044h,094h,041h,041h,044h	; a6e4  DDDD.AAD
	defb 044h,044h,044h,044h,041h,041h,044h,044h	; a6ec  DDDDAADD

; ----------------------------------------------------------------------
; DATOS colores_golpe_1_directo_arriba_llega
;   0xa6f4..0xa7b4  (192 bytes)
DATA_colores_golpe_1_directo_arriba_llega:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a6f4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a6fc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a704  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a70c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; a714  ........
	defb 0cch,0cch,0cch,0cch,0e1h,0f1h,0a1h,0a1h	; a71c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eah,0eah	; a724  ........
	defb 0c1h,0a1h,0a1h,0a1h,0a1h,0aah,0aah,0aah	; a72c  ........
	defb 0aah,0bah,0bah,0bah,0aah,0aah,0aah,0a6h	; a734  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; a73c  ........
	defb 0aah,0aah,0aah,0aah,0aah,0aah,0aah,0aah	; a744  ........
	defb 0a6h,0a6h,0a6h,0a6h,0a6h,0a6h,0cah,0cah	; a74c  ........
	defb 0f4h,0f4h,0f4h,064h,064h,094h,094h,094h	; a754  ...dd...
	defb 0feh,0feh,0feh,0e6h,0e6h,0f9h,0f9h,0f9h	; a75c  ........
	defb 0e4h,0e4h,0e4h,064h,064h,064h,064h,064h	; a764  ...ddddd
	defb 094h,064h,094h,094h,094h,094h,094h,0a4h	; a76c  .d......
	defb 0f9h,0f9h,0f6h,0e9h,0f9h,0f9h,096h,0a6h	; a774  ........
	defb 064h,064h,064h,064h,0a6h,0a6h,0a6h,0a6h	; a77c  dddd....
	defb 0a4h,0a4h,0d4h,0d4h,094h,064h,064h,064h	; a784  .....ddd
	defb 0a6h,0a4h,0d4h,0d4h,094h,064h,064h,064h	; a78c  .....ddd
	defb 0aah,0ddh,0ddh,064h,064h,064h,064h,064h	; a794  ...ddddd
	defb 064h,064h,064h,096h,096h,096h,061h,044h	; a79c  ddd...aD
	defb 064h,064h,064h,094h,061h,061h,061h,044h	; a7a4  ddd.aaaD
	defb 064h,064h,064h,064h,096h,061h,011h,044h	; a7ac  dddd.a.D

; ----------------------------------------------------------------------
; DATOS colores_encaja_1
;   0xa7b4..0xa8b4  (256 bytes)
DATA_colores_encaja_1:
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; a7b4  ........
	defb 0cch,0cch,0c1h,0c1h,011h,011h,011h,0a1h	; a7bc  ........
	defb 0cch,0cch,0c1h,0c1h,0e1h,011h,011h,0a1h	; a7c4  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e1h,0e1h	; a7cc  ........
	defb 0c1h,0cah,0cah,0cah,0eah,0ffh,0eah,0eah	; a7d4  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a6h,0a9h	; a7dc  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0bah,0a1h,0a9h	; a7e4  ........
	defb 0c1h,0cah,0cah,0cah,0eah,0f6h,0eah,0eah	; a7ec  ........
	defb 0cah,0cah,0cah,0cah,0cah,0cah,0cah,0cah	; a7f4  ........
	defb 0eah,0a1h,0a6h,0a6h,0a6h,0aah,0aah,0aah	; a7fc  ........
	defb 0a1h,0a1h,0a1h,0a6h,0a6h,0a6h,0aah,0aah	; a804  ........
	defb 0cah,0cah,0cah,0cah,0eah,0a6h,0a6h,0a6h	; a80c  ........
	defb 0cah,0cah,0cah,0cah,0cah,0a6h,0c6h,0a6h	; a814  ........
	defb 0aah,0aah,0aah,0aah,0aah,0fah,0feh,0feh	; a81c  ........
	defb 0bah,0bah,0bah,0bah,0fah,0eah,0feh,0f6h	; a824  ........
	defb 0e6h,0e6h,0e6h,0e6h,0e6h,0c6h,0c6h,0c6h	; a82c  ........
	defb 086h,066h,096h,096h,096h,096h,061h,091h	; a834  .f....a.
	defb 0eeh,0e6h,0e9h,0e6h,0f9h,0f9h,0f9h,0f6h	; a83c  ........
	defb 0e6h,066h,096h,096h,096h,096h,096h,096h	; a844  .f......
	defb 064h,064h,064h,064h,064h,064h,0a4h,0a4h	; a84c  dddddd..
	defb 084h,064h,064h,044h,044h,044h,044h,044h	; a854  .ddDDDDD
	defb 0e9h,0e9h,0a9h,0aah,0d4h,0d4h,084h,084h	; a85c  ........
	defb 0a6h,0a6h,0a4h,0a4h,0d4h,0d4h,084h,084h	; a864  ........
	defb 0a4h,0a4h,0a4h,0d4h,0d4h,094h,064h,064h	; a86c  ......dd
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; a874  DDDDDDDD
	defb 084h,064h,064h,064h,064h,064h,064h,064h	; a87c  .ddddddd
	defb 064h,064h,096h,096h,098h,0e9h,0e9h,0e9h	; a884  dd......
	defb 064h,064h,064h,064h,064h,064h,096h,064h	; a88c  dddddd.d
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; a894  DDDDDDDD
	defb 064h,044h,044h,044h,044h,044h,041h,044h	; a89c  dDDDDDAD
	defb 0e9h,0e9h,064h,0e4h,041h,011h,011h,044h	; a8a4  ..d.A..D
	defb 064h,044h,044h,041h,041h,041h,044h,044h	; a8ac  dDDAAADD

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_jab_abajo
;   0xa8b4..0xa914  (96 bytes)
DATA_colores_golpe_2_jab_abajo:
	defb 0cch,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h,0e6h	; a8b4  ........
	defb 0cch,0cbh,0cbh,0cbh,0bbh,0b6h,0b6h,0b6h	; a8bc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0ebh,0ebh	; a8c4  ........
	defb 0c6h,061h,076h,066h,061h,061h,061h,066h	; a8cc  .avfaaaf
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,066h,061h,061h	; a8d4  .....faa
	defb 0cbh,0cbh,0cbh,0cch,0eeh,0ffh,0e6h,0e6h	; a8dc  ........
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; a8e4  aaaaaaaa
	defb 061h,066h,061h,061h,061h,061h,011h,061h	; a8ec  afaaaa.a
	defb 0c6h,0c6h,0c6h,0c6h,061h,061h,061h,061h	; a8f4  ....aaaa
	defb 061h,0c1h,0c1h,0c1h,0c1h,0c6h,0cah,0cah	; a8fc  a.......
	defb 061h,061h,011h,011h,061h,066h,0bah,0bah	; a904  aa..af..
	defb 061h,061h,0c6h,0c1h,0c6h,0c6h,0cah,0cah	; a90c  aa......

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_upper_abajo_sale
;   0xa914..0xaa14  (256 bytes)
DATA_colores_golpe_2_upper_abajo_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a914  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0ebh,0b6h	; a91c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0ebh,0ebh	; a924  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; a92c  ........
	defb 0cbh,0cch,0cch,0cch,0eeh,0f6h,0e6h,0e6h	; a934  ........
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,061h,076h,061h	; a93c  .....ava
	defb 0cbh,0bbh,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h	; a944  ........
	defb 0cch,0cch,0cch,0cbh,0ebh,0fbh,0ebh,0eeh	; a94c  ........
	defb 0c6h,0cch,0cch,0c6h,0e6h,0ffh,0eeh,0e1h	; a954  ........
	defb 061h,066h,066h,066h,061h,0f6h,061h,061h	; a95c  afffa.aa
	defb 0b6h,066h,066h,066h,066h,066h,066h,066h	; a964  .fffffff
	defb 0cch,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; a96c  ........
	defb 0c1h,0c1h,0c1h,0c1h,0c1h,0cch,0cch,0cch	; a974  ........
	defb 061h,061h,061h,061h,061h,061h,0c6h,0c6h	; a97c  aaaaaa..
	defb 061h,061h,061h,061h,061h,066h,066h,066h	; a984  aaaaafff
	defb 0c6h,0c6h,0c6h,066h,061h,061h,061h,061h	; a98c  ...faaaa
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; a994  DDDDDDDD
	defb 064h,0a4h,0a4h,074h,074h,074h,074h,074h	; a99c  d..ttttt
	defb 066h,066h,066h,0b6h,0b7h,077h,075h,077h	; a9a4  fff..wuw
	defb 061h,061h,061h,061h,061h,071h,061h,041h	; a9ac  aaaaaqaA
	defb 074h,074h,074h,0a4h,064h,064h,064h,064h	; a9b4  ttt.dddd
	defb 075h,075h,075h,075h,075h,0a6h,066h,066h	; a9bc  uuuuu.ff
	defb 071h,071h,071h,051h,071h,051h,071h,071h	; a9c4  qqqQqQqq
	defb 041h,011h,011h,011h,0c1h,011h,0c1h,0c1h	; a9cc  A.......
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; a9d4  DDDDDDDD
	defb 066h,066h,0f6h,0e6h,0c6h,0c6h,0c6h,0c6h	; a9dc  ff......
	defb 0b1h,066h,066h,066h,066h,0e6h,0f6h,0f6h	; a9e4  .ffff...
	defb 041h,041h,064h,064h,0e4h,0c4h,0cch,0cch	; a9ec  AAdd....
	defb 044h,044h,044h,044h,044h,0c4h,0c4h,0c4h	; a9f4  DDDDD...
	defb 0c6h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,0c1h	; a9fc  ........
	defb 0e6h,0e6h,044h,044h,044h,044h,011h,011h	; aa04  ..DDDD..
	defb 0cch,0cch,0c4h,0c4h,0c4h,042h,0c4h,011h	; aa0c  .....B..

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_upper_abajo_llega
;   0xaa14..0xaad4  (192 bytes)
DATA_colores_golpe_2_upper_abajo_llega:
	defb 0cch,0cch,0cch,0cbh,0bbh,0b6h,0b6h,0b6h	; aa14  ........
	defb 0cch,0cch,0cch,0cbh,0ebh,0fbh,0ebh,0ebh	; aa1c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; aa24  ........
	defb 0b6h,0b6h,0b6h,061h,061h,0b6h,066h,066h	; aa2c  ...aa.ff
	defb 0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b6h,0b6h	; aa34  ........
	defb 0c1h,0c1h,061h,061h,061h,061h,061h,061h	; aa3c  ..aaaaaa
	defb 0c6h,061h,061h,0c1h,0e6h,0f6h,0e6h,0e6h	; aa44  .aa.....
	defb 0b6h,066h,061h,066h,066h,066h,066h,066h	; aa4c  .fafffff
	defb 061h,061h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h	; aa54  aa......
	defb 0c6h,0c6h,066h,066h,066h,066h,061h,061h	; aa5c  ..ffffaa
	defb 066h,066h,066h,061h,061h,061h,061h,061h	; aa64  fffaaaaa
	defb 064h,064h,0a6h,0a6h,0a6h,0a6h,0a6h,0a6h	; aa6c  dd......
	defb 064h,044h,044h,074h,074h,074h,074h,054h	; aa74  dDDttttT
	defb 066h,0a6h,0bah,0b7h,077h,075h,075h,075h	; aa7c  f...wuuu
	defb 076h,076h,0b7h,0b7h,077h,077h,075h,074h	; aa84  vv..wwut
	defb 074h,074h,074h,0a4h,064h,064h,064h,0a6h	; aa8c  ttt.ddd.
	defb 055h,075h,075h,075h,077h,077h,077h,0bbh	; aa94  Uuuuwww.
	defb 074h,074h,074h,074h,054h,074h,074h,0a4h	; aa9c  ttttTtt.
	defb 0f6h,0e6h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; aaa4  ........
	defb 066h,066h,066h,066h,0e6h,0f6h,0e6h,0e6h	; aaac  ffff....
	defb 064h,064h,064h,0c4h,0c4h,0c4h,0c4h,0c4h	; aab4  ddd.....
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c2h,0cch	; aabc  ........
	defb 0ech,0fch,0c4h,0c4h,0c4h,0c4h,0c1h,011h	; aac4  ........
	defb 0c4h,0cch,0cch,0cch,0c4h,0cch,0c1h,041h	; aacc  .......A

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_directo_abajo_sale
;   0xaad4..0xabd4  (256 bytes)
DATA_colores_golpe_2_directo_abajo_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; aad4  ........
	defb 0cbh,0b6h,0b6h,0b6h,0b6h,0b6h,061h,076h	; aadc  ......av
	defb 0cbh,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h	; aae4  ........
	defb 0cch,0cch,0cch,0cch,0ebh,0fbh,0ebh,0ebh	; aaec  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; aaf4  ........
	defb 096h,096h,061h,0c6h,066h,066h,0e1h,0e6h	; aafc  ..a.ff..
	defb 0b6h,0b6h,0b6h,066h,066h,066h,066h,066h	; ab04  ...fffff
	defb 0cbh,0cch,0cch,0cch,0e6h,0f6h,0e6h,0e6h	; ab0c  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0f1h,0e1h,0e1h	; ab14  ........
	defb 0c6h,0c6h,0c6h,0c6h,061h,061h,061h,061h	; ab1c  ....aaaa
	defb 066h,066h,061h,061h,061h,066h,066h,061h	; ab24  ffaaaffa
	defb 0c6h,0c6h,0c6h,0c6h,061h,061h,061h,061h	; ab2c  ....aaaa
	defb 0c1h,0c1h,0cch,0cch,0cch,0cch,0cch,0cch	; ab34  ........
	defb 061h,061h,061h,0c6h,0c6h,0c6h,0c6h,0c6h	; ab3c  aaa.....
	defb 061h,061h,011h,0c1h,0c1h,011h,061h,061h	; ab44  aa....aa
	defb 061h,061h,0c1h,0c1h,0c1h,0c1h,0c1h,0c1h	; ab4c  aa......
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; ab54  DDDDDDDD
	defb 0b4h,0b4h,074h,074h,074h,074h,074h,074h	; ab5c  ..tttttt
	defb 0b1h,0bbh,077h,077h,075h,075h,075h,075h	; ab64  ..wwuuuu
	defb 041h,0b4h,074h,074h,074h,074h,074h,074h	; ab6c  A.tttttt
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; ab74  DDDDDDDD
	defb 074h,074h,074h,0b4h,064h,064h,064h,064h	; ab7c  ttt.dddd
	defb 075h,075h,075h,0b1h,061h,061h,061h,061h	; ab84  uuu.aaaa
	defb 074h,074h,074h,0b4h,064h,064h,064h,064h	; ab8c  ttt.dddd
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; ab94  DDDDDDDD
	defb 064h,064h,044h,044h,044h,044h,044h,044h	; ab9c  ddDDDDDD
	defb 061h,0e6h,0f1h,0c4h,0c4h,0c4h,0c4h,0c4h	; aba4  a.......
	defb 064h,0e4h,0f4h,0c4h,0c4h,0c4h,0c4h,0c4h	; abac  d.......
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; abb4  DDDDDDDD
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; abbc  DDDDDDDD
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,041h,041h	; abc4  ......AA
	defb 0c4h,0c4h,0c4h,0c4h,0cch,0c3h,0cch,011h	; abcc  ........

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_directo_abajo_llega
;   0xabd4..0xac94  (192 bytes)
DATA_colores_golpe_2_directo_abajo_llega:
	defb 0cch,0cch,0cch,0cbh,0ebh,0b6h,0b6h,0b6h	; abd4  ........
	defb 0cch,0cch,0cch,0cbh,0ebh,0fbh,0b6h,0b6h	; abdc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; abe4  ........
	defb 0b6h,061h,076h,061h,061h,066h,061h,061h	; abec  .avaafaa
	defb 0b6h,0b6h,0b6h,0b6h,066h,066h,061h,066h	; abf4  ....ffaf
	defb 0cbh,0cbh,0cbh,0cbh,0ebh,0f6h,0e6h,0e6h	; abfc  ........
	defb 061h,061h,061h,066h,066h,066h,066h,061h	; ac04  aaaffffa
	defb 066h,066h,066h,066h,066h,066h,061h,061h	; ac0c  ffffffaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; ac14  ........
	defb 061h,0c6h,0c6h,0c1h,0cch,0cch,0cch,0cch	; ac1c  a.......
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; ac24  aaaaaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h	; ac2c  ........
	defb 044h,044h,044h,044h,074h,074h,074h,074h	; ac34  DDDDtttt
	defb 064h,0b4h,0b4h,077h,077h,077h,075h,075h	; ac3c  d..wwwuu
	defb 064h,0b4h,0b4h,074h,074h,074h,074h,074h	; ac44  d..ttttt
	defb 074h,074h,074h,074h,0a4h,064h,064h,064h	; ac4c  tttt.ddd
	defb 075h,075h,075h,075h,0bah,061h,061h,064h	; ac54  uuuu.aad
	defb 074h,074h,074h,074h,0b4h,064h,064h,064h	; ac5c  tttt.ddd
	defb 064h,066h,0eeh,0eeh,0c4h,0c4h,0c4h,0c4h	; ac64  df......
	defb 064h,064h,064h,0f4h,0c4h,0c4h,0c4h,0c4h	; ac6c  ddd.....
	defb 064h,064h,0e4h,0f4h,0c4h,0c4h,0c4h,0c4h	; ac74  dd......
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,042h,0c3h,041h	; ac7c  .....B.A
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,011h	; ac84  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,043h,0c4h,011h	; ac8c  .....C..

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_jab_arriba
;   0xac94..0xacf4  (96 bytes)
DATA_colores_golpe_2_jab_arriba:
	defb 0cch,0cbh,0b6h,0b6h,0b6h,0b6h,0b6h,0c6h	; ac94  ........
	defb 0cch,0cbh,0cbh,0bbh,0bbh,0b6h,0b6h,0b6h	; ac9c  ........
	defb 0cch,0cch,0cch,0cch,0ebh,0fbh,0ebh,0ebh	; aca4  ........
	defb 061h,076h,061h,061h,066h,061h,061h,061h	; acac  avaafaaa
	defb 0b6h,0b6h,0b6h,0b6h,0e6h,061h,061h,061h	; acb4  .....aaa
	defb 0cbh,0cbh,0cch,0cch,0eeh,0ffh,0e6h,0e6h	; acbc  ........
	defb 0c1h,0c1h,0c1h,0c1h,061h,061h,061h,061h	; acc4  ....aaaa
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; accc  aaaaaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; acd4  ........
	defb 066h,0c6h,0c6h,0c6h,0c6h,0c6h,0cah,0cah	; acdc  f.......
	defb 061h,061h,061h,061h,061h,061h,0b6h,0aah	; ace4  aaaaaa..
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0cah	; acec  ........

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_upper_arriba_sale
;   0xacf4..0xadf4  (256 bytes)
DATA_colores_golpe_2_upper_arriba_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0fbh,0ebh,0e6h	; acf4  ........
	defb 0cch,0cch,0cch,0cch,0bbh,0b6h,0b6h,0b6h	; acfc  ........
	defb 0cch,0cch,0cch,0cch,0ebh,0fbh,0ebh,0bbh	; ad04  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; ad0c  ........
	defb 0c6h,0cch,0cch,0c6h,0e6h,0f6h,0e6h,0e6h	; ad14  ........
	defb 0b6h,0b6h,0b6h,061h,076h,061h,061h,066h	; ad1c  ...avaaf
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,0b6h,066h	; ad24  .......f
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; ad2c  ........
	defb 0c6h,0c6h,0c6h,0cch,0e1h,0f1h,0e1h,0e1h	; ad34  ........
	defb 066h,066h,061h,061h,061h,061h,061h,061h	; ad3c  ffaaaaaa
	defb 066h,066h,066h,066h,061h,061h,061h,061h	; ad44  ffffaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; ad4c  ........
	defb 0c1h,0c1h,0cch,0cch,0cch,0cch,0cch,0cch	; ad54  ........
	defb 061h,061h,061h,0c6h,0c6h,0c6h,0c1h,0c1h	; ad5c  aaa.....
	defb 061h,061h,061h,061h,066h,061h,011h,011h	; ad64  aaaafa..
	defb 0c6h,0c6h,0c6h,0c6h,061h,061h,061h,061h	; ad6c  ....aaaa
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; ad74  DDDDDDDD
	defb 041h,041h,041h,041h,041h,041h,074h,074h	; ad7c  AAAAAAtt
	defb 0c1h,0c1h,011h,011h,011h,011h,071h,075h	; ad84  ......qu
	defb 061h,061h,061h,071h,071h,077h,077h,075h	; ad8c  aaaqqwwu
	defb 044h,074h,074h,0a4h,064h,064h,064h,064h	; ad94  Dtt.dddd
	defb 074h,075h,075h,077h,0a7h,0a6h,064h,064h	; ad9c  tuuw..dd
	defb 075h,075h,075h,075h,075h,0b4h,064h,064h	; ada4  uuuuu.dd
	defb 077h,077h,074h,074h,074h,0b4h,064h,064h	; adac  wwttt.dd
	defb 064h,044h,044h,044h,044h,044h,044h,044h	; adb4  dDDDDDDD
	defb 064h,066h,0eeh,0feh,0c4h,0c4h,0c4h,0c4h	; adbc  df......
	defb 064h,064h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; adc4  dd......
	defb 064h,064h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; adcc  dd......
	defb 044h,044h,044h,044h,044h,0c4h,0c4h,041h	; add4  DDDDD..A
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c3h,0cch,011h	; addc  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,011h	; ade4  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,041h	; adec  .......A

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_upper_arriba_llega
;   0xadf4..0xaeb4  (192 bytes)
DATA_colores_golpe_2_upper_arriba_llega:
	defb 0cch,0cch,0cbh,0bbh,0b6h,0b6h,0b6h,0b6h	; adf4  ........
	defb 0cch,0cch,0cbh,0cbh,0ebh,0fbh,0ebh,0ebh	; adfc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; ae04  ........
	defb 0c6h,066h,061h,0b6h,066h,061h,061h,060h	; ae0c  .fa.faa`
	defb 0cbh,0cbh,0cbh,0c6h,0e6h,066h,066h,066h	; ae14  .....fff
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e6h,0e6h	; ae1c  ........
	defb 066h,066h,066h,066h,066h,066h,061h,061h	; ae24  ffffffaa
	defb 066h,066h,061h,066h,061h,061h,061h,061h	; ae2c  ffafaaaa
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; ae34  ........
	defb 0c1h,0c1h,0c1h,0c1h,0c1h,0c1h,0cch,0cch	; ae3c  ........
	defb 061h,061h,066h,066h,066h,061h,0bah,0bah	; ae44  aafffa..
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0cbh,0cbh	; ae4c  ........
	defb 044h,074h,074h,074h,074h,074h,074h,074h	; ae54  Dttttttt
	defb 077h,077h,075h,075h,075h,075h,075h,075h	; ae5c  wwuuuuuu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; ae64  tttttttt
	defb 074h,0a4h,064h,064h,064h,064h,066h,066h	; ae6c  t.ddddff
	defb 075h,0bah,061h,061h,064h,064h,064h,064h	; ae74  u.aadddd
	defb 074h,0b4h,064h,064h,064h,064h,064h,064h	; ae7c  t.dddddd
	defb 0feh,0ffh,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; ae84  ........
	defb 0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; ae8c  ........
	defb 0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; ae94  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,032h,0cch,041h	; ae9c  .....2.A
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,011h	; aea4  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,041h	; aeac  .......A

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_directo_arriba_sale
;   0xaeb4..0xafb4  (256 bytes)
DATA_colores_golpe_2_directo_arriba_sale:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; aeb4  ........
	defb 0cbh,0b6h,066h,0b6h,0a6h,061h,076h,096h	; aebc  ..f..av.
	defb 0cbh,0cbh,0bbh,0b6h,0b6h,0b6h,0b6h,061h	; aec4  .......a
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e1h	; aecc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; aed4  ........
	defb 096h,0c6h,0c6h,066h,066h,0f6h,0e6h,061h	; aedc  ...ff..a
	defb 061h,061h,061h,061h,061h,061h,061h,061h	; aee4  aaaaaaaa
	defb 0c1h,011h,0c1h,0c1h,011h,011h,011h,011h	; aeec  ........
	defb 0c1h,0c1h,0c1h,0c1h,0e1h,0f1h,0e6h,0e6h	; aef4  ........
	defb 061h,061h,061h,0c1h,0c1h,061h,061h,061h	; aefc  aaa..aaa
	defb 061h,061h,086h,086h,066h,066h,066h,066h	; af04  aa..ffff
	defb 011h,061h,061h,061h,061h,061h,061h,0e6h	; af0c  .aaaaaa.
	defb 0c6h,0c6h,0cch,0cch,0cch,0cch,0cch,0cch	; af14  ........
	defb 061h,0c6h,0c6h,0c6h,0c6h,0cbh,0cah,0c7h	; af1c  a.......
	defb 066h,086h,086h,066h,066h,0bbh,0bbh,077h	; af24  f..ff..w
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0cah,0cah,0c7h	; af2c  ........
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; af34  DDDDDDDD
	defb 074h,074h,074h,074h,074h,074h,075h,075h	; af3c  ttttttuu
	defb 075h,075h,075h,075h,075h,074h,074h,074h	; af44  uuuuuttt
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; af4c  tttttttt
	defb 044h,044h,044h,044h,064h,064h,064h,064h	; af54  DDDDdddd
	defb 0a7h,0aah,066h,066h,066h,066h,066h,064h	; af5c  ..fffffd
	defb 074h,0a4h,064h,064h,064h,064h,064h,064h	; af64  t.dddddd
	defb 074h,0a4h,064h,064h,064h,064h,064h,064h	; af6c  t.dddddd
	defb 0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,044h,044h	; af74  ......DD
	defb 0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; af7c  ........
	defb 0f4h,0c4h,0c4h,044h,044h,044h,044h,044h	; af84  ...DDDDD
	defb 0f4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; af8c  ........
	defb 044h,044h,044h,0c4h,042h,0c4h,0c4h,041h	; af94  DDD.B..A
	defb 0c4h,0c4h,0c4h,0cch,0c3h,0c1h,0c1h,011h	; af9c  ........
	defb 044h,044h,044h,044h,041h,011h,041h,041h	; afa4  DDDDA.AA
	defb 0c4h,0c4h,0c4h,0c4h,0c1h,0c1h,041h,044h	; afac  ......AD

; ----------------------------------------------------------------------
; DATOS colores_golpe_2_directo_arriba_llega
;   0xafb4..0xb074  (192 bytes)
DATA_colores_golpe_2_directo_arriba_llega:
	defb 0cch,0cch,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h	; afb4  ........
	defb 0cch,0cch,0cbh,0cbh,0ebh,0fbh,0b6h,0b6h	; afbc  ........
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; afc4  ........
	defb 0b6h,061h,076h,061h,061h,061h,061h,066h	; afcc  .avaaaaf
	defb 0b6h,0b6h,0b6h,0b6h,0b6h,061h,066h,066h	; afd4  .....aff
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0e6h,0e6h	; afdc  ........
	defb 066h,066h,066h,066h,066h,0f1h,0e1h,0e1h	; afe4  fffff...
	defb 066h,066h,066h,066h,061h,061h,061h,066h	; afec  ffffaaaf
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e6h,0e6h	; aff4  ........
	defb 0c1h,0c1h,0c1h,0cch,0cch,0cch,0cch,0cch	; affc  ........
	defb 066h,066h,066h,066h,066h,066h,0bbh,0bbh	; b004  ffffff..
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0cbh,0cbh	; b00c  ........
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; b014  tttttttt
	defb 077h,075h,075h,075h,077h,075h,075h,075h	; b01c  wuuuwuuu
	defb 074h,074h,074h,074h,074h,074h,074h,074h	; b024  tttttttt
	defb 074h,074h,0a4h,064h,064h,064h,064h,064h	; b02c  tt.ddddd
	defb 075h,075h,0bah,061h,061h,064h,064h,064h	; b034  uu.aaddd
	defb 074h,074h,0a4h,064h,064h,064h,064h,064h	; b03c  tt.ddddd
	defb 064h,0f4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h	; b044  d.......
	defb 064h,064h,0f4h,0c4h,0c4h,0c4h,0c4h,0c4h	; b04c  dd......
	defb 064h,064h,0e4h,0e4h,0c4h,0c4h,0c4h,0c4h	; b054  dd......
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c3h,0cch,011h	; b05c  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c1h,011h	; b064  ........
	defb 0c4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c3h,0c1h	; b06c  ........

; ----------------------------------------------------------------------
; DATOS colores_encaja_2
;   0xb074..0xb174  (256 bytes)
DATA_colores_encaja_2:
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0eeh	; b074  ........
	defb 0cch,0fch,0cbh,0cbh,0eeh,0ffh,0e6h,0e6h	; b07c  ........
	defb 0cbh,0cbh,0cbh,0cbh,0b6h,0b6h,061h,061h	; b084  ......aa
	defb 0cch,0cbh,0cbh,0cbh,0b6h,0b6h,0b6h,0b6h	; b08c  ........
	defb 0cch,0cch,0fch,0cch,0eeh,0ffh,0eeh,0eeh	; b094  ........
	defb 0c6h,0c6h,0c6h,0c6h,0e6h,0f6h,0e1h,0e6h	; b09c  ........
	defb 0f6h,0f6h,061h,061h,096h,096h,066h,066h	; b0a4  ..aa..ff
	defb 0b6h,0b6h,0b6h,0b6h,061h,061h,0c6h,0c6h	; b0ac  ....aa..
	defb 0cch,0cch,0cch,0cch,0eeh,0ffh,0eeh,0e6h	; b0b4  ........
	defb 0cch,0cch,0c6h,0c6h,0e6h,0f6h,061h,061h	; b0bc  ......aa
	defb 066h,0c6h,066h,066h,066h,066h,066h,066h	; b0c4  f.ffffff
	defb 0c6h,0c6h,066h,066h,066h,066h,066h,0e6h	; b0cc  ..fffff.
	defb 0c6h,0c6h,0c6h,0c6h,0c1h,0c1h,0c1h,011h	; b0d4  ........
	defb 061h,061h,061h,061h,0c6h,0c6h,0c6h,0b1h	; b0dc  aaaa....
	defb 066h,066h,066h,066h,066h,066h,066h,0bah	; b0e4  fffffff.
	defb 0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,011h	; b0ec  ........
	defb 011h,0e1h,0e1h,011h,041h,071h,074h,074h	; b0f4  ....Aqtt
	defb 0b4h,074h,077h,077h,075h,075h,075h,075h	; b0fc  .twwuuuu
	defb 0bah,077h,077h,071h,071h,071h,071h,071h	; b104  .wwqqqqq
	defb 061h,041h,041h,011h,011h,0c1h,011h,0c1h	; b10c  aAA.....
	defb 0a4h,044h,064h,064h,064h,064h,064h,064h	; b114  .Ddddddd
	defb 0a1h,061h,061h,061h,061h,061h,061h,061h	; b11c  .aaaaaaa
	defb 0b1h,041h,064h,064h,064h,064h,064h,064h	; b124  .Adddddd
	defb 0c1h,011h,041h,041h,044h,044h,044h,044h	; b12c  ..AADDDD
	defb 0f4h,0e4h,0c4h,0c4h,0c4h,0ech,0ech,0ech	; b134  ........
	defb 0f1h,0e1h,0c4h,0c4h,0cch,0ech,0ech,0ech	; b13c  ........
	defb 0e4h,0e4h,0c4h,0c4h,0c4h,0c4h,0c4h,0c4h	; b144  ........
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; b14c  DDDDDDDD
	defb 0ech,0ech,0ech,0e1h,0e4h,0e1h,0e1h,041h	; b154  .......A
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0e1h,041h	; b15c  .......A
	defb 0c4h,0c4h,0c4h,041h,041h,041h,044h,044h	; b164  ...AAADD
	defb 044h,044h,044h,041h,044h,044h,044h,044h	; b16c  DDDADDDD

; ----------------------------------------------------------------------
; DATOS numeros_de_la_cuenta: del 1 al 10, dos por dos
;   0xb174..0xb19c  (40 bytes)

; ----------------------------------------------------------------------
; ===== COMO SE MONTAN: CASILLAS =====
; Trozos de la tabla de nombres, fila a fila: que caracter va en cada casilla.
; ----------------------------------------------------------------------
DATA_numeros_de_la_cuenta:
	defb 030h,031h,032h,033h	; b174
	defb 034h,035h,036h,037h	; b178
	defb 034h,035h,038h,039h	; b17c
	defb 03ah,03bh,03ch,03dh	; b180
	defb 03eh,03fh,038h,039h	; b184
	defb 040h,041h,042h,039h	; b188
	defb 043h,044h,045h,046h	; b18c
	defb 047h,035h,042h,039h	; b190
	defb 040h,048h,049h,04ah	; b194
	defb 04bh,04ch,04dh,04eh	; b198

; ----------------------------------------------------------------------
; DATOS suelo_sin_numero
;   0xb19c..0xb1a0  (4 bytes)
DATA_suelo_sin_numero:
	defb 057h,057h	; b19c
	defb 057h,057h	; b19e

; ----------------------------------------------------------------------
; DATOS campana_quieta_dib: dos filas de seis
;   0xb1a0..0xb1ac  (12 bytes)
DATA_campana_quieta_dib:
	defb 063h,04fh,050h,051h,052h,053h	; b1a0
	defb 058h,054h,055h,056h,059h,05ah	; b1a6

; ----------------------------------------------------------------------
; DATOS campana_golpe_dib: el mazo encima
;   0xb1ac..0xb1b8  (12 bytes)
DATA_campana_golpe_dib:
	defb 058h,063h,05bh,05ch,05dh,058h	; b1ac
	defb 058h,05eh,05fh,060h,061h,062h	; b1b2

; ----------------------------------------------------------------------
; DATOS campana_vibra_dib
;   0xb1b8..0xb1c4  (12 bytes)
DATA_campana_vibra_dib:
	defb 063h,058h,05bh,05ch,05dh,058h	; b1b8
	defb 058h,05eh,05fh,060h,061h,062h	; b1be

; ----------------------------------------------------------------------
; DATOS borra_de_pie: ocho filas de tres
;   0xb1c4..0xb1dc  (24 bytes)
DATA_borra_de_pie:
	defb 006h,006h,006h	; b1c4
	defb 006h,006h,006h	; b1c7
	defb 006h,006h,006h	; b1ca
	defb 000h,000h,000h	; b1cd
	defb 00bh,00bh,00bh	; b1d0
	defb 00bh,00bh,00bh	; b1d3
	defb 00bh,00bh,00bh	; b1d6
	defb 00bh,00bh,00bh	; b1d9

; ----------------------------------------------------------------------
; DATOS borra_boxeador: ocho filas de cuatro
;   0xb1dc..0xb1fc  (32 bytes)
DATA_borra_boxeador:
	defb 006h,006h,006h,006h	; b1dc
	defb 006h,006h,006h,006h	; b1e0
	defb 006h,006h,006h,006h	; b1e4
	defb 000h,000h,000h,000h	; b1e8
	defb 00bh,00bh,00bh,00bh	; b1ec
	defb 00bh,00bh,00bh,00bh	; b1f0
	defb 00bh,00bh,00bh,00bh	; b1f4
	defb 00bh,00bh,00bh,00bh	; b1f8

; ----------------------------------------------------------------------
; DATOS casi_borra_boxeador: lo mismo, con cuatro casillas sin cuerdas; se
;   pone donde estaba el boxeador mientras se cargan los dibujos de un golpe
;   0xb1fc..0xb21c  (32 bytes)
DATA_casi_borra_boxeador:
	defb 006h,006h,006h,006h	; b1fc
	defb 006h,000h,000h,006h	; b200
	defb 006h,000h,000h,006h	; b204
	defb 000h,000h,000h,000h	; b208
	defb 00bh,00bh,00bh,00bh	; b20c
	defb 00bh,00bh,00bh,00bh	; b210
	defb 00bh,00bh,00bh,00bh	; b214
	defb 00bh,00bh,00bh,00bh	; b218

; ----------------------------------------------------------------------
; DATOS quieto_1_abajo_a: ocho filas de cuatro
;   0xb21c..0xb23c  (32 bytes)
DATA_quieto_1_abajo_a:
	defb 006h,061h,062h,063h	; b21c
	defb 006h,064h,065h,066h	; b220
	defb 006h,067h,068h,069h	; b224
	defb 000h,06ah,06bh,06ch	; b228
	defb 00bh,055h,056h,057h	; b22c
	defb 00bh,058h,059h,05ah	; b230
	defb 00bh,05bh,05ch,05dh	; b234
	defb 00bh,05eh,05fh,060h	; b238

; ----------------------------------------------------------------------
; DATOS quieto_1_abajo_b: ocho filas de cuatro
;   0xb23c..0xb25c  (32 bytes)
DATA_quieto_1_abajo_b:
	defb 006h,031h,032h,033h	; b23c
	defb 006h,034h,035h,036h	; b240
	defb 006h,037h,038h,039h	; b244
	defb 000h,03ah,03bh,03ch	; b248
	defb 00bh,03dh,03eh,03fh	; b24c
	defb 00bh,040h,041h,042h	; b250
	defb 00bh,043h,044h,045h	; b254
	defb 00bh,046h,047h,048h	; b258

; ----------------------------------------------------------------------
; DATOS quieto_1_arriba_a: ocho filas de cuatro
;   0xb25c..0xb27c  (32 bytes)
DATA_quieto_1_arriba_a:
	defb 006h,049h,04ah,04bh	; b25c
	defb 006h,04ch,04dh,04eh	; b260
	defb 006h,04fh,050h,051h	; b264
	defb 000h,052h,053h,054h	; b268
	defb 00bh,055h,056h,057h	; b26c
	defb 00bh,058h,059h,05ah	; b270
	defb 00bh,05bh,05ch,05dh	; b274
	defb 00bh,05eh,05fh,060h	; b278

; ----------------------------------------------------------------------
; DATOS quieto_1_arriba_b: ocho filas de cuatro
;   0xb27c..0xb29c  (32 bytes)
DATA_quieto_1_arriba_b:
	defb 006h,031h,06dh,06eh	; b27c
	defb 006h,06fh,070h,071h	; b280
	defb 006h,072h,073h,074h	; b284
	defb 000h,075h,076h,077h	; b288
	defb 00bh,03dh,03eh,03fh	; b28c
	defb 00bh,040h,041h,042h	; b290
	defb 00bh,043h,044h,045h	; b294
	defb 00bh,046h,047h,048h	; b298

; ----------------------------------------------------------------------
; DATOS quieto_2_abajo_a: ocho filas de cuatro
;   0xb29c..0xb2bc  (32 bytes)
DATA_quieto_2_abajo_a:
	defb 0a8h,0a9h,0aah,006h	; b29c
	defb 0abh,0ach,0adh,006h	; b2a0
	defb 0aeh,0afh,0b0h,006h	; b2a4
	defb 0b1h,0b2h,0b3h,000h	; b2a8
	defb 09ch,09dh,09eh,00bh	; b2ac
	defb 09fh,0a0h,0a1h,00bh	; b2b0
	defb 0a2h,0a3h,0a4h,00bh	; b2b4
	defb 0a5h,0a6h,0a7h,00bh	; b2b8

; ----------------------------------------------------------------------
; DATOS quieto_2_abajo_b: ocho filas de cuatro
;   0xb2bc..0xb2dc  (32 bytes)
DATA_quieto_2_abajo_b:
	defb 078h,079h,07ah,006h	; b2bc
	defb 07bh,07ch,07dh,006h	; b2c0
	defb 07eh,07fh,080h,006h	; b2c4
	defb 081h,082h,083h,000h	; b2c8
	defb 084h,085h,086h,00bh	; b2cc
	defb 087h,088h,089h,00bh	; b2d0
	defb 08ah,08bh,08ch,00bh	; b2d4
	defb 08dh,08eh,08fh,00bh	; b2d8

; ----------------------------------------------------------------------
; DATOS quieto_2_arriba_a: ocho filas de cuatro
;   0xb2dc..0xb2fc  (32 bytes)
DATA_quieto_2_arriba_a:
	defb 0b4h,0b5h,0b6h,006h	; b2dc
	defb 0b7h,0b8h,0b9h,006h	; b2e0
	defb 0bah,0bbh,0bch,006h	; b2e4
	defb 0bdh,0beh,0bfh,000h	; b2e8
	defb 084h,085h,086h,00bh	; b2ec
	defb 087h,088h,089h,00bh	; b2f0
	defb 08ah,08bh,08ch,00bh	; b2f4
	defb 08dh,08eh,08fh,00bh	; b2f8

; ----------------------------------------------------------------------
; DATOS quieto_2_arriba_b: ocho filas de cuatro
;   0xb2fc..0xb31c  (32 bytes)
DATA_quieto_2_arriba_b:
	defb 090h,091h,092h,006h	; b2fc
	defb 093h,094h,095h,006h	; b300
	defb 096h,097h,098h,006h	; b304
	defb 099h,09ah,09bh,000h	; b308
	defb 09ch,09dh,09eh,00bh	; b30c
	defb 09fh,0a0h,0a1h,00bh	; b310
	defb 0a2h,0a3h,0a4h,00bh	; b314
	defb 0a5h,0a6h,0a7h,00bh	; b318

; ----------------------------------------------------------------------
; DATOS golpe_1_entero: ocho filas de cuatro
;   0xb31c..0xb33c  (32 bytes)
DATA_golpe_1_entero:
	defb 0c0h,0c1h,0c2h,0c3h	; b31c
	defb 0c4h,0c5h,0c6h,0c7h	; b320
	defb 0c8h,0c9h,0cah,0cbh	; b324
	defb 0cch,0cdh,0ceh,0cfh	; b328
	defb 0d0h,0d1h,0d2h,0d3h	; b32c
	defb 0d4h,0d5h,0d6h,0d7h	; b330
	defb 0d8h,0d9h,0dah,0dbh	; b334
	defb 0dch,0ddh,0deh,0dfh	; b338

; ----------------------------------------------------------------------
; DATOS golpe_1_estrecho: ocho filas de cuatro
;   0xb33c..0xb35c  (32 bytes)
DATA_golpe_1_estrecho:
	defb 006h,0c0h,0c1h,0c2h	; b33c
	defb 006h,0c3h,0c4h,0c5h	; b340
	defb 006h,0c6h,0c7h,0c8h	; b344
	defb 000h,0c9h,0cah,0cbh	; b348
	defb 00bh,0cch,0cdh,0ceh	; b34c
	defb 00bh,0cfh,0d0h,0d1h	; b350
	defb 00bh,0d2h,0d3h,0d4h	; b354
	defb 00bh,0d5h,0d6h,0d7h	; b358

; ----------------------------------------------------------------------
; DATOS golpe_1_jab: ocho filas de cuatro
;   0xb35c..0xb37c  (32 bytes)
DATA_golpe_1_jab:
	defb 006h,0c0h,0c1h,0c2h	; b35c
	defb 006h,0c3h,0c4h,0c5h	; b360
	defb 006h,0c6h,0c7h,0c8h	; b364
	defb 000h,0c9h,0cah,0cbh	; b368
	defb 00bh,03dh,03eh,03fh	; b36c
	defb 00bh,040h,041h,042h	; b370
	defb 00bh,043h,044h,045h	; b374
	defb 00bh,046h,047h,048h	; b378

; ----------------------------------------------------------------------
; DATOS golpe_2_entero: ocho filas de cuatro
;   0xb37c..0xb39c  (32 bytes)
DATA_golpe_2_entero:
	defb 0e0h,0e1h,0e2h,0e3h	; b37c
	defb 0e4h,0e5h,0e6h,0e7h	; b380
	defb 0e8h,0e9h,0eah,0ebh	; b384
	defb 0ech,0edh,0eeh,0efh	; b388
	defb 0f0h,0f1h,0f2h,0f3h	; b38c
	defb 0f4h,0f5h,0f6h,0f7h	; b390
	defb 0f8h,0f9h,0fah,0fbh	; b394
	defb 0fch,0fdh,0feh,0ffh	; b398

; ----------------------------------------------------------------------
; DATOS golpe_2_estrecho: ocho filas de cuatro
;   0xb39c..0xb3bc  (32 bytes)
DATA_golpe_2_estrecho:
	defb 0e0h,0e1h,0e2h,006h	; b39c
	defb 0e3h,0e4h,0e5h,006h	; b3a0
	defb 0e6h,0e7h,0e8h,006h	; b3a4
	defb 0e9h,0eah,0ebh,000h	; b3a8
	defb 0ech,0edh,0eeh,00bh	; b3ac
	defb 0efh,0f0h,0f1h,00bh	; b3b0
	defb 0f2h,0f3h,0f4h,00bh	; b3b4
	defb 0f5h,0f6h,0f7h,00bh	; b3b8

; ----------------------------------------------------------------------
; DATOS golpe_2_jab: ocho filas de cuatro
;   0xb3bc..0xb3dc  (32 bytes)
DATA_golpe_2_jab:
	defb 0e0h,0e1h,0e2h,006h	; b3bc
	defb 0e3h,0e4h,0e5h,006h	; b3c0
	defb 0e6h,0e7h,0e8h,006h	; b3c4
	defb 0e9h,0eah,0ebh,000h	; b3c8
	defb 09ch,09dh,09eh,00bh	; b3cc
	defb 09fh,0a0h,0a1h,00bh	; b3d0
	defb 0a2h,0a3h,0a4h,00bh	; b3d4
	defb 0a5h,0a6h,0a7h,00bh	; b3d8

; ----------------------------------------------------------------------
; DATOS caido_1_tumbado: tres filas de ocho
;   0xb3dc..0xb3f4  (24 bytes)
DATA_caido_1_tumbado:
	defb 031h,032h,033h,034h,035h,036h,037h,038h	; b3dc  12345678
	defb 039h,03ah,03bh,03ch,03dh,03eh,03fh,040h	; b3e4  9:;<=>?@
	defb 041h,042h,043h,044h,045h,046h,047h,048h	; b3ec  ABCDEFGH

; ----------------------------------------------------------------------
; DATOS caido_1_rodillas: seis filas de cinco
;   0xb3f4..0xb412  (30 bytes)
DATA_caido_1_rodillas:
	defb 006h,049h,04ah,04bh,006h	; b3f4
	defb 000h,04ch,04dh,04eh,000h	; b3f9
	defb 04fh,050h,051h,052h,00bh	; b3fe
	defb 053h,054h,055h,056h,057h	; b403
	defb 058h,059h,05ah,05bh,05ch	; b408
	defb 05dh,05eh,05fh,060h,061h	; b40d

; ----------------------------------------------------------------------
; DATOS caido_1_de_pie: ocho filas de tres
;   0xb412..0xb42a  (24 bytes)
DATA_caido_1_de_pie:
	defb 006h,062h,063h	; b412
	defb 064h,065h,066h	; b415
	defb 067h,068h,069h	; b418
	defb 06ah,06bh,06ch	; b41b
	defb 06dh,06eh,06fh	; b41e
	defb 070h,071h,072h	; b421
	defb 073h,074h,075h	; b424
	defb 076h,077h,078h	; b427

; ----------------------------------------------------------------------
; DATOS caido_2_tumbado: tres filas de ocho
;   0xb42a..0xb442  (24 bytes)
DATA_caido_2_tumbado:
	defb 00bh,079h,07ah,07bh,07ch,07dh,07eh,07fh	; b42a  .yz{|}~.
	defb 080h,081h,082h,083h,084h,085h,086h,087h	; b432  ........
	defb 088h,089h,08ah,08bh,08ch,08dh,08eh,08fh	; b43a  ........

; ----------------------------------------------------------------------
; DATOS caido_2_rodillas: seis filas de cinco
;   0xb442..0xb460  (30 bytes)
DATA_caido_2_rodillas:
	defb 006h,006h,090h,091h,092h	; b442
	defb 000h,093h,094h,095h,096h	; b447
	defb 00bh,00bh,097h,098h,099h	; b44c
	defb 00bh,09ah,09bh,09ch,09dh	; b451
	defb 09eh,09fh,0a0h,0a1h,0a2h	; b456
	defb 0a3h,0a4h,0a5h,0a6h,0a7h	; b45b

; ----------------------------------------------------------------------
; DATOS caido_2_de_pie: ocho filas de tres
;   0xb460..0xb478  (24 bytes)
DATA_caido_2_de_pie:
	defb 0a8h,0a9h,0aah	; b460
	defb 0abh,0ach,0adh	; b463
	defb 0aeh,0afh,0b0h	; b466
	defb 0b1h,0b2h,0b3h	; b469
	defb 0b4h,0b5h,0b6h	; b46c
	defb 0b7h,0b8h,0b9h	; b46f
	defb 0bah,0bbh,0bch	; b472
	defb 0bdh,0beh,0bfh	; b475

; ----------------------------------------------------------------------
; DATOS borra_tumbado: tres filas de ocho
;   0xb478..0xb490  (24 bytes)
DATA_borra_tumbado:
	defb 00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh	; b478  ........
	defb 00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh	; b480  ........
	defb 00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh	; b488  ........

; ----------------------------------------------------------------------
; DATOS borra_rodillas: seis filas de cinco
;   0xb490..0xb4ae  (30 bytes)
DATA_borra_rodillas:
	defb 006h,006h,006h,006h,006h	; b490
	defb 000h,000h,000h,000h,000h	; b495
	defb 00bh,00bh,00bh,00bh,00bh	; b49a
	defb 00bh,00bh,00bh,00bh,00bh	; b49f
	defb 00bh,00bh,00bh,00bh,00bh	; b4a4
	defb 00bh,00bh,00bh,00bh,00bh	; b4a9

; ----------------------------------------------------------------------
; DATOS publico_a: tres filas de cuatro
;   0xb4ae..0xb4ba  (12 bytes)
DATA_publico_a:
	defb 064h,065h,066h,067h	; b4ae
	defb 068h,069h,06ah,06bh	; b4b2
	defb 06ch,06dh,06eh,06fh	; b4b6

; ----------------------------------------------------------------------
; DATOS publico_b: tres filas de cuatro
;   0xb4ba..0xb4c6  (12 bytes)
DATA_publico_b:
	defb 070h,071h,072h,073h	; b4ba
	defb 074h,075h,076h,077h	; b4be
	defb 078h,079h,07ah,07bh	; b4c2

; ----------------------------------------------------------------------
; DATOS sin_arbitro: ocho filas de cinco
;   0xb4c6..0xb4ee  (40 bytes)
DATA_sin_arbitro:
	defb 006h,006h,006h,006h,006h	; b4c6
	defb 006h,006h,006h,006h,006h	; b4cb
	defb 006h,006h,006h,006h,006h	; b4d0
	defb 000h,000h,000h,000h,000h	; b4d5
	defb 00bh,00bh,00bh,00bh,00bh	; b4da
	defb 00bh,00bh,00bh,00bh,00bh	; b4df
	defb 00bh,00bh,00bh,00bh,00bh	; b4e4
	defb 00bh,00bh,00bh,00bh,00bh	; b4e9

; ----------------------------------------------------------------------
; DATOS arbitro_brazos_abajo: ocho filas de cinco
;   0xb4ee..0xb516  (40 bytes)
DATA_arbitro_brazos_abajo:
	defb 006h,022h,00dh,023h,006h	; b4ee
	defb 006h,024h,010h,025h,006h	; b4f3
	defb 026h,027h,013h,028h,029h	; b4f8
	defb 02ah,02bh,016h,02ch,02dh	; b4fd
	defb 02eh,018h,019h,01ah,02fh	; b502
	defb 00bh,01bh,01ch,01dh,00bh	; b507
	defb 00bh,01bh,01eh,01dh,00bh	; b50c
	defb 00bh,01fh,020h,021h,00bh	; b511

; ----------------------------------------------------------------------
; DATOS arbitro_brazos_arriba: ocho filas de cinco
;   0xb516..0xb53e  (40 bytes)
DATA_arbitro_brazos_arriba:
	defb 006h,00ch,00dh,00eh,006h	; b516
	defb 006h,00fh,010h,011h,006h	; b51b
	defb 006h,012h,013h,014h,006h	; b520
	defb 000h,015h,016h,017h,000h	; b525
	defb 00bh,018h,019h,01ah,00bh	; b52a
	defb 00bh,01bh,01ch,01dh,00bh	; b52f
	defb 00bh,01bh,01eh,01dh,00bh	; b534
	defb 00bh,01fh,020h,021h,00bh	; b539

; ----------------------------------------------------------------------
; DATOS arbitro_grita: ocho filas de cinco
;   0xb53e..0xb566  (40 bytes)
DATA_arbitro_grita:
	defb 006h,00ch,00dh,00eh,006h	; b53e
	defb 006h,00fh,030h,011h,006h	; b543
	defb 006h,012h,013h,014h,006h	; b548
	defb 000h,015h,016h,017h,000h	; b54d
	defb 00bh,018h,019h,01ah,00bh	; b552
	defb 00bh,01bh,01ch,01dh,00bh	; b557
	defb 00bh,01bh,01eh,01dh,00bh	; b55c
	defb 00bh,01fh,020h,021h,00bh	; b561

; ----------------------------------------------------------------------
; DATOS arbitro_brazo_derecho: ocho filas de cinco
;   0xb566..0xb58e  (40 bytes)
DATA_arbitro_brazo_derecho:
	defb 006h,022h,00dh,00eh,006h	; b566
	defb 006h,024h,010h,011h,006h	; b56b
	defb 026h,027h,013h,014h,006h	; b570
	defb 02ah,02bh,016h,017h,000h	; b575
	defb 02eh,018h,019h,01ah,00bh	; b57a
	defb 00bh,01bh,01ch,01dh,00bh	; b57f
	defb 00bh,01bh,01eh,01dh,00bh	; b584
	defb 00bh,01fh,020h,021h,00bh	; b589

; ----------------------------------------------------------------------
; DATOS arbitro_brazo_izquierdo: ocho filas de cinco
;   0xb58e..0xb5b6  (40 bytes)
DATA_arbitro_brazo_izquierdo:
	defb 006h,00ch,00dh,023h,006h	; b58e
	defb 006h,00fh,010h,025h,006h	; b593
	defb 006h,012h,013h,028h,029h	; b598
	defb 000h,015h,016h,02ch,02dh	; b59d
	defb 00bh,018h,019h,01ah,02fh	; b5a2
	defb 00bh,01bh,01ch,01dh,00bh	; b5a7
	defb 00bh,01bh,01eh,01dh,00bh	; b5ac
	defb 00bh,01fh,020h,021h,00bh	; b5b1

; ----------------------------------------------------------------------
; DATOS gana_1: ocho filas de cuatro
;   0xb5b6..0xb5d6  (32 bytes)
DATA_gana_1:
	defb 031h,032h,033h,034h	; b5b6
	defb 035h,036h,037h,038h	; b5ba
	defb 039h,03ah,03bh,03ch	; b5be
	defb 03dh,03eh,03fh,040h	; b5c2
	defb 041h,042h,043h,044h	; b5c6
	defb 045h,046h,047h,048h	; b5ca
	defb 049h,04ah,04bh,04ch	; b5ce
	defb 04dh,04eh,04fh,050h	; b5d2

; ----------------------------------------------------------------------
; DATOS gana_2: ocho filas de cuatro
;   0xb5d6..0xb5f6  (32 bytes)
DATA_gana_2:
	defb 051h,052h,053h,054h	; b5d6
	defb 055h,056h,057h,058h	; b5da
	defb 059h,05ah,05bh,05ch	; b5de
	defb 05dh,05eh,05fh,060h	; b5e2
	defb 061h,062h,063h,064h	; b5e6
	defb 065h,066h,067h,068h	; b5ea
	defb 069h,06ah,06bh,06ch	; b5ee
	defb 06dh,06eh,06fh,070h	; b5f2

; ----------------------------------------------------------------------
; DATOS titulo_casillas: CHAMPION BOXING, cinco filas de 17
;   0xb5f6..0xb64b  (85 bytes)
DATA_titulo_casillas:
	defb 02fh,02fh,07ch,07dh,07eh,07fh,080h,081h,082h,083h,084h,085h,086h,087h,088h,02fh,02fh	; b5f6  //|}~..........//
	defb 02fh,02fh,089h,08ah,08bh,08ch,08dh,08eh,08fh,090h,091h,092h,093h,094h,095h,02fh,02fh	; b607  //.............//
	defb 0b8h,096h,097h,099h,096h,09ch,09dh,09eh,09fh,0a0h,0a1h,0b8h,0a2h,0a3h,099h,0a4h,097h	; b618  .................
	defb 0b8h,0a5h,0a6h,0b8h,09bh,0b8h,0a7h,0a8h,0a9h,0aah,0abh,0b8h,09bh,0ach,0b8h,0adh,0aeh	; b629  .................
	defb 0b8h,09bh,098h,09ah,09bh,0afh,0b0h,0b1h,0b2h,0b3h,0b4h,0b8h,0b5h,0b6h,09ah,0b7h,098h	; b63a  .................

; ----------------------------------------------------------------------
; DATOS marcador_casillas: 1UP  LEVEL ROUND TIME  2UP
;   0xb64b..0xb66b  (32 bytes)
DATA_marcador_casillas:
	defb 02fh,02fh,02fh,001h,025h,020h,02fh,02fh,01ch,015h,026h,015h,01ch,02fh,022h,01fh,025h,01eh,014h,02fh,024h,019h,01dh,015h,02fh,02fh,002h,025h,020h,02fh,02fh,02fh	; b64b  ///.% //..&../".%../$...//.% ///

; ----------------------------------------------------------------------
; DATOS ring_casillas: ocho filas enteras
;   0xb66b..0xb76b  (256 bytes)
DATA_ring_casillas:
	defb 000h,000h,001h,005h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,005h,007h,000h,000h	; b66b  ................................
	defb 000h,001h,002h,005h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,005h,008h,007h,000h	; b68b  ................................
	defb 001h,002h,002h,005h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,006h,005h,008h,008h,007h	; b6ab  ................................
	defb 002h,002h,003h,005h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,005h,009h,008h,008h	; b6cb  ................................
	defb 002h,003h,004h,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00ah,009h,008h	; b6eb  ................................
	defb 003h,004h,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00ah,009h	; b70b  ................................
	defb 004h,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00ah	; b72b  ................................
	defb 00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh	; b74b  ................................

; ----------------------------------------------------------------------
; DATOS sprites_guantes: 48 dibujos de 16x16: dos boxeadores, abajo y arriba,
;   tres golpes, cuatro por golpe
;   0xb76b..0xbd6b  (1536 bytes)

; ----------------------------------------------------------------------
; ===== LOS SPRITES =====
; ----------------------------------------------------------------------
DATA_sprites_guantes:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b76b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b77b  ................
	defb 000h,000h,003h,007h,00fh,00fh,01fh,01fh,01fh,01fh,00fh,007h,007h,003h,000h,080h	; b78b  ................
	defb 000h,000h,0e0h,0f0h,0f8h,0f8h,0fch,0fch,0fch,0f8h,0f8h,0f0h,0e0h,0c0h,000h,000h	; b79b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b7ab  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b7bb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0f0h,0f8h,0f8h,0fch,0ffh,078h	; b7cb  ...............x
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b7db  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h	; b7eb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0c0h	; b7fb  ................
	defb 007h,00fh,00fh,01fh,01fh,01fh,01fh,01fh,03fh,01dh,00ch,00eh,006h,004h,000h,000h	; b80b  ........?.......
	defb 0f0h,0f8h,0fch,0fch,0fch,0f8h,0f8h,0f0h,0f0h,0e0h,080h,000h,000h,000h,000h,000h	; b81b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b82b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b83b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,0e2h,0f3h,0f0h,0f0h,0e0h,0c0h,000h	; b84b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b85b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b86b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b87b  ................
	defb 000h,000h,000h,000h,000h,003h,00fh,03fh,037h,037h,03fh,03fh,03fh,037h,003h,000h	; b88b  .......?77???7..
	defb 000h,000h,000h,000h,000h,0e0h,0f8h,0fch,0fch,0fch,0fch,0fch,0fch,0f8h,0f0h,0f0h	; b89b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8ab  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8bb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0c8h,0c8h,0c0h,0c0h,0c0h,000h,000h,000h	; b8cb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8db  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,038h,07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b8eb  ........8~......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8fb  ................
	defb 0ffh,07eh,03ch,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b90b  .~<.............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b91b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b92b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b93b  ................
	defb 000h,081h,0c2h,0feh,0fch,0f8h,0f0h,0c0h,000h,000h,000h,000h,000h,000h,000h,000h	; b94b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b95b  ................
	defb 000h,000h,01ch,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,01fh,03ch,01fh,000h	; b96b  .............<..
	defb 000h,000h,000h,000h,080h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,080h,080h,040h,0c0h,000h	; b97b  .............@..
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b98b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b99b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,003h,000h,03fh	; b9ab  ...............?
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,080h	; b9bb  ................
	defb 03fh,03fh,07fh,0ffh,0feh,0feh,0fch,0f8h,0e0h,080h,000h,000h,000h,000h,000h,000h	; b9cb  ??..............
	defb 080h,080h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b9db  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,007h,00fh,00fh,01fh,01fh,01dh,006h	; b9eb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h	; b9fb  ................
	defb 003h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba0b  ................
	defb 0f0h,0e0h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba1b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0e2h,0f9h	; ba2b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba3b  ................
	defb 0fch,0fch,0fch,0f8h,0e0h,080h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba4b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba5b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba6b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba7b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,000h,000h	; ba8b  ................
	defb 000h,000h,000h,006h,001h,070h,0fch,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0fch,0f8h	; ba9b  .....p..........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; baab  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; babb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bacb  ................
	defb 000h,000h,00fh,019h,03eh,00fh,003h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; badb  ....>...........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; baeb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bafb  ................
	defb 000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,001h,001h,000h,000h	; bb0b  ................
	defb 000h,000h,000h,000h,078h,0fch,0feh,0feh,0feh,0feh,0ffh,0feh,0e6h,0e6h,0f4h,074h	; bb1b  ....x..........t
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb2b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,000h,001h,001h,001h	; bb3b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb4b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,009h,009h,00bh,00bh	; bb5b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb6b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,003h,001h	; bb7b  ................
	defb 000h,000h,000h,000h,000h,000h,007h,00fh,03fh,03fh,07fh,07fh,077h,03fh,03fh,01fh	; bb8b  ........??..w??.
	defb 003h,003h,001h,000h,000h,000h,0f0h,0d0h,0d0h,0d0h,0f1h,0f0h,0f0h,0e0h,0c0h,000h	; bb9b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bbab  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,002h	; bbbb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,008h,000h,000h,000h	; bbcb  ................
	defb 000h,000h,000h,000h,003h,00fh,00fh,02fh,02fh,02fh,004h,000h,000h,000h,000h,000h	; bbdb  .......///......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h	; bbeb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,078h,0fch,0feh	; bbfb  .............x..
	defb 003h,003h,003h,003h,003h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc0b  ................
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0f9h,0f8h,060h,000h,000h,000h,000h,000h,000h	; bc1b  .........`......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc2b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc3b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc4b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,006h,007h,01fh,01fh,00fh,003h,000h,000h,000h	; bc5b  ................
	defb 000h,000h,000h,000h,000h,001h,007h,00fh,00fh,00fh,00fh,00fh,00fh,007h,003h,001h	; bc6b  ................
	defb 000h,000h,000h,000h,000h,0f8h,0fch,0fch,0fch,0fch,0fch,0f8h,0f8h,0f0h,0f8h,098h	; bc7b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc8b  ................
	defb 0bch,0f1h,041h,002h,002h,000h,000h,000h,002h,00eh,000h,000h,000h,000h,000h,000h	; bc9b  ..A.............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bcab  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,060h	; bcbb  ...............`
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bccb  ................
	defb 040h,00eh,03eh,07dh,07dh,03fh,03fh,01fh,01dh,001h,000h,000h,000h,000h,000h,000h	; bcdb  @.>}}??.........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,007h	; bceb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,0f8h	; bcfb  ................
	defb 01fh,03fh,037h,03fh,03fh,03fh,01fh,00fh,000h,000h,000h,000h,000h,000h,000h,000h	; bd0b  .?7???..........
	defb 0e8h,0e8h,0e8h,0f8h,0f8h,0f8h,0f0h,0c0h,000h,000h,000h,000h,000h,000h,000h,000h	; bd1b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd2b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,001h,001h,001h,000h,001h,007h	; bd3b  ................
	defb 000h,000h,008h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd4b  ................
	defb 017h,017h,017h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd5b  ................

; ----------------------------------------------------------------------
; DATOS sprites_pinguino: 12: dos pasos y de frente
;   0xbd6b..0xbeeb  (384 bytes)
DATA_sprites_pinguino:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd6b  ................
	defb 000h,000h,000h,004h,004h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd7b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd8b  ................
	defb 000h,000h,00ch,018h,018h,00ch,000h,000h,000h,00eh,01eh,01ch,000h,000h,000h,000h	; bd9b  ................
	defb 000h,000h,000h,000h,000h,001h,003h,003h,003h,003h,003h,002h,000h,00fh,000h,000h	; bdab  ................
	defb 000h,000h,000h,000h,000h,000h,082h,087h,086h,080h,000h,000h,000h,0a0h,0fch,000h	; bdbb  ................
	defb 000h,003h,007h,007h,007h,006h,004h,004h,004h,004h,01ch,00dh,003h,000h,000h,000h	; bdcb  ................
	defb 0f0h,0fch,0f2h,0e2h,0e2h,0f2h,07ch,078h,078h,070h,0e0h,0e0h,0f0h,000h,000h,000h	; bddb  ......|xxp......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bdeb  ................
	defb 000h,000h,000h,000h,000h,004h,004h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bdfb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; be0b  ................
	defb 000h,000h,000h,00ch,01ch,018h,008h,000h,000h,000h,00eh,01eh,01ch,000h,000h,000h	; be1b  ................
	defb 000h,000h,000h,000h,000h,000h,001h,003h,007h,01fh,00fh,000h,000h,000h,000h,003h	; be2b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,082h,087h,086h,000h,000h,000h,010h,0beh,0e0h	; be3b  ................
	defb 000h,000h,003h,007h,007h,007h,006h,004h,000h,000h,000h,00fh,01fh,003h,000h,000h	; be4b  ................
	defb 000h,0f0h,0fch,0f2h,0e2h,0e2h,0f2h,0fch,078h,078h,0f0h,0e0h,0e0h,0e0h,000h,000h	; be5b  ........xx......
	defb 000h,000h,000h,000h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; be6b  ................
	defb 000h,000h,000h,000h,060h,060h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; be7b  ....``..........
	defb 000h,000h,003h,007h,004h,004h,003h,000h,000h,003h,007h,007h,003h,000h,000h,000h	; be8b  ................
	defb 000h,000h,060h,070h,010h,010h,060h,000h,000h,0e0h,0f0h,0f0h,0e0h,000h,000h,000h	; be9b  ..`p..`.........
	defb 000h,000h,000h,000h,000h,000h,0d0h,091h,013h,000h,000h,000h,000h,000h,001h,007h	; beab  ................
	defb 000h,000h,000h,000h,000h,000h,004h,0c4h,0e4h,004h,004h,004h,004h,000h,040h,0f0h	; bebb  ..............@.
	defb 061h,067h,06ch,068h,068h,068h,02ch,06eh,06ch,06ch,068h,008h,004h,003h,000h,000h	; becb  aglhhh,nllh.....
	defb 0c0h,0f0h,098h,088h,088h,088h,098h,038h,018h,018h,008h,008h,010h,0e0h,000h,000h	; bedb  .......8........

; ----------------------------------------------------------------------
; DATOS sprites_cartel: 2: las letras K.O. y el cartel
;   0xbeeb..0xbf2b  (64 bytes)
DATA_sprites_cartel:
	defb 000h,000h,000h,0c6h,0c6h,0cch,0d8h,0f0h,0d8h,0cch,0c6h,000h,000h,000h,000h,000h	; beeb  ................
	defb 000h,000h,000h,03ch,066h,066h,066h,066h,066h,066h,0bdh,000h,000h,000h,000h,000h	; befb  ...<ffffff......
	defb 001h,001h,0ffh,039h,039h,033h,027h,00fh,027h,033h,039h,0ffh,001h,001h,001h,001h	; bf0b  ...993'.'39.....
	defb 080h,080h,0ffh,0c3h,099h,099h,099h,099h,099h,099h,042h,0ffh,080h,080h,080h,080h	; bf1b  ..........B.....

; ----------------------------------------------------------------------
; DATOS relleno_final: 213 bytes a 0xFF
;   0xbf2b..0xc000  (213 bytes)
DATA_relleno_final:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf2b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf3b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf4b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf5b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf6b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf7b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf8b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf9b  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfab  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfbb  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfcb  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfdb  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfeb  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh	; bffb
