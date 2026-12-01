{
  lib,
  stdenv,
  fetchurl,
  buildFHSEnv,
  extraPkgs ? pkgs: [ ],
  extraLibs ? pkgs: [ ],
}:

let
  pname = "unity-cli";
  version = "1.1.0";

  cliUnwrapped = stdenv.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://public-cdn.cloud.unity3d.com/hub/prod/cli/${version}/unity-linux-x64";
      # From https://public-cdn.cloud.unity3d.com/hub/prod/cli/${version}/latest.json
      sha256 = "780c785eda7479eed2edb8d151c490bf33b540ebb08972965e8d48263bb68ab0";
    };

    dontUnpack = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/bin/unity"
      runHook postInstall
    '';

    meta = {
      description = "Unity command-line interface (unwrapped binary)";
      homepage = "https://docs.unity.com/en-us/unity-cli";
      license = lib.licenses.unfree;
      mainProgram = "unity";
      platforms = [ "x86_64-linux" ];
      sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    };
  };

  # The CLI installs Editors and modules that are themselves prebuilt ELF
  # trees assuming a classic Linux filesystem layout. Running the wrapper in
  # an FHS environment makes those libraries available to every process the
  # CLI spawns, not just to the CLI binary itself.
  fhsEnv = buildFHSEnv {
    inherit pname version;
    executableName = "unity";
    runScript = "${cliUnwrapped}/bin/unity";

    targetPkgs =
      pkgs:
      with pkgs;
      [
        # CLI helpers
        xdg-utils
        p7zip
        unzip
        git # for git-based packages in the Unity package manager

        # GTK file picker and diagnostics
        gsettings-desktop-schemas
        hicolor-icon-theme
        fontconfig
        freetype
        lsb-release

        # Fonts used by built-in and third-party editor tools
        corefonts
        dejavu_fonts
        liberation_ttf
      ]
      ++ extraPkgs pkgs;

    multiPkgs =
      pkgs:
      with pkgs;
      [
        # CLI/Hub runtime dependencies
        cups
        gtk3
        expat
        lttng-ust_2_12
        krb5
        alsa-lib
        nss
        libdrm
        libgbm
        nspr
        atk
        dbus
        at-spi2-core
        pango
        libxcomposite
        libxrandr
        libxext
        libxdamage
        libxfixes
        libxcb
        libxshmfence
        libxscrnsaver
        libxtst
        libva
        openssl
        cairo
        libnotify
        libuuid
        libsecret
        udev
        libappindicator
        wayland
        cpio
        icu
        libpulseaudio

        # Unity Editor dependencies
        libglvnd
        libx11
        libxcursor
        glib
        gdk-pixbuf
        libxml2_13
        zlib
        clang

        # Unity Editor 6000+ dependencies
        harfbuzz
        vulkan-loader

        # libtinfo.so.6, needed by UnityShaderCompiler (nixpkgs#561247)
        ncurses

        # Unity Bug Reporter dependencies
        libice
        libsm
      ]
      ++ extraLibs pkgs;

    # nixpkgs#561247: nixpkgs' libtinfo.so.6 is only a symlink to
    # libncursesw.so.6, so ldconfig indexes it under a different SONAME and
    # the FHS ld.so.cache has no libtinfo.so.6 entry. Searching the FHS lib
    # directories by filename fixes it for Editors and their child processes.
    profile = ''
      export UNITY_NO_AUTH_BROKER=1
      export LD_LIBRARY_PATH="/usr/lib:/usr/lib64''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';

    passthru = {
      inherit cliUnwrapped fhsEnv;
    };

    meta = {
      description = "Unity command-line interface for installing Editors and managing projects";
      homepage = "https://docs.unity.com/en-us/unity-cli";
      license = lib.licenses.unfree;
      mainProgram = "unity";
      platforms = [ "x86_64-linux" ];
      sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    };
  };
in
fhsEnv
