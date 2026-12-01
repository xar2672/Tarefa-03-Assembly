; Esqueleto NASM x86-64 Linux
global _start

section .data
; ================================
; Textos exibidos ao usuário
; ================================
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0x0A
    tam_entrada equ $ - msg_entrada
    msg_saida   db "Digite o nome do arquivo de saída: ", 0x0A
    tam_saida equ $ - msg_saida
    msg_hex db "0x",
    tam_hex equ $ - msg_hex

section .bss
; ================================
; Buffers, descritores e resultados
; ================================
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

section .text

_start:

    ; Exibe o pedido do nome do arquivo de entrada.
    mov rax, 1              ; sys_write
    mov rdi, 1              ; stdout
    lea rsi, [msg_entrada]  ; endereço da mensagem
    mov rdx, tam_entrada    ; tamanho da mensagem
    syscall

    ; Lê o nome do arquivo de entrada digitado pelo usuário.
    lea rsi, [nome_entrada]  ; buffer de destino
    mov rdi, 256             ; tamanho máximo
    call le_string           


    ; Exibe o pedido do nome do arquivo de saída.
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_saida]
    mov rdx, tam_saida
    syscall
    
    ; Lê o nome do arquivo de saída digitado pelo usuário.
    lea rsi, [nome_saida]  ; buffer de destino
    mov rdi, 256             ; tamanho máximo
    call le_string           ; rax = tamanho do nome lido

    ; Abre o arquivo de entrada somente para leitura.
    lea rdi, [nome_entrada]   ; nome do arquivo
    mov rsi, 0                ; O_RDONLY
    mov rdx, 0                ; modo não utilizado na leitura
    call abre_arquivo 
    mov [descr_entrada], rax  ; salva o descritor

    ; Abre o arquivo de saída, criando-o ou truncando-o.
    lea rdi, [nome_saida]
    mov rsi, 577                ; O_WRONLY | O_CREAT | O_TRUNC
    mov rdx, 0o644              ; permissões rw-r--r--
    call abre_arquivo
    mov [descr_saida], rax

        ; Lê o arquivo de entrada um byte por vez.
    LOOP:
    mov rdi, [descr_entrada]
    lea rsi, [byte_arq]
    call le_byte_arquivo    ; rax = número de bytes lidos
    cmp rax, 1
    jne CLOSE               ; 0 = EOF; negativo = erro de leitura

    ; Interpreta o byte como início de uma sequência UTF-8.
    movzx rax, byte [byte_arq]
    call decodifica_utf8        ; rax = code point, ou -1 se inválido
    cmp eax, -1
    je LOOP                     ; ignora sequências inválidas
    mov [code_point], rax

    ; Converte o code point em texto hexadecimal.
    mov rdi, [code_point]       ; valor
    lea rsi, [buffer_hex]       ; buffer de destino
    call gera_string_hexadecimal

    call prefixo_hex            ; grava "0x" antes do número

    mov rdi, [descr_saida]
    lea rsi, [buffer_hex]
    call grava_string_arquivo
    jmp LOOP

    ; Fecha os arquivos e encerra o processo.
    CLOSE:
    mov rdi, [descr_entrada]
    call fecha_arquivo
    mov rdi, [descr_saida]
    call fecha_arquivo
    EXIT:
    mov rax,60
    mov rdi, 0
    syscall

; Escreve "0x" no arquivo de saída.
; Entrada: [descr_saida] contém o descritor do arquivo.
; Registradores alterados: rax, rdi, rsi, rdx
prefixo_hex:
    mov rax, 1                  ; sys_write
    mov rdi, [descr_saida]      ; arquivo de saída
    lea rsi, [msg_hex]          ; texto "0x"
    mov rdx, tam_hex
    syscall
    ret

; Abre um arquivo usando uma syscall do Linux.
; Entrada:
;   rdi = nome do arquivo
;   rsi = flags de abertura
;   rdx = modo das permissões
; Saída:
;   rax = descritor do arquivo, ou negativo em caso de erro
abre_arquivo:
    mov rax, 2  ; sys_open
    syscall
    cmp rax, 0  ; verifica se houve erro
    jl EXIT
    ret

; Lê exatamente um byte de um arquivo.
; Entrada:
;   rdi = descritor do arquivo
;   rsi = endereço do buffer
; Saída:
;   rax = 1: byte lido, 0: fim do arquivo, negativo: erro
le_byte_arquivo:
    mov rax, 0          ; sys_read
    mov rdx, 1          ; tamanho da leitura
    syscall
    ret

; Fecha um arquivo.
; Entrada:
;   rdi = descritor do arquivo
fecha_arquivo:
    mov rax, 3
    syscall
    ret

; Lê uma linha da entrada padrão e termina o texto com '\0'.
; Entrada:
;   rsi = buffer de destino
;   rdi = tamanho máximo do buffer
; Saída:
;   rax = quantidade de caracteres lidos
le_string:
    mov r8, 0            ; contador de caracteres
    mov r9, rdi          ; tamanho máximo do buffer

    cmp r9, 0
    jle .fim             ; não há espaço nem para o terminador NUL
    dec r9               ; reserva um byte para o NUL

