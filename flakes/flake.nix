{
  # Each input is one subflake in this directory, for one consumer.
  inputs = {
    claude.url = "path:./claude";
  };

  outputs = inputs: builtins.removeAttrs inputs ["self"];
}
