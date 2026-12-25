/**
 * quota-all: always shows quota usage for every subscription logged in to Pi in the bottom status bar, whatever model is selected.
 *
 * - Shows only the providers in PROVIDERS that have an OAuth login in auth.json. No configuration needed.
 * - Reads tokens only from Pi's auth.json (readStoredCredential) and sends them only to each provider's own endpoint.
 * - Refreshes every 5 minutes and after each turn. /quota-all refreshes immediately.
 * - Example:  Codex W 9% ↻5d 12h   Copilot M 0.9% ↻15d 13h   Claude 5h 12% · W 30% ↻3h 2m
 */
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { readStoredCredential } from "@earendil-works/pi-coding-agent";

const STATUS_KEY = "quota-all";
const REFRESH_MS = 5 * 60_000;
const TIMEOUT_MS = 6_000;

type Window = { label: string; used: number; resetAt?: number };
type Reading = { name: string; windows: Window[]; error?: string };
type Cred = Record<string, any>;
type Provider = {
	id: string;
	name: string;
	/** Extracts the token. Returns undefined when not logged in. */
	token: (c: Cred) => string | undefined;
	read: (token: string, c: Cred) => Promise<Window[]>;
};

// ---------- helpers ----------

async function getJson(url: string, token: string, headers: Record<string, string> = {}): Promise<any> {
	const res = await fetch(url, {
		method: "GET",
		redirect: "error",
		signal: AbortSignal.timeout(TIMEOUT_MS),
		headers: { accept: "application/json", authorization: `Bearer ${token}`, ...headers },
	});
	if (!res.ok) {
		void res.body?.cancel().catch(() => {});
		throw new Error(`HTTP ${res.status}`);
	}
	return res.json();
}

function jwtClaims(token: string): any {
	try {
		return JSON.parse(Buffer.from(token.split(".")[1] ?? "", "base64url").toString("utf8"));
	} catch {
		return undefined;
	}
}

const num = (v: unknown): number | undefined => (typeof v === "number" && Number.isFinite(v) ? v : undefined);
const iso = (v: unknown): number | undefined => {
	if (typeof v !== "string") return undefined;
	const t = Date.parse(v);
	return Number.isFinite(t) ? t : undefined;
};
const win = (label: string, used: number | undefined, resetAt?: number): Window | undefined =>
	used === undefined ? undefined : { label, used, resetAt };
const compact = (ws: (Window | undefined)[]) => ws.filter((w): w is Window => !!w);

// ---------- providers ----------

const PROVIDERS: Provider[] = [
	{
		id: "openai-codex",
		name: "Codex",
		token: (c) => c.access,
		async read(token, c) {
			const accountId = c.accountId ?? jwtClaims(token)?.["https://api.openai.com/auth"]?.chatgpt_account_id;
			const p = await getJson("https://chatgpt.com/backend-api/wham/usage", token, accountId ? { "ChatGPT-Account-Id": accountId } : {});
			const lanes = [p?.rate_limit?.primary_window, p?.rate_limit?.secondary_window].filter(Boolean);
			return compact(([[18000, "5h"], [604800, "W"]] as const).map(([secs, label]) => {
				const lane = lanes.find((l: any) => l.limit_window_seconds === secs);
				const reset = num(lane?.reset_at);
				return lane ? win(label, num(lane.used_percent), reset ? reset * 1000 : undefined) : undefined;
			}));
		},
	},
	{
		id: "github-copilot",
		name: "Copilot",
		// Pi stores the GitHub OAuth token in `refresh`. `access` is a short-lived inference token.
		token: (c) => c.refresh,
		async read(token, c) {
			const host = c.enterpriseUrl && c.enterpriseUrl !== "github.com"
				? `api.${String(c.enterpriseUrl).replace(/^https?:\/\//, "")}`
				: "api.github.com";
			const p = await getJson(`https://${host}/copilot_internal/user`, token, {
				"User-Agent": "GitHubCopilotChat/0.35.0",
				"Editor-Version": "vscode/1.107.0",
				"Editor-Plugin-Version": "copilot-chat/0.35.0",
				"Copilot-Integration-Id": "vscode-chat",
			});
			const q = p?.quota_snapshots?.premium_interactions;
			if (!q || q.unlimited === true) return [];
			let left = num(q.percent_remaining);
			if (left === undefined && num(q.entitlement) && num(q.remaining) !== undefined) left = (q.remaining / q.entitlement) * 100;
			return compact([win("M", left === undefined ? undefined : 100 - left, iso(p?.quota_reset_date_utc) ?? iso(p?.quota_reset_date))]);
		},
	},
	{
		id: "anthropic",
		name: "Claude",
		token: (c) => c.access,
		async read(token) {
			const p = await getJson("https://api.anthropic.com/api/oauth/usage", token, { "anthropic-beta": "oauth-2025-04-20" });
			const limits: any[] = Array.isArray(p?.limits) ? p.limits : [];
			return compact(([["5h", "session", "five_hour"], ["W", "weekly_all", "seven_day"]] as const).map(([label, kind, legacy]) => {
				const l = limits.find((x) => x?.kind === kind);
				if (l) return win(label, num(l.percent), iso(l.resets_at));
				return win(label, num(p?.[legacy]?.utilization), iso(p?.[legacy]?.resets_at));
			}));
		},
	},
	{
		id: "xai",
		name: "Grok",
		token: (c) => c.access,
		async read(token) {
			const claims = jwtClaims(token);
			const user = claims?.sub ?? claims?.principal_id;
			if (!user) return [];
			const p = await getJson("https://cli-chat-proxy.grok.com/v1/billing?format=credits", token, {
				"X-XAI-Token-Auth": "xai-grok-cli", "x-userid": String(user),
				"x-grok-client-version": "quota-all", "x-grok-client-mode": "headless",
			});
			const period = p?.config?.currentPeriod;
			const label = ({ USAGE_PERIOD_TYPE_WEEKLY: "W", USAGE_PERIOD_TYPE_MONTHLY: "M" } as Record<string, string>)[period?.type];
			return label ? compact([win(label, num(p?.config?.creditUsagePercent), iso(period?.end))]) : [];
		},
	},
	{
		id: "google-ai-ultra",
		name: "Gemini",
		token: (c) => c.access,
		async read(token) {
			const p = await getJson("https://generativelanguage.googleapis.com/v1alpha:getUsagePerUserQuota", token);
			const left = num(p?.remainingPercentage);
			return compact([win("M", left === undefined ? undefined : 100 - left, iso(p?.resetTime))]);
		},
	},
	{
		id: "kimi-coding",
		name: "Kimi",
		token: (c) => c.access,
		async read(token) {
			const p = await getJson("https://api.kimi.com/coding/v1/usages", token);
			const u = p?.usage ?? p;
			const used = num(u?.used), limit = num(u?.limit);
			const pct = num(u?.used_percent) ?? (used !== undefined && limit ? (used / limit) * 100 : undefined);
			return compact([win("W", pct, iso(u?.reset_time ?? u?.resets_at))]);
		},
	},
];

