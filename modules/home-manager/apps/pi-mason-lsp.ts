import { execFile } from "node:child_process";
import { mkdtemp, readFile, rename, rm, writeFile } from "node:fs/promises";
import { homedir, tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const generateLua = join(dirname(fileURLToPath(import.meta.url)), "generate.lua");

// pi-lsp-adapter reads this path. It does not use the Pi agent directory setting.
const configPath = join(homedir(), ".pi", "agent", "lsp.json");

// The built-in catalog of pi-lsp-adapter 0.2.1. The adapter uses the first
// server whose filetypes include the file's filetype, and built-in servers come
// first. An empty filetypes list keeps a built-in server from shadowing a
// Neovim server. A system install keeps the adapter from downloading a
// built-in server. Compare this list with the catalog when you change the version.
const builtinServers = ["vtsls", "pyright", "gopls", "rust-analyzer", "yamlls", "jsonls", "jdtls", "clangd"];

type Json = Record<string, unknown>;

interface PluginServer {
	command: string;
	args?: string[];
	extensionToLanguage: Record<string, string>;
	settings?: Json;
	initializationOptions?: Json;
}

async function generate(): Promise<Record<string, PluginServer>> {
	const dir = await mkdtemp(join(tmpdir(), "pi-mason-lsp-"));
	try {
		const out = join(dir, "plugin.json");
		await promisify(execFile)("nvim", ["--headless", "-c", `luafile ${generateLua}`, "-c", "qa!"], {
			env: { ...process.env, MASON_LSP_PLUGIN_JSON: out },
			timeout: 30_000,
		});
		return JSON.parse(await readFile(out, "utf8")).lspServers;
	} finally {
		await rm(dir, { recursive: true, force: true });
	}
}

function adapterConfig(plugin: Record<string, PluginServer>): Json {
	const extensions: Record<string, string> = {};
	const servers: Record<string, Json> = Object.fromEntries(
		builtinServers.map((id) => [id, { filetypes: [], install: { type: "system" } }]),
	);
	for (const [id, server] of Object.entries(plugin)) {
		Object.assign(extensions, server.extensionToLanguage);
		const command = [server.command, ...(server.args ?? [])];
		servers[id] = {
			displayName: id,
			filetypes: [...new Set(Object.values(server.extensionToLanguage))],
			// No root markers: the server starts in the Pi working directory, as in Claude Code.
			rootMarkers: [],
			install: { type: "system", command },
			command,
			settings: server.settings ?? {},
			initializationOptions: server.initializationOptions ?? {},
			lazy: true,
		};
	}
	// The adapter starts a server only after an install records it in its
	// lockfile. For a system install, "auto" records the command on first use and
	// downloads nothing.
	return { installMode: "auto", filetypeOverrides: { extensions }, servers };
}

// pi-lsp-adapter reads lsp.json at session_start. Pi awaits this factory
// before session_start, so the adapter reads the new file.
export default async function (pi: ExtensionAPI) {
	let failure: string | undefined;
	try {
		const tmp = `${configPath}.tmp`;
		await writeFile(tmp, `${JSON.stringify(adapterConfig(await generate()), null, 2)}\n`);
		await rename(tmp, configPath);
	} catch (error) {
		failure = error instanceof Error ? error.message : String(error);
	}

	pi.on("session_start", (_event, ctx) => {
		if (failure && ctx.hasUI) {
			ctx.ui.notify(`mason-lsp: cannot generate ${configPath}. The previous file stays. ${failure}`, "warning");
		}
	});
}
