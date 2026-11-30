include Irvine32.inc
option casemap:none

GetLogicalDrives PROTO

.data
mensajeEspera BYTE "Esperando memoria USB...", 0
mensajeDetectada BYTE "USB detectada: ", 0
mensajeLeyendo BYTE "Leyendo archivo...", 0
mensajeLectura BYTE "Lectura ", 0
mensajeCentigrados BYTE " C", 0
mensajeFinal BYTE "Proceso terminado. Puede retirar la USB.", 0
mensajeErrorAbrir BYTE "Error al abrir lecturas.csv", 0
mensajeErrorFormato BYTE "Error en el formato de lecturas.csv", 0
mensajeErrorGuardar BYTE "Error al guardar resultados.csv", 0
campoLimpio BYTE 60 DUP(' '), 0
rutaPerfil BYTE "X:\sensor.ini", 0
rutaLecturas BYTE "X:\lecturas.csv", 0
rutaResultados BYTE "X:\resultados.csv", 0
claveSitio BYTE "SITIO=", 0
claveIntervalo BYTE "INTERVALO_MS=", 0
encabezadoLecturas BYTE "temperatura_c", 0
encabezadoResultados BYTE "sitio,numero,temperatura_c", 13, 10, 0
mascaraAnterior DWORD 0
mascaraActual DWORD 0
mascaraPendientes DWORD 0
letraProbada DWORD 0
intentos BYTE 26 DUP(0)
sitio BYTE 32 DUP(0)
intervalo DWORD 0
haySitio DWORD 0
hayIntervalo DWORD 0
encabezadoVisto DWORD 0
cantidadLecturas DWORD 0
indiceLectura DWORD 0
bufferPerfil BYTE 513 DUP(0)
bufferLecturas BYTE 4097 DUP(0)
bufferLinea BYTE 128 DUP(0)
bufferTexto BYTE 128 DUP(0)
bufferResultados BYTE 16384 DUP(0)
temperaturas BYTE 3200 DUP(0)

.code
MostrarMensaje PROC USES eax ecx edx, atributo:DWORD, texto:DWORD
    mov eax, atributo
    call SetTextColor
    mov edx, 0200h
    call Gotoxy
    mov edx, OFFSET campoLimpio
    call WriteString
    mov edx, 0200h
    call Gotoxy
    mov edx, texto
    call WriteString
    ret
MostrarMensaje ENDP

AgregarCadena PROC USES eax esi
ac_letra:
    mov al, [esi]
    cmp al, 0
    je ac_fin
    mov [edi], al
    inc esi
    inc edi
    jmp ac_letra
ac_fin:
    mov [edi], al
    ret
AgregarCadena ENDP

AgregarCaracter PROC USES eax, caracter:DWORD
    mov eax, caracter
    mov [edi], al
    inc edi
    mov al, 0
    mov [edi], al
    ret
AgregarCaracter ENDP

AgregarNumero PROC USES eax ebx ecx edx, numero:DWORD
    mov eax, numero
    mov ebx, 10
    mov ecx, 0
an_dividir:
    mov edx, 0
    div ebx
    push edx
    inc ecx
    cmp eax, 0
    jne an_dividir
an_escribir:
    pop edx
    add dl, '0'
    mov [edi], dl
    inc edi
    loop an_escribir
    mov al, 0
    mov [edi], al
    ret
AgregarNumero ENDP

SaltarBom PROC USES eax
    mov al, [esi]
    cmp al, 0EFh
    jne sb_fin
    inc esi
    mov al, [esi]
    cmp al, 0BBh
    jne sb_regresarUno
    inc esi
    mov al, [esi]
    cmp al, 0BFh
    jne sb_regresarDos
    inc esi
    ret
sb_regresarDos:
    dec esi
sb_regresarUno:
    dec esi
sb_fin:
    ret
SaltarBom ENDP

