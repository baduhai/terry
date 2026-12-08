let
  io = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO3Y0PVpGfJHonqDS7qoCFhqzUvqGq9I9sax+F9e/5cs user@io";
  rotterdam = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA1v3+q3EaruiiStWjubEJWvtejam/r41uoOpCdwJtLL user@rotterdam";
  terry = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICApvlAjzwKiAlr+bTq+CYGh6QUuXYOqkj9eIx5MvUpI root@terry";

  all = [ io rotterdam terry ];
in
{
  "secrets/hermes-env.age".publicKeys = all;
  "secrets/hermes-dashboard-env.age".publicKeys = all;
}
