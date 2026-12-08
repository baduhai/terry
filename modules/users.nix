{ pkgs, lib, ... }:

{
  users.users.user = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [ "networkmanager" "wheel" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICQPkAyy+Du9Omc2WtnUF2TV8jFAF4H6mJi2D4IZ1nzg user@himalia"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO3Y0PVpGfJHonqDS7qoCFhqzUvqGq9I9sax+F9e/5cs user@io"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA1v3+q3EaruiiStWjubEJWvtejam/r41uoOpCdwJtLL user@rotterdam"
    ];
    hashedPassword = "$6$Pj7v/CpstyuWQQV0$cNujVDhfMBdwlGVEnnd8t71.kZPixbo0u25cd.874iaqLTH4V5fa1f98V5zGapjQCz5JyZmsR94xi00sUrntT0";
  };

  security.sudo.wheelNeedsPassword = false;

  # The Hermes agent runs as the `hermes` service user; allow it to escalate.
  security.sudo.extraRules = [
    {
      users = [ "hermes" ];
      commands = [ { command = "ALL"; options = [ "NOPASSWD" ]; } ];
    }
  ];

  programs.zsh = {
    enable = true;
    shellAliases = {
      cat = "${lib.getExe pkgs.bat} --paging=never --style=plain";
      ls = "${lib.getExe pkgs.eza} --git --icons --group-directories-first";
      la = "ls -hal";
      tree = "ls --tree";
      hermes = "sudo -u hermes env HERMES_HOME=/var/lib/hermes/.hermes-cli /run/current-system/sw/bin/hermes";
    };
  };
}