LeerLinea PROC USES ecx edi
    mov al, [esi]
    cmp al, 0
    je ll_fin
    mov edi, OFFSET bufferLinea
    mov ecx, 0
ll_espacios:
    mov al, [esi]
    cmp al, ' '
    jne ll_copiar
    inc esi
    jmp ll_espacios
ll_copiar:
    mov al, [esi]
    cmp al, 0
    je ll_recortar
    cmp al, 13
    je ll_recortar
    cmp al, 10
    je ll_recortar
    cmp ecx, 126
    jae ll_avanzar
    mov [edi], al
    inc edi
    inc ecx
ll_avanzar:
    inc esi
    jmp ll_copiar
ll_recortar:
    cmp ecx, 0
    je ll_cerrar
    dec edi
    mov al, [edi]
    cmp al, ' '
    jne ll_restaurar
    dec ecx
    jmp ll_recortar
ll_restaurar:
    inc edi
ll_cerrar:
    mov al, 0
    mov [edi], al
    mov al, [esi]
    cmp al, 13
    jne ll_salto
    inc esi
ll_salto:
    mov al, [esi]
    cmp al, 10
    jne ll_listo
    inc esi
ll_listo:
    mov eax, 1
    ret
ll_fin:
    mov eax, 0
    ret
LeerLinea ENDP

ValorDeClave PROC USES ebx esi edi, clave:DWORD
    mov esi, clave
    mov edi, OFFSET bufferLinea
vc_comparar:
    mov al, [esi]
    cmp al, 0
    je vc_coincide
    mov bl, [edi]
    cmp al, bl
    jne vc_diferente
    inc esi
    inc edi
    jmp vc_comparar
vc_coincide:
    mov eax, edi
    ret
vc_diferente:
    mov eax, 0
    ret
ValorDeClave ENDP

LineaIgual PROC USES ebx esi edi, texto:DWORD
    mov esi, texto
    mov edi, OFFSET bufferLinea
li_comparar:
    mov al, [esi]
    mov bl, [edi]
    cmp al, bl
    jne li_diferente
    cmp al, 0
    je li_igual
    inc esi
    inc edi
    jmp li_comparar
li_igual:
    mov eax, 1
    ret
li_diferente:
    mov eax, 0
    ret
LineaIgual ENDP

GuardarSitio PROC USES ecx esi edi, texto:DWORD
    mov esi, texto
gs_espacios:
    mov al, [esi]
    cmp al, ' '
    jne gs_iniciar
    inc esi
    jmp gs_espacios
gs_iniciar:
    mov edi, OFFSET sitio
    mov ecx, 0
gs_letra:
    mov al, [esi]
    cmp al, 0
    je gs_cerrar
    cmp al, ','
    je gs_invalido
    cmp ecx, 31
    jae gs_invalido
    mov [edi], al
    inc edi
    inc esi
    inc ecx
    jmp gs_letra
gs_cerrar:
    cmp ecx, 0
    je gs_invalido
    mov al, 0
    mov [edi], al
    mov eax, 1
    ret
gs_invalido:
    mov eax, 0
    ret
GuardarSitio ENDP

ConvertirIntervalo PROC USES ebx ecx edx esi, texto:DWORD
    mov esi, texto
ci_espacios:
    mov bl, [esi]
    cmp bl, ' '
    jne ci_iniciar
    inc esi
    jmp ci_espacios
ci_iniciar:
    mov eax, 0
    mov ecx, 0
ci_digito:
    mov bl, [esi]
    cmp bl, '0'
    jb ci_fin
    cmp bl, '9'
    ja ci_fin
    cmp ecx, 7
    jae ci_invalido
    sub bl, '0'
    mov edx, 10
    mul edx
    mov edx, 0
    mov dl, bl
    add eax, edx
    inc esi
    inc ecx
    jmp ci_digito
