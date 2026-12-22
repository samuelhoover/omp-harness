import { spawn } from "node:child_process";
import { createHash } from "node:crypto";
import { access, chmod, constants, copyFile, mkdir, mkdtemp, readdir, readFile, rm } from "node:fs/promises";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import type { UsageLimit, UsageReport } from "@oh-my-pi/pi-ai";
import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const PROVIDER = "antigravity-cli";
const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;
const TIMEOUT_MS = 10_000;

async function resolveAgyBinary(): Promise<string | null> {
	const fromEnv = process.env.PI_AGY_REAL_PATH?.trim();
	if (fromEnv) {
		try {
			await access(fromEnv, constants.X_OK);
			return fromEnv;
		} catch {}
	}
	const binDir = join(homedir(), ".omp", PROVIDER, "bin");
	try {
		const raw: unknown = JSON.parse(await readFile(join(binDir, "install.json"), "utf8"));
		if (raw && typeof raw === "object" && "version" in raw && typeof raw.version === "string" && raw.version) {
			const candidate = join(binDir, raw.version, "agy");
			await access(candidate, constants.X_OK);
			return candidate;
		}
	} catch {}
	try {
		const entries = (await readdir(binDir, { withFileTypes: true }))
			.filter(d => d.isDirectory())
			.map(d => d.name)
			.sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
		for (let i = entries.length - 1; i >= 0; i--) {
			const candidate = join(binDir, entries[i], "agy");
			try {
				await access(candidate, constants.X_OK);
				return candidate;
			} catch {}
		}
	} catch {}
	return null;
}

function accountTokenPath(email?: string, accountId?: string): string | null {
	const identity = email?.trim()
		? `email:${email.trim().toLowerCase()}`
		: accountId?.trim()
			? `sub:${accountId.trim()}`
			: null;
	if (!identity) return null;
	const hash = createHash("sha256").update(identity).digest("hex");
	return join(homedir(), ".omp", PROVIDER, "gemini", hash, PROVIDER, "antigravity-oauth-token");
}

function runAgyUsage(agyBin: string, fakeHome: string, signal?: AbortSignal): Promise<string | null> {
	if (signal?.aborted) return Promise.resolve(null);
	const { promise, resolve } = Promise.withResolvers<string | null>();
	const child = spawn(agyBin, ["usage", "--json"], {
		stdio: ["ignore", "pipe", "ignore"],
		env: {
			...process.env,
			HOME: fakeHome,
			AGY_CLI_FORCE_FILE_TOKEN_STORAGE: "1",
			AGY_CLI_DISABLE_AUTO_UPDATE: "1",
		},
	});
	let stdout = "";
	let aborted = false;
	let done = false;
	const finish = (value: string | null) => {
		if (done) return;
		done = true;
		clearTimeout(timer);
		signal?.removeEventListener("abort", onAbort);
		resolve(value);
	};
	const onAbort = () => {
		aborted = true;
		clearTimeout(timer);
		child.kill("SIGKILL");
		child.stdout.destroy();
	};
	const timer = setTimeout(onAbort, TIMEOUT_MS);
	signal?.addEventListener("abort", onAbort, { once: true });
	child.stdout.setEncoding("utf8");
	child.stdout.on("data", chunk => {
		stdout += chunk;
	});
	child.on("error", () => finish(null));
	child.on("close", code => finish(!aborted && code === 0 ? stdout : null));
	return promise;
}

