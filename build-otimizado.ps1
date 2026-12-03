# Rebuild the modified units using the base objects supplied with v6.
param([string]$Toolchain = 'C:\n64-toolchain', [switch]$OnlyLoadingChanges, [switch]$OnlyAnalogChanges, [switch]$OnlyAudioChanges, [switch]$OnlyGraphicsChanges, [switch]$OnlySaveChanges, [switch]$OnlyLogoffChanges, [switch]$OnlySaveFixChanges, [switch]$OnlyLoadFixChanges, [switch]$OnlyMenuChanges, [string]$Python = "")
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
 function Run-Tool([string]$Name, [string[]]$Arguments) {
  & (Join-Path $Toolchain "bin/$Name.exe") @Arguments
  if ($LASTEXITCODE -ne 0) { throw "$Name failed: $LASTEXITCODE" }
 }
 # Rebuild the ROM-only graphics pack when source resources changed.
 $atlas = 'filesystem/n64_gfx_v6.bin'
 $regenerate = !(Test-Path $atlas) -or !(Test-Path 'n64/n64_graphics_manifest.h')
 if (!$regenerate) {
  foreach($asset in @('VGADICT.VSI','VGAHEAD.VSI','VGAGRAPH.VSI')) {
   if ((Get-Item "filesystem/$asset").LastWriteTimeUtc -gt (Get-Item $atlas).LastWriteTimeUtc) { $regenerate = $true }
  }
 }
 if ($regenerate) {
  if (!$Python) { $Python = Join-Path $env:USERPROFILE '.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe' }
  if (!(Test-Path $Python)) { throw 'Pass -Python with the path to a Python 3 executable to rebuild graphics.' }
  & $Python tools/build_graphics_v6.py --root .
  if ($LASTEXITCODE -ne 0) { throw 'Graphics pack generation failed' }
 }
 if (!$Python) { $Python = Join-Path $env:USERPROFILE '.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe' }
 & $Python tools/make_fan_art_v19.py --root .
 if ($LASTEXITCODE -ne 0) { throw 'Fan art generation failed' }
 & $Python tools/build_splash_v19.py --root .
 if ($LASTEXITCODE -ne 0) { throw 'Splash conversion failed' }
 Run-Tool 'mkdfs' @('build/bstone64.dfs','filesystem/')
 $flags=@('-std=gnu++17','-march=vr4300','-mtune=vr4300','-mabi=o64',
  '-O2','-g','-ffunction-sections','-fdata-sections','-falign-functions=32',
  '-DN64','-DBSTONE_N64','-include','n64/n64_compat.h','-Isrc','-In64',
  '-Isrc/dosbox','-Ilib/nuked_opl3','-Ilib/vulkan','-Ilib/khronos',
  "-I$Toolchain/mips64-elf/include",'-MMD')
 $saveSources = @('3d_main','3d_menu','bstone_file_posix','bstone_fs_utils','bstone_saved_game','jm_lzh')
 # Reuse approved v16 objects; compile only startup/splash by default.
 $sources = @()
 if ($OnlySaveChanges) { $sources = $saveSources }
 if ($OnlyLogoffChanges) { $sources = @('3d_main','3d_menu') }
 if ($OnlySaveFixChanges) { $sources = @('3d_menu') }
 if ($OnlyLoadFixChanges) { $sources = @('3d_main','bstone_archiver') }
 if ($OnlyMenuChanges) { $sources = @('3d_menu') }
 if ($OnlyLoadingChanges) { $sources = @('id_ca','bstone_system_audio_mixer','dosbox/dbopl','jm_free','bstone_adlib_music_decoder','bstone_fizzle_fx') }
 if ($OnlyAnalogChanges) { $sources = @('3d_play') }
 if ($OnlyAudioChanges) { $sources = @('bstone_system_audio_mixer','bstone_audio_mixer','dosbox/dbopl','bstone_adlib_music_decoder') }
 if ($OnlyGraphicsChanges) { $sources = @('id_ca','bstone_sw_video','bstone_fizzle_fx') }
 foreach($name in $sources) {
  $unitFlags = $flags
  if ($name -eq 'dosbox/dbopl') { $unitFlags += @('-O3','-fwrapv') }
  Run-Tool 'mips64-elf-g++' ($unitFlags + @('-c',"src/$name.cpp",'-o',"build/src/$name.o"))
 }
 if ($OnlySaveChanges -or (!$OnlyMenuChanges -and !$OnlyLoadFixChanges -and !$OnlySaveFixChanges -and !$OnlyLogoffChanges -and !$OnlyLoadingChanges -and !$OnlyAnalogChanges -and !$OnlyAudioChanges -and !$OnlyGraphicsChanges)) {
  foreach($name in @('n64_splash')) {
   Run-Tool 'mips64-elf-g++' ($flags + @('-c',"n64/$name.cpp",'-o',"build/n64/$name.o"))
  }
 }
 if ($OnlySaveFixChanges) {
  Run-Tool 'mips64-elf-g++' ($flags + @('-c','n64/n64_storage.cpp','-o','build/n64/n64_storage.o'))
 }
 $objects=@(Get-ChildItem build -Recurse -Filter '*.o' | ForEach-Object { $_.FullName.Replace('\','/') })
 Run-Tool 'mips64-elf-g++' (@('-o','build/bstone64.elf') + $objects + @(
  '-lc','-mabi=o64','-g',"-L$Toolchain/mips64-elf/lib",
  '-Wl,-ldragon,-lm,-ldragonsys,-Tn64.ld,--gc-sections,--wrap=__do_global_ctors,-Map=build/bstone64.map'))
 Run-Tool 'mips64-elf-size' @('build/bstone64.elf')
 Run-Tool 'n64sym' @('build/bstone64.elf','build/bstone64.elf.sym')
 Copy-Item build/bstone64.elf build/bstone64.elf.stripped
 Run-Tool 'mips64-elf-strip' @('-s','build/bstone64.elf.stripped')
 Run-Tool 'n64elfcompress' @('-o','build','-c','1','build/bstone64.elf.stripped')
 Run-Tool 'n64tool' @('--title','Blake Stone 64','--toc','--output','bstone64-abertura-v19.z64',
  '--align','256','build/bstone64.elf.stripped','--align','8','build/bstone64.elf.sym',
  '--align','16','build/bstone64.dfs')
} finally { Pop-Location }