ci_fin:
    cmp bl, 0
    jne ci_invalido
    cmp ecx, 0
    je ci_invalido
    cmp eax, 0
    je ci_invalido
    cmp eax, 600000
    ja ci_invalido
    ret
ci_invalido:
    mov eax, 0
    ret
ConvertirIntervalo ENDP

InterpretarPerfil PROC USES ebx ecx edx esi edi
    mov haySitio, 0
    mov hayIntervalo, 0
    mov esi, OFFSET bufferPerfil
    call SaltarBom
ip_linea:
    call LeerLinea
    cmp eax, 0
    je ip_fin
    push OFFSET claveSitio
    call ValorDeClave
    cmp eax, 0
    je ip_buscarIntervalo
    push eax
    call GuardarSitio
    cmp eax, 0
    je ip_invalido
    mov haySitio, 1
    jmp ip_linea
ip_buscarIntervalo:
    push OFFSET claveIntervalo
    call ValorDeClave
    cmp eax, 0
    je ip_linea
    push eax
    call ConvertirIntervalo
    cmp eax, 0
    je ip_invalido
    mov intervalo, eax
    mov hayIntervalo, 1
    jmp ip_linea
ip_fin:
    cmp haySitio, 0
    je ip_invalido
    cmp hayIntervalo, 0
    je ip_invalido
    mov eax, 1
    ret
ip_invalido:
    mov eax, 0
    ret
InterpretarPerfil ENDP

TemperaturaValida PROC USES ecx esi
    mov esi, OFFSET bufferLinea
    mov ecx, 0
    mov al, [esi]
    cmp al, '-'
    je tv_signo
    cmp al, '+'
    jne tv_enteros
tv_signo:
    inc esi
tv_enteros:
    mov al, [esi]
    cmp al, '0'
    jb tv_punto
    cmp al, '9'
    ja tv_punto
    inc esi
    inc ecx
    jmp tv_enteros
tv_punto:
    cmp ecx, 0
    je tv_invalida
    mov al, [esi]
    cmp al, 0
    je tv_longitud
    cmp al, '.'
    jne tv_invalida
    inc esi
    mov ecx, 0
tv_decimales:
    mov al, [esi]
    cmp al, '0'
    jb tv_finDecimales
    cmp al, '9'
    ja tv_finDecimales
    inc esi
    inc ecx
    jmp tv_decimales
tv_finDecimales:
    cmp ecx, 0
    je tv_invalida
    mov al, [esi]
    cmp al, 0
    jne tv_invalida
tv_longitud:
    mov eax, esi
    sub eax, OFFSET bufferLinea
    cmp eax, 15
    ja tv_invalida
    mov eax, 1
    ret
tv_invalida:
    mov eax, 0
    ret
TemperaturaValida ENDP

InterpretarLecturas PROC USES ebx esi edi
    mov cantidadLecturas, 0
    mov encabezadoVisto, 0
    mov esi, OFFSET bufferLecturas
    call SaltarBom
il_linea:
    call LeerLinea
    cmp eax, 0
    je il_fin
    cmp bufferLinea, 0
    je il_linea
    cmp encabezadoVisto, 0
    jne il_dato
    push OFFSET encabezadoLecturas
    call LineaIgual
    cmp eax, 0
    je il_invalido
    mov encabezadoVisto, 1
    jmp il_linea
il_dato:
    cmp cantidadLecturas, 200
    jae il_invalido
    call TemperaturaValida
    cmp eax, 0
    je il_invalido
    mov eax, cantidadLecturas
    shl eax, 4
    add eax, OFFSET temperaturas
    mov edi, eax
    mov ebx, OFFSET bufferLinea
il_copiar:
    mov al, [ebx]
    mov [edi], al
    inc ebx
    inc edi
    cmp al, 0
    jne il_copiar
    inc cantidadLecturas
    jmp il_linea
il_fin:
    cmp encabezadoVisto, 0
    je il_invalido
    cmp cantidadLecturas, 0
    je il_invalido
    mov eax, 1
    ret
