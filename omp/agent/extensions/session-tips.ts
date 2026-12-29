import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const TIPS = [
	'`omp --goal "<goal>"` starts fresh in goal mode and bypasses autoResume',
	"`--plan-yolo` plans read-only on the strong model, then executes on `smol` (`--plan-yolo-into` to change)",
	"`--prewalk` switches to a cheap model at the first edit once the plan's todo list exists",
	"`--fork <id>` explores an alternative without touching the original session",
	"`--restore <id>` resumes and finishes what an interrupted session left running",
	"`--no-session` runs throwaway work without saving a session",
	"`checkpoint` before risky exploration; `rewind` keeps only its report",
	"`/memory view`, `/memory stats`, and `/memory enqueue` inspect and force sharpshooter capture",
	"`.omp/config.yml` in a repo overrides roles, thresholds, and tool policy for that repo only",
	"`--profile <name>` isolates auth, sessions, and settings (e.g. work vs personal)",
];

type TipContext = { agent: { kind: string }; hasUI: boolean; ui: { notify(message: string, type: "info"): void } };

function showTip(ctx: TipContext): void {
	if (ctx.agent.kind !== "main" || !ctx.hasUI) return;
	ctx.ui.notify(`Tip: ${TIPS[Math.floor(Math.random() * TIPS.length)]}`, "info");
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", (_event, ctx) => showTip(ctx));
	pi.on("session_switch", (_event, ctx) => showTip(ctx));
}