function credential(provider: string): Cred | undefined {
	try {
		const c = readStoredCredential(provider) as any;
		return c && c.type === "oauth" ? c : undefined;
	} catch {
		return undefined;
	}
}

async function readAll(): Promise<Reading[]> {
	const jobs = PROVIDERS.flatMap((prov) => {
		const c = credential(prov.id);
		const token = c && prov.token(c);
		if (!c || !token) return [];
		return [
			prov.read(token, c)
				.then((windows): Reading => ({ name: prov.name, windows }))
				.catch((e): Reading => ({ name: prov.name, windows: [], error: e instanceof Error ? e.message : String(e) })),
		];
	});
	return Promise.all(jobs);
}

// ---------- rendering ----------

function fmtDuration(ms: number): string {
	if (ms <= 0) return "now";
	const m = Math.floor(ms / 60_000);
	const d = Math.floor(m / 1440), h = Math.floor((m % 1440) / 60), mm = m % 60;
	if (d > 0) return `${d}d ${h}h`;
	if (h > 0) return `${h}h ${mm}m`;
	return `${mm}m`;
}

function fmtPercent(used: number): string {
	const u = Math.max(0, Math.min(100, used));
	return u < 10 ? `${u.toFixed(1).replace(/\.0$/, "")}%` : `${Math.round(u)}%`;
}

function render(readings: Reading[], ctx: ExtensionContext): string {
	const t = ctx.ui.theme;
	const now = Date.now();
	return readings.map((r) => {
		if (r.error) return `${t.fg("dim", r.name)} ${t.fg("error", "!")}`;
		if (r.windows.length === 0) return `${t.fg("dim", r.name)} ${t.fg("dim", "—")}`;
		const ws = r.windows.map((w) => {
			const colour = w.used >= 90 ? "error" : w.used >= 70 ? "warning" : "success";
			return `${t.fg("dim", w.label)} ${t.fg(colour, fmtPercent(w.used))}`;
		});
		const nextReset = r.windows.map((w) => w.resetAt).filter((x): x is number => !!x).sort((a, b) => a - b)[0];
		const reset = nextReset ? t.fg("dim", ` ↻${fmtDuration(nextReset - now)}`) : "";
		return `${t.fg("accent", r.name)} ${ws.join(t.fg("dim", " · "))}${reset}`;
	}).join("   ");
}

// ---------- lifecycle ----------

export default function (pi: ExtensionAPI) {
	let timer: ReturnType<typeof setInterval> | undefined;
	let inFlight: Promise<void> | undefined;
	let current: ExtensionContext | undefined;

	const refresh = (ctx: ExtensionContext) => {
		if (!ctx.hasUI) return Promise.resolve();
		if (inFlight) return inFlight;
		inFlight = readAll()
			.then((readings) => ctx.ui.setStatus(STATUS_KEY, readings.length ? render(readings, ctx) : undefined))
			.finally(() => { inFlight = undefined; });
		return inFlight;
	};

	pi.on("session_start", async (_e, ctx) => {
		current = ctx;
		clearInterval(timer);
		void refresh(ctx);
		timer = setInterval(() => { if (current) void refresh(current); }, REFRESH_MS);
	});
	pi.on("turn_end", async (_e, ctx) => { current = ctx; void refresh(ctx); });
	pi.on("session_shutdown", async () => { clearInterval(timer); timer = undefined; });

	pi.registerCommand("quota-all", {
		description: "Refresh quota usage for all connected subscriptions now",
		handler: async (_args, ctx) => {
			await refresh(ctx);
			ctx.ui.notify("quota-all: refreshed", "info");
		},
	});
}
