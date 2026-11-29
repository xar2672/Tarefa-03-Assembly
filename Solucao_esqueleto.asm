; Esqueleto NASM x86-64 Linux
global _start

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0x0A
    tam_entrada equ $ - msg_entrada
    msg_saida   db "Digite o nome do arquivo de saída: ", 0x0A
    tam_saida equ $ - msg_saida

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

    movzx eax, byte [byte_arq]  ;eax = primeiro byte da sequência
    call decodifica_utf8        ;eax = code point, ou -1 se inválido
    cmp eax, -1
    je LOOP                     ;sequência inválida: ignora e segue
    mov [code_point], rax

    mov edi, [code_point]       ;valor
    lea rsi, [buffer_hex]       ;buffer
    call gera_string_hexadecimal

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


;os parametros esperados na pilha são (char* nome_arquivo, int modo_abertura) passados em rsi e rdi
    abre_arquivo:
    mov rax, 2  ;syscall open
    syscall
    cmp rax, 0 ;verificação de erros
    jl EXIT
    ret

;os parametros esperados na pilha são (int descritor_arquivo, char* byte_arq) passados em rsi e rdi
    le_byte_arquivo:
    mov rax, 0          ;syscall read
    mov rdx, 1          ;ler apenas 1 byte
    syscall             ;rdi e rsi já estão corretos
    ret

;o parametro esperados na pilha é (int descritor_arquivo) passado em rdi 
    fecha_arquivo:
    mov rax, 3
    syscall
    ret

;os parametros esperados na pilha são (char* buffer, int tam_max) passados em rsi e rdi
le_string:
    mov r8d, 0            ;r8 = contador de caracteres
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
    ret
;os parametros esperados na pilha são (int valor, char* buffer) passados em rsi e rdi
    gera_string_hexadecimal:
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
    ret