il_invalido:
    mov eax, 0
    ret
InterpretarLecturas ENDP

LeerArchivo PROC USES ebx ecx edx edi, ruta:DWORD, buffer:DWORD, capacidad:DWORD
    mov edx, ruta
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je la_falla
    mov ebx, eax
    mov edx, buffer
    mov ecx, capacidad
    call ReadFromFile
    jc la_falloLectura
    mov edi, eax
    mov eax, ebx
    call CloseFile
    cmp eax, 0
    je la_falla
    cmp edi, capacidad
    jae la_falla
    mov edx, buffer
    add edx, edi
    mov al, 0
    mov [edx], al
    mov eax, edi
    ret
la_falloLectura:
    mov eax, ebx
    call CloseFile
la_falla:
    mov eax, -1
    ret
LeerArchivo ENDP

EscribirArchivo PROC USES ebx ecx edx, ruta:DWORD, buffer:DWORD, longitud:DWORD
    mov edx, ruta
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je ea_falla
    mov ebx, eax
    mov edx, buffer
    mov ecx, longitud
    call WriteToFile
    jc ea_falloEscritura
    cmp eax, longitud
    jne ea_falloEscritura
    mov eax, ebx
    call CloseFile
    cmp eax, 0
    je ea_falla
    mov eax, 1
    ret
ea_falloEscritura:
    mov eax, ebx
    call CloseFile
ea_falla:
    mov eax, 0
    ret
EscribirArchivo ENDP

IntentarPerfil PROC USES ebx ecx edx esi edi, letra:DWORD
    mov eax, letra
    mov rutaPerfil, al
    push 512
    push OFFSET bufferPerfil
    push OFFSET rutaPerfil
    call LeerArchivo
    cmp eax, 0
    jl ipf_falla
    call InterpretarPerfil
    ret
ipf_falla:
    mov eax, 0
    ret
IntentarPerfil ENDP

EsperarMemoria PROC PUBLIC USES ebx ecx edx esi edi
    push OFFSET mensajeEspera
    push 7
    call MostrarMensaje
em_sondear:
    call GetLogicalDrives
    mov mascaraActual, eax
    mov ebx, mascaraAnterior
    not ebx
    and ebx, eax
    mov mascaraAnterior, eax
    mov ecx, 0
    mov edx, 1
em_unidad:
    test ebx, edx
    jz em_presente
    or mascaraPendientes, edx
    mov intentos[ecx], 0
em_presente:
    test mascaraActual, edx
    jnz em_revisar
    mov eax, edx
    not eax
    and mascaraPendientes, eax
    jmp em_siguiente
em_revisar:
    test mascaraPendientes, edx
    jz em_siguiente
    mov eax, ecx
    add eax, 'A'
    mov letraProbada, eax
    push eax
    call IntentarPerfil
    cmp eax, 0
    jne em_encontrada
    inc intentos[ecx]
    cmp intentos[ecx], 6
    jb em_siguiente
    mov eax, edx
    not eax
    and mascaraPendientes, eax
    jmp em_siguiente
em_encontrada:
    mov eax, edx
    not eax
    and mascaraPendientes, eax
    mov eax, letraProbada
    ret
em_siguiente:
    shl edx, 1
    inc ecx
    cmp ecx, 26
    jb em_unidad
    mov eax, 500
    call Delay
    jmp em_sondear
EsperarMemoria ENDP

MostrarDetectada PROC PUBLIC USES esi edi
    mov edi, OFFSET bufferTexto
    mov esi, OFFSET mensajeDetectada
    call AgregarCadena
    mov esi, OFFSET sitio
    call AgregarCadena
    push OFFSET bufferTexto
    push 3
    call MostrarMensaje
    mov eax, 1500
    call Delay
    mov eax, 1
    ret
MostrarDetectada ENDP