.loop:
    cmp r8, r9              ; verifica se o buffer ainda possui espaço
    jge .termina

    mov rax, 0              ; sys_read
    mov rdi, 0              ; stdin
    mov rdx, 1              ; lê um byte no endereço em rsi
    syscall

    cmp rax, 1              ; 0 = EOF; negativo = erro
    jne .termina

    cmp byte [rsi], 10      ; Enter termina a leitura
    je .termina

    inc rsi                 ; avança o ponteiro do buffer
    inc r8                  ; conta o caractere lido
    jmp .loop

.termina:
    mov byte [rsi], 0       ; termina com NUL

.fim:
    mov rax, r8             ; retorna a quantidade de caracteres
    ret

; Escreve uma string no terminal.
; Entrada:
;   rsi = buffer da string
;   rax = tamanho da string
escreve_string:
    mov rdx, rax
    mov rax, 1 
    mov rdi, 1    
    syscall
    ret
    

; Escreve uma string terminada em NUL em um arquivo.
; Entrada:
;   rdi = descritor do arquivo
;   rsi = endereço do buffer
grava_string_arquivo:
    xor rdx, rdx                    ; rdx será o tamanho da string
.conta_tam:
    cmp byte [rsi + rdx], 0
    je .escreve
    inc rdx
    jmp .conta_tam

.escreve:
    test rdx, rdx
    jz .fim
    mov rax, 1                      ; sys_write
    ; rdi = descritor; rsi = buffer; rdx = tamanho
    syscall
.fim:
    ret

; Converte um inteiro sem sinal em uma string hexadecimal ASCII.
; Entrada:
;   rdi = valor a converter
;   rsi = buffer de destino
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
    ; Extrai os quatro bits menos significativos.
    mov rbx, rax
    and rbx, 0x0F               ; isola o próximo dígito (0..15)
    cmp bl, 9
    jbe .eh_numero
    add bl, 'A' - 10            ; 10..15 -> 'A'..'F'
    jmp .empilha
.eh_numero:
    add bl, '0'                 ; 0..9 -> '0'..'9'
.empilha:
    push rbx                    ; empilha para inverter a ordem dos dígitos
    inc rcx
    shr rax, 4                  ; avança para o próximo grupo de 4 bits
    test rax, rax
    jnz .extrai_digitos

.grava_buffer:
    pop rbx                     ; desempilha do dígito mais significativo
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

; Decodifica uma sequência UTF-8 iniciada pelo byte em rax.
; Entrada:
;   rax = primeiro byte da sequência
; Saída:
;   rax = code point Unicode válido, ou -1 se a sequência for inválida
;
; Registradores internos:
;   r8  = code point sendo reconstruído
;   r9  = quantidade de bytes de continuação restantes
;   r10 = menor code point válido para a quantidade de bytes usada
decodifica_utf8:
    ; Sequência ASCII: 0xxxxxxx
    cmp rax, 0x80
    jb .UM_BYTE
    ; 10xxxxxx isolado não pode iniciar uma sequência.
    cmp rax, 0xC0
    jb .INVALIDO
    ; Dois bytes: 110xxxxx 10xxxxxx
    cmp rax, 0xE0
    jb .DOIS_BYTES
    ; Três bytes: 1110xxxx 10xxxxxx 10xxxxxx
    cmp rax, 0xF0
    jb .TRES_BYTES
    ; Quatro bytes: 11110xxx 10xxxxxx 10xxxxxx 10xxxxxx
    cmp rax, 0xF8
    jb .QUATRO_BYTES
    jmp .INVALIDO               ;0xF8 a 0xFF nunca iniciam sequência

.UM_BYTE:
    ret                         ; o próprio byte já é o code point

.DOIS_BYTES:
    and rax, 0x1F               ; mantém os 5 bits úteis
    mov r8, rax
    mov r9, 1                   ; um byte de continuação
    mov r10, 0x80               ; menor code point que usa 2 bytes
    jmp .CONTINUACAO

.TRES_BYTES:
    and rax, 0x0F               ; mantém os 4 bits úteis
    mov r8, rax
    mov r9, 2
    mov r10, 0x800
    jmp .CONTINUACAO

.QUATRO_BYTES:
    and rax, 0x07               ; mantém os 3 bits úteis
    mov r8, rax
    mov r9, 3
    mov r10, 0x10000

.CONTINUACAO:
    cmp r9, 0
    je .VALIDO                  ; todos os bytes foram lidos

    mov rdi, [descr_entrada]
    lea rsi, [byte_arq]
    call le_byte_arquivo        ; rax = quantidade de bytes lidos
    cmp rax, 1
    jne .INVALIDO               ; arquivo terminou no meio da sequência

    movzx rax, byte [byte_arq]
    mov rcx, rax
    and rcx, 0xC0
    cmp rcx, 0x80               ; exige o padrão 10xxxxxx
    jne .INVALIDO

    and rax, 0x3F               ; mantém os 6 bits úteis
    shl r8, 6                   ; abre espaço para os próximos 6 bits
    or r8, rax                  ; junta os bits ao code point
    dec r9
    jmp .CONTINUACAO

.VALIDO:
    ; Impede codificação UTF-8 mais extensa do que o necessário.
    cmp r8, r10
    jb .INVALIDO
    ; O máximo code point válido em Unicode é U+10FFFF.
    cmp r8, 0x10FFFF
    ja .INVALIDO
    ; Surrogates entre U+D800 e U+DFFF não são caracteres válidos.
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
