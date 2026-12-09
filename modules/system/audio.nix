{
  flake.modules.nixos.audio = { pkgs, ... }: {
    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;

      # CrinEar Protocol Micro DAC: its hardware volume floor is -60 dB, which
      # PipeWire's cubic slider hits at ~10%, leaving 0-10% silent. Do volume in
      # software instead so the whole slider range is usable.
      wireplumber.extraConfig."51-protocol-micro" = {
        "monitor.alsa.rules" = [
          {
            matches = [ { "device.name" = "~alsa_card.usb-CrinEar*"; } ];
            actions.update-props."api.alsa.soft-mixer" = true;
          }
        ];
      };
    };

    # The DAC resets its own volume to 0 dB on every plug-in. Pin it to -20 dB so
    # it isn't too hot for IEMs and the software slider has more usable range.
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="sound", KERNEL=="controlC*", ATTRS{idVendor}=="3302", ATTRS{idProduct}=="c20f", RUN+="${pkgs.alsa-utils}/bin/amixer -c %n sset PCM -- -20dB"
    '';
  };
}