AbrirLecturas PROC PUBLIC USES ebx ecx edx esi edi, unidad:DWORD
    push OFFSET mensajeLeyendo
    push 31
    call MostrarMensaje
    mov eax, unidad
    mov rutaLecturas, al
    push 4096
    push OFFSET bufferLecturas
    push OFFSET rutaLecturas
    call LeerArchivo
    cmp eax, 0
    jl abl_errorAbrir
    call InterpretarLecturas
    cmp eax, 0
    je abl_errorFormato
    mov eax, 1500
    call Delay
    mov eax, 1
    ret
abl_errorAbrir:
    push OFFSET mensajeErrorAbrir
    push 12
    call MostrarMensaje
    mov eax, 0
    ret
abl_errorFormato:
    push OFFSET mensajeErrorFormato
    push 12
    call MostrarMensaje
    mov eax, 0
    ret
AbrirLecturas ENDP

MostrarLecturas PROC PUBLIC USES ebx esi edi
    mov ebx, OFFSET temperaturas
    mov indiceLectura, 1
ml_lectura:
    mov eax, indiceLectura
    cmp eax, cantidadLecturas
    ja ml_fin
    mov edi, OFFSET bufferTexto
    mov esi, OFFSET mensajeLectura
    call AgregarCadena
    push indiceLectura
    call AgregarNumero
    push 58
    call AgregarCaracter
    push 32
    call AgregarCaracter
    mov esi, ebx
    call AgregarCadena
    mov esi, OFFSET mensajeCentigrados
    call AgregarCadena
    push OFFSET bufferTexto
    push 10
    call MostrarMensaje
    mov eax, intervalo
    call Delay
    add ebx, 16
    inc indiceLectura
    jmp ml_lectura
ml_fin:
    mov eax, 1
    ret
MostrarLecturas ENDP

GuardarResultados PROC PUBLIC USES ebx ecx edx esi edi, unidad:DWORD
    mov eax, unidad
    mov rutaResultados, al
    mov edi, OFFSET bufferResultados
    mov esi, OFFSET encabezadoResultados
    call AgregarCadena
    mov ebx, OFFSET temperaturas
    mov indiceLectura, 1
gr_fila:
    mov eax, indiceLectura
    cmp eax, cantidadLecturas
    ja gr_escribir
    mov esi, OFFSET sitio
    call AgregarCadena
    push 44
    call AgregarCaracter
    push indiceLectura
    call AgregarNumero
    push 44
    call AgregarCaracter
    mov esi, ebx
    call AgregarCadena
    push 13
    call AgregarCaracter
    push 10
    call AgregarCaracter
    add ebx, 16
    inc indiceLectura
    jmp gr_fila
gr_escribir:
    mov eax, edi
    sub eax, OFFSET bufferResultados
    push eax
    push OFFSET bufferResultados
    push OFFSET rutaResultados
    call EscribirArchivo
    cmp eax, 0
    je gr_error
    mov eax, 1
    ret
gr_error:
    push OFFSET mensajeErrorGuardar
    push 12
    call MostrarMensaje
    mov eax, 0
    ret
GuardarResultados ENDP

MostrarFinal PROC PUBLIC
    push OFFSET mensajeFinal
    push 10
    call MostrarMensaje
    mov eax, 1
    ret
MostrarFinal ENDP

EsperarRetiro PROC PUBLIC USES ebx ecx edx, unidad:DWORD
    mov ebx, unidad
    sub ebx, 'A'
er_sondear:
    call GetLogicalDrives
    mov edx, eax
    mov ecx, ebx
    cmp ecx, 0
    je er_probar
er_desplazar:
    shr edx, 1
    loop er_desplazar
er_probar:
    test edx, 1
    jz er_retirada
    mov eax, 500
    call Delay
    jmp er_sondear
er_retirada:
    mov mascaraAnterior, eax
    mov eax, 1
    ret
EsperarRetiro ENDP
END