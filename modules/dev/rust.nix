# A stable Rust toolchain from nixpkgs, system-wide: cargo, rustc, clippy,
# rustfmt and rust-analyzer, plus a C toolchain and pkg-config for crates
# that link against C libraries. Projects that need a pinned or nightly
# toolchain can bring their own in a flake devShell.
{
  flake.modules.nixos.rust =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        cargo
        rustc
        clippy
        rustfmt
        rust-analyzer
        gcc
        pkg-config
      ];

      # nixpkgs' rustc ships without the standard library's source, which
      # rust-analyzer needs for completion and go-to-definition into std.
      environment.sessionVariables.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";

      # Where `cargo install` puts things.
      environment.extraInit = ''export PATH="$HOME/.cargo/bin:$PATH"'';
    };
}