export function parseAgyUsage(raw: unknown, accountId?: string): UsageLimit[] {
	if (!raw || typeof raw !== "object" || !("command" in raw)) return [];
	const cmd = raw.command;
	if (!cmd || typeof cmd !== "object" || !("data" in cmd)) return [];
	const data = cmd.data;
	if (!data || typeof data !== "object" || !("groups" in data) || !Array.isArray(data.groups)) return [];
	const gemini = data.groups.find(
		(g): g is { name: string; buckets: unknown[] } =>
			Boolean(g) &&
			typeof g === "object" &&
			"name" in g &&
			typeof g.name === "string" &&
			g.name.toLowerCase().includes("gemini") &&
			"buckets" in g &&
			Array.isArray(g.buckets),
	);
	if (!gemini) return [];

	// Put 5h before weekly so the status line leads with the short window.
	const buckets = gemini.buckets
		.filter(
			(
				b,
			): b is {
				remaining_fraction: number;
				window?: unknown;
				id?: unknown;
				name?: unknown;
				reset_time?: unknown;
			} =>
				Boolean(b) &&
				typeof b === "object" &&
				"remaining_fraction" in b &&
				typeof b.remaining_fraction === "number" &&
				Number.isFinite(b.remaining_fraction),
		)
		.sort((a, b) => (a.window === "5h" ? -1 : b.window === "5h" ? 1 : 0));

	return buckets.map(bucket => {
		const rem = bucket.remaining_fraction;
		const win = typeof bucket.window === "string" ? bucket.window : undefined;
		const id = typeof bucket.id === "string" ? bucket.id : undefined;
		const name = typeof bucket.name === "string" ? bucket.name : undefined;
		const is5h = win === "5h";
		const windowId = is5h ? "5h" : win === "weekly" ? "7d" : win ?? id ?? "quota";
		const windowLabel = is5h ? "5 Hour" : win === "weekly" ? "7 Day" : name ?? windowId;
		const durationMs = is5h ? 5 * HOUR_MS : win === "weekly" ? 7 * DAY_MS : undefined;
		const resetsAt = typeof bucket.reset_time === "string" ? Date.parse(bucket.reset_time) : Number.NaN;
		const usedPct = Math.min(100, Math.max(0, Math.round((1 - rem) * 1000) / 10));
		const usedFraction = usedPct / 100;
		return {
			id: `${PROVIDER}:${id ?? windowId}`,
			label: `Gemini ${windowLabel}`,
			scope: {
				provider: PROVIDER,
				...(accountId ? { accountId } : {}),
				windowId,
				shared: true,
			},
			window: {
				id: windowId,
				label: windowLabel,
				...(durationMs !== undefined ? { durationMs } : {}),
				...(Number.isFinite(resetsAt) ? { resetsAt } : {}),
			},
			amount: {
				used: usedPct,
				limit: 100,
				remaining: Math.max(0, Math.round((100 - usedPct) * 10) / 10),
				usedFraction,
				remainingFraction: Math.max(0, 1 - usedFraction),
				unit: "percent",
			},
			status: rem <= 0 ? "exhausted" : usedFraction >= 0.9 ? "warning" : "ok",
		};
	});
}

export default function (pi: ExtensionAPI) {
	// shortcut: polls `agy usage --json` with a copied token in temp HOME/.gemini (agy usage lacks --gemini-dir) and maps only the Gemini Models group (non-Gemini antigravity-cli models show Gemini quota); drop once omp adds native antigravity-cli usage support
	pi.registerProvider(PROVIDER, {
		usage: {
			id: PROVIDER,
			async fetchUsage(params): Promise<UsageReport | null> {
				if (params.provider !== PROVIDER || params.signal?.aborted) return null;
				const agyBin = await resolveAgyBinary();
				const tokenSrc = accountTokenPath(params.credential.email, params.credential.accountId);
				if (!agyBin || !tokenSrc) return null;
				try {
					await access(tokenSrc);
				} catch {
					return null;
				}
				const fakeHome = await mkdtemp(join(tmpdir(), "omp-agy-usage-"));
				try {
					const tokenDir = join(fakeHome, ".gemini", PROVIDER);
					const tokenDst = join(tokenDir, "antigravity-oauth-token");
					await mkdir(tokenDir, { recursive: true, mode: 0o700 });
					await copyFile(tokenSrc, tokenDst);
					await chmod(tokenDst, 0o600);
					const raw = await runAgyUsage(agyBin, fakeHome, params.signal);
					if (!raw) return null;
					const limits = parseAgyUsage(JSON.parse(raw), params.credential.accountId);
					if (limits.length === 0) return null;
					return {
						provider: PROVIDER,
						fetchedAt: Date.now(),
						limits,
						metadata: {
							...(params.credential.accountId ? { accountId: params.credential.accountId } : {}),
							...(params.credential.email ? { email: params.credential.email } : {}),
						},
					};
				} catch {
					return null;
				} finally {
					await rm(fakeHome, { recursive: true, force: true }).catch(() => {});
				}
			},
		},
	});
}
