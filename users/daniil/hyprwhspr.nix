{
  hyprlandPackage,
  hyprwhsprPackage,
}: {
  _class = "homeManager";
  imports = [
    (import ../../modules/programs/hyprwhspr {
      package = hyprwhsprPackage;
      inherit hyprlandPackage;
    })
  ];

  programs.hyprwhspr = {
    enable = true;
    autostart = false;
    settings = {
      transcription_backend = "qwen3-asr";
      qwen3_asr_model = "0.6b-q8_0";
      qwen3_asr_device = "cpu";
      qwen3_asr_ctx_size = 4096;
      qwen3_asr_timeout = 180;
      threads = 4;
      language = null;
      task = "transcribe";
      external_bindings = true;
      primary_shortcut = "SUPER+C";
      cancel_shortcut = "SUPER+CTRL+C";
      recording_mode = "toggle";
      auto_submit = false;
      symbol_replacements = false;
      word_overrides = {};
      filter_filler_words = false;
      post_transcription_hook = null;
      append_trailing_space = false;
      paste_mode = null;
      inject_mode = null;
      clipboard_behavior = false;
      clipboard_clear_delay = 1.0;
      applications = {};
      debug_recordings = false;
      keepalive_stream = false;
      audio_feedback = true;
      mic_osd_enabled = true;
      mic_osd_style = "pill";
      mic_osd_pill_transcript_enabled = false;
      notification_level = "action_required";
    };
  };
}
