; Esqueleto NASM x86-64 Linux
global _start

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0x0A
    tam_entrada equ $ - msg_entrada
    msg_saida   db "Digite o nome do arquivo de saída: ", 0x0A
    tam_saida equ $ - msg_saida
    msg_hex db "0x",
    tam_hex equ $ - msg_hex

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

section .text

_start:

    ;printf teste para o nasm
    mov rax, 1          ;numero da syscall write
    mov rdi, 1          ; numero da syscall stdout
    lea rsi, [msg_entrada]  ;mensagem salva em memória
    mov rdx, tam_entrada    ; tamanho da msg salva em memória
    syscall

    ;scanf para o nome de entrada
    lea rsi, [nome_entrada]  ; buffer
    mov rdi, 256             ; tam_max
    call le_string           


    ; pede o nome de saída
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_saida]
    mov rdx, tam_saida
    syscall
    
    ;scanf para o nome de saida
    lea rsi, [nome_saida]  ; buffer
    mov rdi, 256             ; tam_max
    call le_string           ; rax = tamanho do nome

    ;abre o arquivo de entrada (somente leitura)
    lea rdi, [nome_entrada]   ;carrega o nome do arquivo lido
    mov rsi, 0                ;O_RDONLY 
    mov rdx, 0                ;mode = 0
    call abre_arquivo 
    mov [descr_entrada], rax  ;salva o valor de rax 

    ; abre o arquivo de saída
    lea rdi, [nome_saida]
    mov rsi, 577                ;O_WRONLY  O_CREAT  O_TRUNC 
    mov rdx, 0o644              ;permissões rw-r--r--
    call abre_arquivo
    mov [descr_saida], rax

    ;loop para ler cada byte do arquivo
    LOOP:
    mov rdi, [descr_entrada]
    lea rsi, [byte_arq]
    call le_byte_arquivo    ;saida em rax
    cmp rax, 1
    jne CLOSE             ; 0=EOF <0= erro de leitura

    movzx rax, byte [byte_arq]  ;eax = primeiro byte da sequência
    call decodifica_utf8        ;eax = code point, ou -1 se inválido
    cmp eax, -1
    je LOOP                     ;sequência inválida: ignora e segue
    mov [code_point], rax

    mov rdi, [code_point]       ;valor
    lea rsi, [buffer_hex]       ;buffer
    call gera_string_hexadecimal

    call prefixo_hex    ;grava "0x" antes do número

    mov rdi, [descr_saida]
    lea rsi, [buffer_hex]
    call grava_string_arquivo
    jmp LOOP

    CLOSE:
    mov rdi, [descr_entrada]
    call fecha_arquivo
    mov rdi, [descr_saida]
    call fecha_arquivo
    EXIT:
    mov rax,60
    mov rdi, 0
    syscall

; escreve "0x" no arquivo de saída; altera rax, rdi, rsi, rdx
prefixo_hex:
    mov rax, 1                  ; sys_write
    mov rdi, [descr_saida]      ; arquivo de saída
    lea rsi, [msg_hex]
    mov rdx, tam_hex
    syscall
    ret

;os parametros esperados na pilha são (char* nome_arquivo, int modo_abertura) passados em rsi e rdi
abre_arquivo:
    mov rax, 2  ;syscall open
    syscall
    cmp rax, 0 ;verificação de erros
    jl EXIT
    ret

;os parametros esperados na pilha são (int descritor_arquivo, char* byte_arq) passados em rsi e rdi
le_byte_arquivo:
    mov rax, 0          ; syscall read
    mov rdx, 1          ; ler apenas 1 byte
    syscall             ; rdi e rsi já estão corretos
    ret

;o parametro esperados na pilha é (int descritor_arquivo) passado em rdi 
fecha_arquivo:
    mov rax, 3
    syscall
    ret

;os parametros esperados na pilha são (char* buffer, int tam_max) passados em rsi e rdi
le_string:
    mov r8, 0            ;r8 = contador de caracteres
    mov r9, rdi         ;r9 = tam_max 

    cmp r9, 0
    jle .fim                ;tam_max<= 0: não há espaço nem para o NUL
    dec r9                  ;reserva 1 byte para o NUL

.loop:
    cmp r8, r9              ;numero de caracters > tamanho do buffer em rdi
    jge .termina

    mov rax, 0            ;sys_read
    mov rdi, 0            ;stdin
    mov rdx, 1              ;lê 1 byte em [rsi]
    syscall

    cmp rax, 1              ;EOF=0 erro <0
    jne .termina

    cmp byte [rsi], 10      ;ENTER tem esse valor
    je .termina

    inc rsi                 ;avança no buffer
    inc r8                  ;conta o caractere
    jmp .loop

.termina:
    mov byte [rsi], 0       ;termina com NUL (sobrescreve o '\n', se houver)

.fim:
    mov rax, r8             ;retorno
    ret
;o parametro esperado na pilha é (char* buffer) passado em rsi

escreve_string:
    mov rdx, rax
    mov rax, 1 
    mov rdi, 1    
    syscall
    ret
    

