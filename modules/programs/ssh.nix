{ config, ... }:
let
  inherit (config.my) user;
in
{
  # the ssh key lives in the TPM, reached over PKCS#11: unexportable, and
  # unusable until the token's PIN is given
  flake.modules.nixos.ssh =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      ssh = config.programs.ssh.package;
      providerDir = "${lib.getLib config.security.tpm2.pkcs11.package}/lib";
      provider = "${providerDir}/libtpm2_pkcs11.so";

      oo7-cli = lib.getExe' pkgs.oo7 "oo7-cli";
      flock = lib.getExe' pkgs.util-linux "flock";

      # hands ssh-add the PIN the wrapper looked up
      askpass = pkgs.writeShellScript "ssh-tpm-pin" ''
        printf '%s\n' "$SSH_TPM_PIN"
      '';

      # unlock the token on first use, with the PIN stored in the keyring or
      # else by prompting on the terminal; git and scp run ssh directly, so a
      # shell function wouldn't cover them. Every wrong PIN counts toward the
      # TPM's lockout, hence one unlock at a time and a stored PIN that failed
      # isn't tried again this login.
      sshWrapper = pkgs.writeShellScriptBin "ssh" ''
        run=''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
        if ! ${ssh}/bin/ssh-add -l >/dev/null 2>&1; then
          exec 9>"$run/ssh-unlock.lock"
          ${flock} 9
          if ! ${ssh}/bin/ssh-add -l >/dev/null 2>&1 && [ ! -e "$run/ssh-pin-failed" ]; then
            # empty when nothing is stored, which would go to the TPM as a PIN
            pin=$(${oo7-cli} lookup --secret-only ssh=tpm-pin 2>/dev/null) || pin=
            if [ -n "$pin" ]; then
              SSH_TPM_PIN=$pin SSH_ASKPASS=${askpass} SSH_ASKPASS_REQUIRE=force \
                ${ssh}/bin/ssh-add -s ${provider} </dev/null >/dev/null 2>&1 ||
                : >"$run/ssh-pin-failed"
            fi
            unset pin
          fi
          # only opening /dev/tty shows there's a terminal; its mode is always 0666
          if ! ${ssh}/bin/ssh-add -l >/dev/null 2>&1 && ( : </dev/tty ) 2>/dev/null; then
            SSH_ASKPASS_REQUIRE=never ${ssh}/bin/ssh-add -s ${provider} </dev/tty || true
          fi
          exec 9>&-
        fi
        exec ${ssh}/bin/ssh "$@"
      '';

      # the default store is /etc/tpm2_pkcs11, which the root wipe takes
      store = "%h/.tpm2_pkcs11";
    in
    {
      security.tpm2 = {
        enable = true;
        pkcs11 = {
          enable = true;
          # without FAPI, which it would otherwise try on every load: an
          # unprovisioned backend that only warns and creates directories
          package = pkgs.tpm2-pkcs11-esapi;
        };
        # skips the library probing for tpm2-abrmd before using the device
        tctiEnvironment.enable = true;
      };

      # /dev/tpmrm0; also lets anything running as the user trip the TPM's
      # dictionary-attack lockout, which locks LUKS TPM+PIN unlock too until
      # it expires
      users.users.${user.username} = {
        extraGroups = [ config.security.tpm2.tssGroup ];
        # ahead of the system ssh on PATH
        packages = [ sshWrapper ];
      };

      programs.ssh = {
        startAgent = true;
        # ssh-agent checks the provider's fully resolved path: the store path,
        # not /run/current-system, and past the .so symlink to its versioned file
        agentPKCS11Whitelist = "${providerDir}/libtpm2_pkcs11.so*";
      };

      # only one agent can own SSH_AUTH_SOCK; gnome-keyring would start this one
      services.gnome.gcr-ssh-agent.enable = false;

      # ssh-agent's pkcs11 helper inherits these
      systemd.user.services.ssh-agent.environment = {
        TPM2_PKCS11_STORE = store;
        TPM2_PKCS11_TCTI = "device:/dev/tpmrm0";
      };

      # for tpm2_ptool and ssh-keygen -D in shells
      environment.variables.TPM2_PKCS11_STORE = "$HOME/.tpm2_pkcs11";

      systemd.user.tmpfiles.rules = [ "d ${store} 0700 - - -" ];
    };
}
