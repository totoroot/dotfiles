{ ... }:
{
  homebrew.taps = [
    "datadog-labs/pack"
  ];

  homebrew.brews = [
      # CLI tool for executing mouse- and keyboard-related actions
      "cliclick"
      "kube-ps1"
      "displayplacer"
    ];
  homebrew.casks = [
      # Advanced file renaming utility
      #"a-better-finder-rename"
      # Ungoogled Chromium
      # "ungoogled-chromium"
      "gimp"
      # Offline AI chat tool
	    # "jan"
      # Keyboard layout for Europeans, coders and translators
      "eurkey"
      "gpg-suite"
      # Order, toggle and hide menu bar icons
      "hiddenbar"
      # Free and open source painting application
      "krita"
      "obs"
      "sensiblesidebuttons"
      # The Nix package needs separate system LaunchAgents and LaunchDaemons.
      "xquartz"
      # Menu bar internet radio player
      "radiola"
      "vlc"
      "zen"
  ];
}
