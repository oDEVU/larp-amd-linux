{ pkgs ? import <nixpkgs> { config.allowUnfree = true; } }:

let
  mingw = pkgs.pkgsCross.mingwW64;
  llvm = pkgs.llvmPackages;

  clangCl = pkgs.writeShellScriptBin "clang-cl" ''
    exec -a clang-cl ${llvm.clang-unwrapped}/bin/clang-cl \
      /clang:-resource-dir=${llvm.clang}/resource-root "$@"
  '';

  runtimeLibs64 = with pkgs; [
    freetype
    fontconfig
    wayland
    libxkbcommon
    libx11
    libxcb
    libxext
    libxrandr
    libxfixes
    libxrender
    libxxf86vm
    libxau
    libxdmcp
    libxcursor
    libxi
    libglvnd
    mesa
    vulkan-loader
    mangohud
    libpulseaudio
    pipewire
    udev
    zlib
    zstd
  ];

  runtimeLibs32 = with pkgs.pkgsi686Linux; [
    freetype
    fontconfig
    wayland
    libxkbcommon
    libx11
    libxcb
    libxext
    libxrandr
    libxfixes
    libxrender
    libxxf86vm
    libxau
    libxdmcp
    libxcursor
    libxi
    libglvnd
    vulkan-loader
    mangohud
    libpulseaudio
    pipewire
    udev
    zlib
    zstd
  ];
in
(pkgs.buildFHSEnv {
  name = "victory-shell";
  multiArch = true;

  targetPkgs = p: with p; [
    bashInteractive git curl unzip gnutar gzip xz
    which file procps util-linux systemd
    rustup python3 pkg-config ninja glslang
    gnumake flex bison gcc binutils

    clangCl llvm.lld llvm.llvm
    mingw.stdenv.cc mingw.stdenv.cc.bintools
    mingw.windows.mcfgthreads mingw.windows.pthreads

    libdrm wayland wayland-protocols wayland-scanner
    libxkbcommon xkeyboard_config
    libx11 libxcb libxrandr libxshmfence libxext
    libxfixes libxrender libxxf86vm libxau
    libxdmcp libxcursor libxi xorgproto
    freetype fontconfig
    zlib zstd expat elfutils udev libdisplay-info

    wineWow64Packages.unstable
    libglvnd mesa vulkan-loader vulkan-tools mangohud libpulseaudio pipewire

    lsfg-vk
    lsfg-vk-ui
  ];

  multiPkgs = p: with p; [
    glibc
    zlib
    zstd
    freetype
    fontconfig
    wayland
    libxkbcommon
    libx11
    libxcb
    libxext
    libxrandr
    libxfixes
    libxrender
    libxxf86vm
    libxau
    libxdmcp
    libxcursor
    libxi
    libglvnd
    vulkan-loader
    mangohud
    libpulseaudio
    pipewire
    udev
  ];

  extraOutputsToInstall = [ "dev" ];

  profile = ''
    export USE_SYSTEM_WINE=1
    export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
    export XKB_CONFIG_ROOT="${pkgs.xkeyboard_config}/share/X11/xkb"
    export MANGOHUD_CONFIG="''${MANGOHUD_CONFIG:+$MANGOHUD_CONFIG,}gl_dont_bind,read_cfg"
    export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath runtimeLibs64}:${pkgs.lib.makeLibraryPath runtimeLibs32}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

    export NIX_LDFLAGS_x86_64_w64_mingw32="-L${pkgs.lib.getLib mingw.windows.mcfgthreads}/lib -L${pkgs.lib.getLib mingw.windows.pthreads}/lib"

    export NIX_CFLAGS_COMPILE_x86_64_w64_mingw32="-isystem ${pkgs.lib.getDev mingw.windows.mcfgthreads}/include -isystem ${pkgs.lib.getDev mingw.windows.pthreads}/include"

    export WINEDLLPATH="${pkgs.lib.getBin mingw.windows.mcfgthreads}/bin:${pkgs.lib.getBin mingw.windows.pthreads}/bin''${WINEDLLPATH:+:$WINEDLLPATH}"
  '';

  runScript = "bash";
}).env