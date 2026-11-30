# unity-cli

A Nix flake packaging the [Unity command-line interface](https://docs.unity.com/en-us/unity-cli) for Linux (`x86_64-linux`).

## Usage

```sh
nix build .#unity-cli
./result/bin/unity --version

nix run . -- --help
```

To use the package from another flake, add the overlay:

```nix
overlays = [ unity-cli-flake.overlays.default ];
```

or reference the package directly with `unity-cli-flake.packages.x86_64-linux.unity-cli`.

## Why an FHS environment?

The CLI installs Unity Editors and modules, which are prebuilt ELF trees expecting a classic `/usr/lib` layout. `autoPatchelfHook` on the CLI binary alone would not fix those child processes, so the package runs the CLI inside `buildFHSEnv`. Editors installed into your home directory (for example `~/.local/share/UnityHub/Editors`) stay on the host and can be launched by the CLI from inside the sandbox.

The wrapper relies on bubblewrap and unprivileged user namespaces; it may not work inside restricted containers or CI sandboxes.

## Customizing the environment

The package accepts nixpkgs' usual unityhub-style hooks:

```nix
(unity-cli-flake.packages.x86_64-linux.unity-cli.override {
  extraPkgs = pkgs: [ pkgs.ffmpeg ];
  extraLibs = pkgs: [ pkgs.libGL ];
})
```

`passthru.unwrapped` is the raw CLI binary derivation and `passthru.fhsEnv` is the FHS environment, in case you want a different wrapper.

To bump the CLI version, update `version` and the SHA-256 in `unity-cli.nix` from
<https://public-cdn.cloud.unity3d.com/hub/prod/cli/<version>/latest.json>.

> [!NOTE]
> `unity self-update` cannot replace the binary in the read-only Nix store. Update by bumping
> the version in this flake instead.

## Known issues

- [nixpkgs#561247](https://github.com/NixOS/nixpkgs/issues/561247): Unity 6000.6+ shader compilation fails with `libtinfo.so.6: cannot open shared object file`. In nixpkgs, `libtinfo.so.6` is only a symlink to `libncursesw.so.6`, and `ldconfig` indexes the SONAME `libncursesw.so.6`, so the FHS ld cache has no `libtinfo.so.6` entry. This flake includes `ncurses` in the FHS environment and prepends `/usr/lib:/usr/lib64` to `LD_LIBRARY_PATH` from the FHS `profile`, which makes the loader find the file by name. The variable is set inside the sandbox and is inherited by Editors and their shader compilers.
