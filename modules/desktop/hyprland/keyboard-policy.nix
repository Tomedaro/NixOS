{
  defaultProfile = "eurkey";
  capsOptions = "caps:backspace";
  shortcut = "SUPER + ALT + N";
  profiles = [
    {
      id = "eurkey";
      label = "EurKEY";
      short = "EUR";
      layout = "eu";
      variant = "";
    }
    {
      id = "colemak";
      label = "Colemak-DH";
      short = "DH";
      layout = "us";
      variant = "colemak_dh";
    }
    {
      id = "us";
      label = "US QWERTY";
      short = "US";
      layout = "us";
      variant = "";
    }
    {
      id = "ukrainian";
      label = "Ukrainian";
      short = "UKR";
      layout = "ua";
      variant = "";
    }
  ];
  devices."urchin-keyboard".colemak = "colemak_dh_ortho";
}
