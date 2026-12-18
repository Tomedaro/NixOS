{
  lib,
  fetchFromGitHub,
  buildGoModule,
}:
buildGoModule rec {
  pname = "pokego";
  version = "0.6.0";
  src = fetchFromGitHub {
    owner = "rubiin";
    repo = "pokego";
    rev = "v${version}";
    hash = "sha256-0zlOyEsgdFmWzQg8/O9VYkM5kZM3c63DHH9rqhLhG70=";
  };

  vendorHash = "sha256-7K17JaXFsjf163g5PXCb5ng2gYdotnZ2IDKk8KFjNj0=";
  env.CGO_ENABLED = 0;
  flags = ["-trimpath"];
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
    "-extldflags -static"
  ];

  meta = with lib; {
    description = "Command-line tool that lets you display Pokémon sprites in color directly in your terminal.";
    homepage = "https://github.com/rubiin/pokego";
    mainProgram = "pokego";
    license = licenses.gpl3;
    maintainers = with maintainers; [rubiin];
  };
}
