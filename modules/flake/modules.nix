{ inputs, ... }:
{
  # adds the flake.modules.<class>.<name> option (type deferredModule), so
  # several files can contribute to the same module and have it merge
  imports = [ inputs.flake-parts.flakeModules.modules ];
}
