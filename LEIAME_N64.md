# Blake Stone: Planet Strike — port N64 (BStone + libdragon)

Este port usa o BStone (github.com/bibendovsky/bstone). A camada SDL2 foi trocada por uma camada **libdragon**.
Ele compila e gera `bstone64.z64` com o toolchain atual da libdragon (branch `preview`, GCC 16).

## Como compilar

```sh
export N64_INST=/caminho/do/libdragon     # toolchain + libdragon (branch preview) instalados
cp /seus/arquivos/*.VSI filesystem/       # AUDIOHED, AUDIOT, EANIM, IANIM, MAPHEAD, MAPTEMP, VGADICT, VGAGRAPH, VGAHEAD, VSWAP
make
```

Se o `n64sym` falhar com `Assertion !a.frames.empty()`, as versões do `n64sym` e do `addr2line` não batem. Para gerar a ROM mesmo assim, sem a tabela de símbolos de crash, rode:
`make N64_SYM=./tools/no_sym.sh`

## O que foi feito

| Arquivo | Função |
|---|---|
| `n64/bstone_sys_n64.cpp` | Substitui todos os `bstone_sys_*_sdl2.cpp`: vídeo, janela, renderer, texturas, controle, áudio, caminhos e mensagens de erro |
| `n64/bstone_game_timer_n64.cpp` | Timer de 70 Hz do jogo via interrupção de timer da libdragon (no lugar de `std::thread`) |
| `n64/bstone_mt_task_mgr_n64.cpp` | Tarefas "paralelas" executadas em sequência |
| `n64/n64_compat.h` | `std::mutex` e `std::condition_variable` vazios (a libstdc++ do N64 não tem threads) |
| `n64/n64_posix_stubs.cpp` | `flock`, `getcwd`, `usleep` etc., que a newlib não tem |
| `n64/n64_main.cpp` | Inicializa a libdragon (DFS, SD, timer) e chama o `main` do BStone com `--ps --data_dir rom:/ --vid_renderer software` |

Mudanças no código do BStone (todas marcadas com `#ifdef BSTONE_N64`):
- `id_vl.cpp`: força o renderizador por software (sem OpenGL/Vulkan).
- `bstone_audio_mixer.cpp`: remove o OpenAL; usa o mixer de software.
- `bstone_logger.cpp`: log síncrono, sem thread.
- `3d_main.cpp`: `main` renomeado para `bstone_main`.
- `bstone_time.cpp`: usa `time()` no lugar de `clock_gettime`.
- `3d_draw.cpp`: correção de tipo no `std::max` (no MIPS, `int32_t` é `long`).

Os arquivos de OpenGL, Vulkan, OpenAL, SDL2 e Win32 saíram do build. A lista de fontes está em `srclist.txt`.

### Vídeo
Usa um framebuffer de 320x240 em RGBA16 com 3 buffers. As texturas de tela e de interface do `SwVideo` são escaladas e mescladas pela CPU direto no framebuffer.

### Controle (porta 1)
| N64 | Ação |
|---|---|
| Analógico / D-pad | Andar / girar / navegar nos menus |
| Z | Atirar |
| A | Usar / abrir portas / confirmar (Enter, Espaço, Y) |
| B | Correr (Shift) / "não" (N) |
| L | Modificador de strafe (Alt) |
| C◀ / C▶ | Strafe para a esquerda / direita |
| C▲ / C▼ | Próxima / anterior arma |
| R | Estatísticas (Tab) |
| Start | Menu / voltar (Esc) |

O mapa fica em `key_map()`, dentro de `n64/bstone_sys_n64.cpp`.

### Áudio
Usa a libdragon AI a 22050 Hz em estéreo. O mixer é alimentado no laço principal (em `poll_event` e `present`), nunca dentro de uma interrupção. Por isso os mutexes vazios são seguros.

### Saves
Se houver cartão SD (flashcart ou emulador com SD), saves e configuração vão para `sd:/bstone/`. Sem SD, gravar falha (a DFS é só leitura).

## Ainda não testado / próximos passos
1. **Não rodei no hardware nem em emulador.** Teste primeiro no **ares**, que tem saída de debug ISViewer: os logs do BStone aparecem lá via `debugf`.
2. **Memória:** só o executável já ocupa uns 2,1 MB, e o BStone carrega o VSWAP (3 MB) para a RAM. Provavelmente vai precisar do **Expansion Pak (8 MB)**. Se faltar memória, o próximo passo é ler as páginas do VSWAP sob demanda direto da DFS (em `id_pm.cpp`).
3. **Desempenho:** a emulação de OPL (música AdLib) e a conversão de cores na CPU pesam no VR4300. Se ficar lento:
   - deixe `snd_rate` em 11025;
   - troque o OPL por músicas pré-convertidas em `.wav64` (os seus MIDIs/SF2 ajudam aqui);
   - leve a cópia de texturas para o RDP usando `rdpq`.
4. Capturas de tela estão desativadas.
