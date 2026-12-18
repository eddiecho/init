return {
	settings = {
		["nil"] = {
			nix = {
				flake = {
					autoArchive = true,
					-- Do not enable. Under the 2560 MiB default memory limit, every input fails to evaluate.
					-- Without the limit, evaluation of nixpkgs uses more than 12 GB and the OOM killer stops it.
					autoEvalInputs = false,
				},
			},
		},
	},
}
