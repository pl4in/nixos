{
  # kernel code any user can reach; unprivileged user namespaces stay on for
  # rootless podman, browsers and umu, which widens that reach
  flake.modules.nixos.kernel-hardening = {
    boot.kernel.sysctl = {
      "dev.tty.ldisc_autoload" = 0;
      # a program failing with EPERM from io_uring_setup is this; 1 would
      # allow root only
      "kernel.io_uring_disabled" = 2;
      "kernel.kptr_restrict" = 2;
      # this kernel lacks CONFIG_KEXEC_SIG, so lockdown doesn't check
      # kexec_file_load
      "kernel.kexec_load_disabled" = 1;
      "net.core.bpf_jit_harden" = 2;
      # overrides systemd's 50-coredump.conf
      "fs.suid_dumpable" = 0;
    };

    # stops autoloading only; root can still modprobe one by hand (hfsplus to
    # mount a Mac drive)
    boot.blacklistedKernelModules = [
      "sctp"
      "rds"
      "tipc"
      "n_hdlc"
      "ax25"
      "netrom"
      "rose"
      "x25"
      "atm"
      "appletalk"
      "af_802154"
      "can"
      "vivid"
      "cramfs"
      "freevxfs"
      "jffs2"
      "hfs"
      "hfsplus"
    ];
  };
}
