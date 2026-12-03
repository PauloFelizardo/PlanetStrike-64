# Blake Stone 64: Planet Strike

Porte não oficial do **Blake Stone: Planet Strike** (Apogee / JAM Productions)
para o Nintendo 64, feito com o [libdragon](https://github.com/DragonMinded/libdragon)
a partir do [BStone](https://github.com/bibendovsky/bstone). Por P.E.M Games.

> **Este projeto não contém o jogo.** Você precisa dos arquivos `.VSI` da sua
> própria cópia do Blake Stone: Planet Strike. A ROM é montada no seu computador.

## Recursos

- Jogo completo do Planet Strike, com música AdLib e efeitos sonoros
- Analógico com giro proporcional e D-pad
- Saves no cartão SD do flashcart (10 slots)
- Rumble Pak
- Tela de abertura identificando o projeto como jogo de fã

## O que você precisa

- Windows 10 ou 11 com [Python 3](https://www.python.org)
- Os 10 arquivos `.VSI` do **Blake Stone: Planet Strike v1.01**
  (`AUDIOHED`, `AUDIOT`, `EANIM`, `IANIM`, `MAPHEAD`, `MAPTEMP`,
  `VGADICT`, `VGAGRAPH`, `VGAHEAD`, `VSWAP`).
  Os arquivos do *Aliens of Gold* (`.BS6`/`.BS1`) não servem.
- Nintendo 64 com **Expansion Pak** e um flashcart com cartão SD
  (EverDrive 64, ED64 Plus, SummerCart64...)

## Como montar a ROM

1. Baixe o `BlakeStone64-1.0.0.zip` em [Releases](../../releases) e descompacte.
2. Copie os arquivos `.VSI` do jogo para a pasta `jogo\`.
3. Dê dois cliques em `MONTAR_ROM.bat` e espere o "OK" (poucos segundos).
4. A ROM fica em `saida\bstone64.z64`.

O script confere cada arquivo (SHA-1) antes de montar a ROM.
Os controles e os menus estão no `MANUAL.txt` dentro do zip.

## Licença

O código do BStone e das alterações para N64 é GPL-2.0 ou posterior. O motor
compilado inclui o xBRZ (GPL-3), então o programa é distribuído sob a **GPL-3**.
O código-fonte completo vai na pasta `codigo-fonte` do zip, com um `Makefile`
que compila o motor do zero (veja `codigo-fonte/COMO-COMPILAR.txt`). As licenças dos
componentes estão em `LICENCAS-TERCEIROS.txt`.

Blake Stone: Planet Strike © 1994 Apogee Entertainment, desenvolvido pela
JAM Productions. Projeto de fã, gratuito, sem fins comerciais e não afiliado
à Apogee, JAM Productions ou Nintendo.
