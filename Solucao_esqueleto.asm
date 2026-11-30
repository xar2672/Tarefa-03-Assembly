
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
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_entrada]
    mov rdx, tam_entrada
    syscall

    ;scanf para o nome de entrada
    lea rsi, [nome_entrada]  ; buffer
    mov rdi, 256             ; tam_max
    call le_string           ; rax = tamanho do nome


    ; chamada da função write(buffer, bytes_read)
    lea rsi, [nome_entrada]
    call escreve_string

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
    
    lea rsi, [nome_saida] ;buffer
    call escreve_string


    EXIT: 
    mov rax,60
    mov rdi, 0
    syscall


;os parametros esperados na pilha são (char* nome_arquivo, int modo_abertura) passados em rsi e rdi
    abre_arquivo:
        mov rax, 2  ;syscall open
        mov rdi, 'arquivo'
        mov rsi, 0 ; modo somente leitura
        cmp rax, 0 ; verificação de erros
        jl EXIT
        ret

;os parametros esperados na pilha são (int descritor_arquivo, char* byte_arq) passados em rsi e rdi
    le_byte_arquivo:
        mov rax, 0          ; syscall read
        mov rdx, 1          ; ler apenas 1 byte
        syscall             ; rdi e rsi já estão corretos
        ret

;o parametro esperados na pilha é (int descritor_arquivo) passado em rsi 
    fecha_arquivo:
        mov rax, 3
        mov rdi, 12
        syscall
        ret

;os parametros esperados na pilha são (char* buffer, int tam_max) passados em rsi e rdi
le_string:
    xor r8d, r8d            ; r8 = contador de caracteres
    movsxd r9, edi          ; r9 = tam_max (int de 32 bits)

    test r9, r9
    jle .fim                ; tam_max <= 0: não há espaço nem para o NUL
    dec r9                  ; reserva 1 byte para o NUL

.loop:
    cmp r8, r9              ; atingiu o limite?
    jge .termina

    xor eax, eax            ; sys_read
    xor edi, edi            ; stdin
    mov edx, 1              ; lê 1 byte em [rsi]
    syscall

    cmp rax, 1              ; EOF (0) ou erro (< 0)?
    jne .termina

    cmp byte [rsi], 10      ; ENTER ('\n')?
    je .termina

    inc rsi                 ; avança no buffer
    inc r8                  ; conta o caractere
    jmp .loop

.termina:
    mov byte [rsi], 0       ; termina com NUL (sobrescreve o '\n', se houver)

.fim:
    mov rax, r8             ; retorno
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
