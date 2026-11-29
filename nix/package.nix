{
  lib,
  rustPlatform,
  rclone,
  cmake,
  cacert,
}:

let
  manifest = lib.importTOML ../Cargo.toml;
in
rustPlatform.buildRustPackage {
  pname = manifest.package.name;
  inherit (manifest.package) version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../Cargo.toml
      ../Cargo.lock
      ../src
      (lib.fileset.maybeMissing ../tests)
      ../fixtures
    ];
  };

  # Ingest Cargo.lock directly: no cargoHash to maintain, and Dependabot's cargo
  # bumps need no follow-up edit. Works only while every dependency comes from a
  # registry; a git dependency would need `outputHashes` here.
  cargoLock.lockFile = ../Cargo.lock;

  # aws-lc-sys (rustls, via rclone-sdk's reqwest) builds AWS-LC from source.
  # nixpkgs' cargo setup hook would otherwise force AWS_LC_SYS_USE_SYSTEM=1, and
  # the system AWS-LC it finds is rejected by aws-lc-sys, so the build panics.
  dontCargoUseSystemLibs = true;
  nativeBuildInputs = [ cmake ];

  # reqwest 0.13 (rustls) loads its CA roots from the system store and fails to
  # build the rc client when there are none, as in the Nix sandbox. Point it at
  # the Nix bundle; on NixOS the daemon keeps using the system store.
  env.SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";

  # Integration tests drive a real `rclone rcd` against local directories.
  nativeCheckInputs = [ rclone ];

  meta = {
    description = "Supervisor daemon for the nixos-rclone module";
    homepage = "https://github.com/Avunu/nixos-rclone";
    license = lib.licenses.mit;
    mainProgram = "rclone-remotes";
    platforms = lib.platforms.linux;
  };
}
