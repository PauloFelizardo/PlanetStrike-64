# Blake Stone 64 - compila o motor e a ROM do zero.
#
#   make            -> bstone64.z64 (precisa dos .VSI em filesystem/)
#   make elf        -> so o motor: build/bstone64.elf.stripped e .sym
#   make clean
#
# Precisa do toolchain do libdragon (branch preview, GCC 16) e de GNU make 4.2+.
# No Windows, rode pelo Git Bash ou MSYS2, por exemplo:
#   make N64_INST=/c/n64-toolchain -j4
# O Python 3 (so a biblioteca padrao) pre-decodifica os graficos.

N64_INST ?= C:/n64-toolchain
PYTHON   ?= python

BIN     := $(N64_INST)/bin
CC      := $(BIN)/mips64-elf-gcc
CXX     := $(BIN)/mips64-elf-g++
STRIP   := $(BIN)/mips64-elf-strip
SIZE    := $(BIN)/mips64-elf-size
N64SYM  := $(BIN)/n64sym
ELFCOMP := $(BIN)/n64elfcompress
MKDFS   := $(BIN)/mkdfs
N64TOOL := $(BIN)/n64tool

ROM       := bstone64.z64
ROM_TITLE := Blake Stone 64
BUILD     := build

ARCH     := -march=vr4300 -mtune=vr4300 -mabi=o64
INCLUDES := -DN64 -DBSTONE_N64 -include n64/n64_compat.h -Isrc -In64 \
	-Isrc/dosbox -Ilib/nuked_opl3 -Ilib/nuked_opl3/include -Ilib/xbrz/include \
	-Ilib/stb -Ilib/vulkan -Ilib/khronos -I$(N64_INST)/mips64-elf/include -MMD

# A maior parte do motor: flags padrao do libdragon (n64.mk), sem asserts.
BASE_FLAGS := $(ARCH) -g -O2 -falign-functions=32 -ffunction-sections -fdata-sections \
	-ffast-math -ftrapping-math -fno-associative-math -ftrivial-auto-var-init=pattern \
	-fno-strict-aliasing -DNDEBUG
CXXFLAGS := $(BASE_FLAGS) -std=gnu++17 -fexceptions $(INCLUDES)
CFLAGS   := $(BASE_FLAGS) -std=gnu17 $(INCLUDES)

# Estes foram compilados com os asserts ligados na versao testada (v19).
WITH_ASSERTS := lib/xbrz/src/xbrz n64/n64_new_hook src/3d_inter \
	src/bstone_rlew_decoder src/bstone_stb_image_decoder src/bstone_stb_image_encoder
$(addprefix $(BUILD)/,$(addsuffix .o,$(WITH_ASSERTS))): CXXFLAGS := $(filter-out -DNDEBUG,$(CXXFLAGS))

# Estes foram compilados sem NDEBUG, mas com os asserts do BStone desligados.
NO_BSTONE_ASSERT := src/id_vl src/bstone_r3r_utils
$(addprefix $(BUILD)/,$(addsuffix .o,$(NO_BSTONE_ASSERT))): CXXFLAGS := $(filter-out -DNDEBUG,$(CXXFLAGS)) -DBSTONE_NO_ASSERT

# Arquivos otimizados depois (carregamento, audio, graficos, analogico, saves,
# menus, rumble e abertura): compilados sem -ffast-math, como foram testados.
TUNED_FLAGS := -std=gnu++17 $(ARCH) -O2 -g -ffunction-sections -fdata-sections \
	-falign-functions=32 $(INCLUDES)
TUNED := n64/bstone_sys_n64 n64/n64_main n64/n64_posix_stubs n64/n64_rumble \
	n64/n64_splash n64/n64_storage src/3d_agent src/3d_main src/3d_menu src/3d_play \
	src/bstone_adlib_music_decoder src/bstone_archiver src/bstone_audio_mixer \
	src/bstone_file_posix src/bstone_fizzle_fx src/bstone_fs_utils src/bstone_page_mgr \
	src/bstone_saved_game src/bstone_sprite src/bstone_sprite_cache src/bstone_sw_video \
	src/bstone_system_audio_mixer src/id_ca src/jm_free src/jm_lzh
$(addprefix $(BUILD)/,$(addsuffix .o,$(TUNED))): CXXFLAGS := $(TUNED_FLAGS)
# Nucleo OPL: -O3 e inteiros com wrap.
$(BUILD)/src/dosbox/dbopl.o: CXXFLAGS := $(TUNED_FLAGS) -O3 -fwrapv

# Lista dos arquivos do porte, na ordem de link: BStone sem SDL/OpenGL/Vulkan/
# OpenAL + bibliotecas + camada N64.
SOURCES := $(filter %.cpp %.c,$(file < fontes-n64.txt))
OBJECTS := $(addprefix $(BUILD)/,$(addsuffix .o,$(basename $(SOURCES))))

LDFLAGS := -lc -mabi=o64 -g -L$(N64_INST)/mips64-elf/lib \
	-Wl,-ldragon,-lm,-ldragonsys,-Tn64.ld,--gc-sections,--wrap=__do_global_ctors

VSI_FILES := $(addprefix filesystem/,$(addsuffix .VSI,\
	AUDIOHED AUDIOT EANIM IANIM MAPHEAD MAPTEMP VGADICT VGAGRAPH VGAHEAD VSWAP))

.PHONY: all elf clean
all: $(ROM)
elf: $(BUILD)/bstone64.elf.stripped

$(BUILD)/%.o: %.cpp
	@mkdir -p $(dir $@)
	@echo "    [CXX] $<"
	@$(CXX) $(CXXFLAGS) -c $< -o $@

# O Nuked OPL3 e compilado como C (opl3.c), nao pelo involucro opl3.cpp.
$(BUILD)/lib/nuked_opl3/src/opl3.o: lib/nuked_opl3/src/opl3.c
	@mkdir -p $(dir $@)
	@echo "    [CC]  $<"
	@$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/bstone64.elf: $(OBJECTS)
	@echo "    [LD] $@"
	@$(CXX) -o $@ $(OBJECTS) $(LDFLAGS),-Map=$(BUILD)/bstone64.map
	@$(SIZE) $@

$(BUILD)/bstone64.elf.stripped: $(BUILD)/bstone64.elf
	$(N64SYM) $< $<.sym
	cp $< $@
	$(STRIP) -s $@
	$(ELFCOMP) -o $(BUILD) -c 1 $@

$(VSI_FILES):
	@echo "ERRO: falta $@. Copie os arquivos .VSI do Planet Strike v1.01 para filesystem/."
	@exit 1

filesystem/n64_gfx_v6.bin: $(VSI_FILES) tools/build_graphics_v6.py
	$(PYTHON) tools/build_graphics_v6.py --root .

$(BUILD)/bstone64.dfs: $(VSI_FILES) filesystem/n64_gfx_v6.bin filesystem/pem_splash_v19.rgba16
	@mkdir -p $(BUILD)
	$(MKDFS) $@ filesystem/

$(ROM): $(BUILD)/bstone64.elf.stripped $(BUILD)/bstone64.dfs
	$(N64TOOL) --title "$(ROM_TITLE)" --toc --output $@ \
		--align 256 $(BUILD)/bstone64.elf.stripped \
		--align 8 $(BUILD)/bstone64.elf.sym \
		--align 16 $(BUILD)/bstone64.dfs
	@echo "OK -> $@"

clean:
	rm -rf $(BUILD) $(ROM) filesystem/n64_gfx_v6.bin

-include $(OBJECTS:.o=.d)
