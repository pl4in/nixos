{ inputs, ... }:
{
  # flake.modules.<class>.<name>, so several files can add to one module
  imports = [ inputs.flake-parts.flakeModules.modules ];
}
