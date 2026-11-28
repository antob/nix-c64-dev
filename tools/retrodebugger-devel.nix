{ pkgs }:

let
  inherit (pkgs) lib;

  # RetroDebugger devel builds against MTEngineSDL devel (MTENGINE_REF = origin/devel).
  mtengine-src = pkgs.fetchFromGitHub {
    owner = "slajerek";
    repo = "MTEngineSDL";
    rev = "9f6d9f7f645e486b0db0285c1f6a7099cca4e622";
    hash = "sha256-fc9Zo/2nTwSvk0IoFuopWbAnilCoCGNQHMSF+guuq28=";
  };

  # Downloaded by MTEngineSDL's platform/Linux/build-jpeg.sh; pin and hash from that script.
  libjpeg-turbo-src = pkgs.fetchurl {
    url = "https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/3.2.0/libjpeg-turbo-3.2.0.tar.gz";
    hash = "sha256-bzAJLO+fuDl3lkZgj07hSuPLrJicR/oF6EGwhB8Jh44=";
  };

  # The vendored SDL3 is linked statically with SDL_DEPS_SHARED on, so it dlopens these.
  sdlRuntimeLibs = with pkgs; [
    alsa-lib
    dbus
    libdecor
    libdrm
    libgbm
    libGL
    libpulseaudio
    libusb1
    libx11
    libxcb
    libxcursor
    libxext
    libxfixes
    libxi
    libxkbcommon
    libxrandr
    libxscrnsaver
    libxtst
    pipewire
    systemdLibs
    vulkan-loader
    wayland
  ];
in
pkgs.gcc13Stdenv.mkDerivation {
  pname = "RetroDebugger-devel";
  version = "1.0.0-unstable-2026-11-04";

  src = pkgs.fetchFromGitHub {
    owner = "slajerek";
    repo = "RetroDebugger";
    # Tracks devel: it has the MCP timeline, last-access and 1541 drive tools that master lacks.
    rev = "82a89885f37bd26d8c9be0a358b4a809e326736a";
    hash = "sha256-zMHKVIpWBNcRUnG52Y2N4QRCdX4XkpeUrjdcgYSq39g=";
  };

  # build-linux.sh expects ../MTEngineSDL next to the app.
  unpackPhase = ''
    runHook preUnpack
    cp -r ${mtengine-src} MTEngineSDL
    cp -r $src RetroDebugger
    chmod -R u+w MTEngineSDL RetroDebugger
    sourceRoot=RetroDebugger
    runHook postUnpack
  '';

  # uSockets is compiled with -flto, and plain ar in nixpkgs does not load the LTO plugin.
  # mtcaps.py and the driver read the engine revision with git, so both trees
  # become single-commit repos.
  postPatch = ''
    patchShebangs . ../MTEngineSDL
    substituteInPlace ../MTEngineSDL/platform/Linux/build-usockets.sh \
      --replace-fail 'make -C "$USOCKETS_WORK"' 'make AR=gcc-ar -C "$USOCKETS_WORK"'

    # The --mcp-live bridge only relays calls to the GUI, but upstream still starts the
    # emulation threads in it: a hidden C64 at full speed (about 1.3 cores) per pi session.
    substituteInPlace src/Screens/CViewC64.cpp \
      --replace-fail 'else if (c64SettingsRunVice || C64UFixtureMenuExposureIsActive())' \
                     'else if ((c64SettingsRunVice || C64UFixtureMenuExposureIsActive()) && !(mcpServer != NULL && mcpServer->isBridgeMode))' \
      --replace-fail 'if (c64SettingsRunAtari800)' \
                     'if (c64SettingsRunAtari800 && !(mcpServer != NULL && mcpServer->isBridgeMode))' \
      --replace-fail 'if (c64SettingsRunNestopia)' \
                     'if (c64SettingsRunNestopia && !(mcpServer != NULL && mcpServer->isBridgeMode))'

    # Headless mode turns vsync off and nothing else throttles the render loop, so the
    # bridge redraws its invisible UI as fast as it can (a full core plus Mesa threads).
    substituteInPlace ../MTEngineSDL/src/Engine/Core/Render/VID_Main.cpp \
      --replace-fail 'GUI_PostRenderEndFrame();' \
                     'GUI_PostRenderEndFrame(); if (gHeadlessMode) SYS_Sleep(16);'
    for d in . ../MTEngineSDL; do
      git -C $d init -q
      git -C $d add -A
      git -C $d -c user.name=nix -c user.email=nix@localhost commit -q -m import
    done
  '';

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    cmake
    git
    makeWrapper
    nasm
    pkg-config
    python3
    wayland-scanner
  ];

  buildInputs =
    with pkgs;
    [
      freetype
      glew
      gtk3
      sndio
      zlib
      vulkan-headers
    ]
    ++ sdlRuntimeLibs;

  runtimeDependencies = sdlRuntimeLibs;
  # Optional SDL3 dlopen targets listed in its .note.dlopen, not available in nixpkgs.
  autoPatchelfIgnoreMissingDeps = [
    "libsteam_api.so"
    "libGLES_CM.so.1"
  ];

  dontUseCmakeConfigure = true;

  buildPhase = ''
    runHook preBuild

    export HOME=$TMPDIR
    export MTENGINE_BUILD_ROOT=$TMPDIR/mtengine
    export MT_BUILD_JOBS=$NIX_BUILD_CORES
    mkdir -p $MTENGINE_BUILD_ROOT/_deps/work/jpeg/downloads
    cp ${libjpeg-turbo-src} $MTENGINE_BUILD_ROOT/_deps/work/jpeg/downloads/libjpeg-turbo-3.2.0.tar.gz

    bash ./build-linux.sh --release --logs off --symbols off

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 build/retrodebugger $out/bin/retrodebugger-devel
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/retrodebugger-devel --prefix PATH : ${lib.makeBinPath [ pkgs.zenity ]}
  '';

  meta = with lib; {
    mainProgram = "retrodebugger-devel";
    description = "A multiplatform debugger APIs host for retro computers: C64 (Vice), Atari800 and NES (NestopiaUE).";
    homepage = "https://github.com/slajerek/RetroDebugger";
    license = licenses.gpl3;
    platforms = platforms.linux;
  };
}
