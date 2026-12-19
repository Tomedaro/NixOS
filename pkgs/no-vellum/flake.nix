{
  # Stands in for nvix's `vellum` input: an empty nixvim module, so Neovim
  # gets no markdown/mermaid image renderer and no headless Chromium (~1.6 GiB).
  description = "Empty replacement for vellum.nvim's nixvim module";
  outputs = _: {nixvimModules.default = {};};
}
