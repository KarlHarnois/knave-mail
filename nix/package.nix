{
  lib,
  stdenv,
  stdenvNoCC,
  rustPlatform,
  bun,
  cargo,
  rustc,
  pkg-config,
  wrapGAppsHook3,
  gtk3,
  webkitgtk_4_1,
  libsoup_3,
  glib,
  glib-networking,
  dbus,
  cairo,
  pango,
  gdk-pixbuf,
  atk,
  harfbuzz,
  openssl,
  knave,
  designSystem,
}:

let
  version = "0.1.0";

  frontendDependenciesHashes = {
    x86_64-linux = "sha256-PJ+mnRO6hO2qu1jnuddiaiPg7ooO5bXbb9Wz9klJbpg=";
    aarch64-linux = "sha256-s/Skkd32MSg2LXPqVbbAsCIdSsqat6Yyj0WzXc0aCng=";
  };

  frontendDependencies = stdenvNoCC.mkDerivation {
    pname = "knave-mail-frontend-dependencies";
    inherit version;

    src = lib.fileset.toSource {
      root = ../frontend;
      fileset = lib.fileset.unions [
        ../frontend/package.json
        ../frontend/bun.lock
      ];
    };

    nativeBuildInputs = [ bun ];

    buildPhase = ''
      runHook preBuild
      export HOME=$TMPDIR
      bun install --frozen-lockfile --production --ignore-scripts --no-progress
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp -r node_modules $out
      runHook postInstall
    '';

    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = frontendDependenciesHashes.${stdenvNoCC.hostPlatform.system};
  };

  vendoredCrates = rustPlatform.importCargoLock { lockFile = ../Cargo.lock; };
in
stdenv.mkDerivation {
  pname = "knave-mail";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../project.knv
      ../Cargo.lock
      ../src
      ../native
      ../frontend/package.json
      ../frontend/build.ts
      ../frontend/tools
      ../frontend/src
    ];
  };

  env.DESIGN_SYSTEM = designSystem;

  nativeBuildInputs = [
    bun
    cargo
    rustc
    knave
    pkg-config
    wrapGAppsHook3
  ];

  buildInputs = [
    gtk3
    webkitgtk_4_1
    libsoup_3
    glib
    glib-networking
    dbus
    cairo
    pango
    gdk-pixbuf
    atk
    harfbuzz
    openssl
  ];

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR XDG_CACHE_HOME=$TMPDIR/cache CARGO_HOME=$TMPDIR/cargo CARGO_NET_OFFLINE=true
    mkdir -p $CARGO_HOME
    printf '[source.crates-io]\nreplace-with = "vendored"\n[source.vendored]\ndirectory = "%s"\n' ${vendoredCrates} > $CARGO_HOME/config.toml
    cp -r ${frontendDependencies} frontend/node_modules
    (cd frontend && bun run build)
    knave build --release
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 target/knave/knave-mail/knave-mail $out/bin/knave-mail
    runHook postInstall
  '';
}
