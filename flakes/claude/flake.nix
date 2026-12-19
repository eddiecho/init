{
  inputs = {
    asd-ste100 = {
      url = "github:danyuchn/asd-ste100-skill";
      flake = false;
    };
  };

  outputs = inputs: {
    # Each name becomes a directory under ~/.claude/skills.
    skills = {
      inherit (inputs) asd-ste100;
    };
  };
}
