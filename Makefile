NASM ?= nasm
LD ?= ld

ASM = Solucao_esqueleto.asm
OBJ = Solucao_esqueleto.o
PROGRAM = decodificador_utf8

.PHONY: all run clean

all: $(PROGRAM)

$(PROGRAM): $(OBJ)
	$(LD) -o $@ $<

$(OBJ): $(ASM)
	$(NASM) -f elf64 -o $@ $<

run: $(PROGRAM)
	./$(PROGRAM)

clean:
	rm -f $(OBJ) $(PROGRAM)
