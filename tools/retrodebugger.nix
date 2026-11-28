{ pkgs }:

let
  usockets = pkgs.gcc13Stdenv.mkDerivation {
    pname = "uSockets";
    version = "0.8.8";

    src = pkgs.fetchFromGitHub {
      owner = "uNetworking";
      repo = "uSockets";
      rev = "v0.8.8";
      sha256 = "sha256-ZlyY2X0aDdjfV0zjcecOLaozwp1crDibx6GBbUnDyAk=";
    };

    patchPhase = ''
      sed -i 's/lib.exe.*|| //' ./Makefile
    '';

    buildPhase = ''
      AR=gcc-ar make -j$(nproc)
    '';

    installPhase = ''
      mkdir -p $out
      cp -r . $out
    '';

    meta = with pkgs.lib; {
      description = "µSockets is the non-blocking, thread-per-CPU foundation library used by µWebSockets.";
      homepage = "https://github.com/uNetworking/uSockets";
      license = licenses.gpl3;
      platforms = platforms.linux;
    };
  };

  mtengine = pkgs.gcc13Stdenv.mkDerivation {
    pname = "MTEngineSDL";
    version = "3.18-unstable-2026-10-29";

    src = pkgs.fetchFromGitHub {
      owner = "slajerek";
      repo = "MTEngineSDL";
      # Tracks master: the v3.18 tag lacks src/Embedded/Fonts.
      rev = "303e6551137e39a58a3f637dd30d08f2a83047e2";
      fetchSubmodules = true;
      hash = "sha256-pJZsC01cQHcwb6a243MRvldQzzDGE6DkQj6fe5OBewM=";
    };

    # RetroDebugger links libllama_cpp.a and libftxui.a, so those submodules must stay enabled.
    # OpenMP is off because RetroDebugger does not link libgomp.
    cmakeFlags = [
      "-DMT_ENABLE_MBEDTLS=OFF"
      "-DMT_GGML_NATIVE=OFF"
      "-DGGML_OPENMP=OFF"
    ];

    nativeBuildInputs = with pkgs; [
      pkg-config
      cmake
      clang
    ];

    buildInputs = with pkgs; [
      SDL2
      gtk3
      alsa-lib
    ];

    inherit usockets;
    patchPhase = ''
      mkdir -p ./platform/Linux/libs
      cp -f "$usockets/uSockets.a" ./platform/Linux/libs/uSockets.a
    '';

    installPhase = ''
      mkdir -p $out
      cp -r ../. $out
    '';

    meta = with pkgs.lib; {
      description = "A SDL2+ImGui engine for macOS, Linux and MS Windows.";
      homepage = "https://github.com/slajerek/MTEngineSDL";
      license = licenses.mit;
      platforms = platforms.linux;
    };
  };

in
pkgs.gcc13Stdenv.mkDerivation {
  pname = "RetroDebugger";
  version = "1.0.0-unstable-2026-11-03";

  src = pkgs.fetchFromGitHub {
    owner = "slajerek";
    repo = "RetroDebugger";
    # Tracks master: the v1.0.0 tag does not build (missing src/Plugins/FlameTiles).
    rev = "73e134275992a5fc9e922065b9f04ad5a7511e9c";
    hash = "sha256-QR1JLbBgb+HQOkuMrCogPEHlrrwcaOswqx8KDyooFoM=";
  };

  inherit mtengine;

  unpackPhase = ''
    runHook preUnpack

    mkdir -p ./MTEngineSDL
    mkdir -p ./RetroDebugger

    cp -r "$mtengine/." ./MTEngineSDL
    cp -r "$src/." ./RetroDebugger

    sourceRoot=./RetroDebugger
    runHook postUnpack
  '';

  nativeBuildInputs = with pkgs; [
    pkg-config
    cmake
    makeWrapper
    autoPatchelfHook
  ];

  buildInputs = with pkgs; [
    SDL2
    gtk3
    glew
    sndio
    dbus
    alsa-lib
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp ./retrodebugger $out/bin

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/retrodebugger --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.zenity ]}
  '';

  meta = with pkgs.lib; {
    description = "A multiplatform debugger APIs host for retro computers: C64 (Vice), Atari800 and NES (NestopiaUE).";
    homepage = "https://github.com/slajerek/RetroDebugger";
    license = licenses.gpl3;
    platforms = platforms.linux;
  };
}
