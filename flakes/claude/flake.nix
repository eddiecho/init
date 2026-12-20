{
  inputs = {
    asd-ste100 = {
      url = "github:danyuchn/asd-ste100-skill";
      flake = false;
    };
    janestreet-agent-skills = {
      url = "github:janestreet/agent_skills";
      flake = false;
    };
  };

  outputs = inputs: {
    # Each name becomes a directory under ~/.claude/skills.
    skills = {
      inherit (inputs) asd-ste100;
      socratic-tutor = "${inputs.janestreet-agent-skills}/socratic-tutor";
    };
  };
}