;os parametros esperados na pilha são (int descritor_arquivo, char* buffer) passados em rsi e rdi
grava_string_arquivo:
    xor rdx, rdx                    ; rdx será o tamanho da string (strlen)
.conta_tam:
    cmp byte [rsi + rdx], 0
    je .escreve
    inc rdx
    jmp .conta_tam

.escreve:
    test rdx, rdx
    jz .fim
    mov rax, 1                      ; sys_write
    ; rdi = descritor, rsi = buffer, rdx = tamanho
    syscall
.fim:
    ret
;os parametros esperados na pilha são (int valor, char* buffer) passados em rsi e rdi

gera_string_hexadecimal:
    push rbx                    ; preserva rbx (registrador callee-saved)
    mov rax, rdi                ; rax = valor a converter
    mov rdi, rsi                ; rdi = ponteiro de escrita no buffer
    xor rcx, rcx                ; contador de dígitos empilhados

    ; Caso especial: valor == 0
    test rax, rax
    jnz .extrai_digitos
    mov byte [rdi], '0'
    inc rdi
    jmp .finaliza

.extrai_digitos:
    mov rbx, rax
    and rbx, 0x0F               ; isola os 4 bits menos significativos (0..15)
    cmp bl, 9
    jbe .eh_numero
    add bl, 'A' - 10            ; 10..15 -> 'A'..'F'
    jmp .empilha
.eh_numero:
    add bl, '0'                 ; 0..9 -> '0'..'9'
.empilha:
    push rbx                    ; empilha para inverter a ordem depois
    inc rcx
    shr rax, 4                  ; avança para o próximo dígito hex (divide por 16)
    test rax, rax
    jnz .extrai_digitos

.grava_buffer:
    pop rbx                     ; desempilha na ordem correta
    mov [rdi], bl
    inc rdi
    dec rcx
    jnz .grava_buffer

.finaliza:
    mov byte [rdi], 10          ; '\n' (quebra de linha por code point)
    inc rdi
    mov byte [rdi], 0           ; terminador nulo '\0'
    pop rbx
    ret

    ; TODO: solicitar e ler nome do arquivo de entrada
    ; TODO: solicitar e ler nome do arquivo de saída
    ; TODO: abrir arquivos usando abre_arquivo
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; TODO: fechar os arquivos e encerrar com sys_exit
    ;jmp fim_programa
    ; parâmetro: rax = primeiro byte da sequência (já lido pelo LACO)
; lê os bytes de continuação de [descr_entrada], se houver
; retorno: rax = code point, ou -1 se a sequência for inválida
; usa: rcx, r8 (code point), r9 (continuações restantes), r10 (menor valor válido)
decodifica_utf8:
    cmp rax, 0x80
    jb .UM_BYTE                 ;0xxxxxxx: ASCII
    cmp rax, 0xC0
    jb .INVALIDO                ;10xxxxxx: continuação sem início
    cmp rax, 0xE0
    jb .DOIS_BYTES              ;110xxxxx
    cmp rax, 0xF0
    jb .TRES_BYTES              ;1110xxxx
    cmp rax, 0xF8
    jb .QUATRO_BYTES            ;11110xxx
    jmp .INVALIDO               ;0xF8 a 0xFF nunca iniciam sequência

.UM_BYTE:
    ret                         ;o próprio byte já é o code point

.DOIS_BYTES:
    and rax, 0x1F               ;mante os 5 bits uteis
    mov r8, rax
    mov r9, 1                   ;1 byte de continuacao
    mov r10, 0x80               ;menor code point que usa 2 bytes
    jmp .CONTINUACAO

.TRES_BYTES:
    and rax, 0x0F               ;mantem os 4 bits uteis
    mov r8, rax
    mov r9, 2
    mov r10, 0x800
    jmp .CONTINUACAO

.QUATRO_BYTES:
    and rax, 0x07               ;mantem os 3 bits uteis
    mov r8, rax
    mov r9, 3
    mov r10, 0x10000

.CONTINUACAO:
    cmp r9, 0
    je .VALIDO                  ;leu todos os bytes

    mov rdi, [descr_entrada]
    lea rsi, [byte_arq]
    call le_byte_arquivo        ;rax = bytes lidos
    cmp rax, 1
    jne .INVALIDO               ;arquivo acabou no meio do caractere

    movzx rax, byte [byte_arq]
    mov rcx, rax
    and rcx, 0xC0
    cmp rcx, 0x80               ;precisa ser 10xxxxxx
    jne .INVALIDO

    and rax, 0x3F               ;6 bits uteis
    shl r8, 6                   ;abre espaço
    or r8, rax                  ;junta os bits
    dec r9
    jmp .CONTINUACAO

.VALIDO:
    cmp r8, r10
    jb .INVALIDO                ;codificação maior que o necessário
    cmp r8, 0x10FFFF
    ja .INVALIDO                ;acima do maximo
    cmp r8, 0xD800
    jb .OK
    cmp r8, 0xDFFF
    jbe .ERRO               ;surrogates nao sao caracteres validos
.OK:
    mov rax, r8                 ;retorno: code point
    ret

.ERRO:
    mov rax, -1
    ret
.INVALIDO:
    mov rax, -1
    ret
