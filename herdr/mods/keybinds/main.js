import { View, div } from "gpui-kit";
import { v_flex, h_flex, InputState, Input } from "gpui-base";
import { keys, props, closeOverlay, theme, settings, window } from "herdr";

const LABELS = {
  "space.select:#": "Go to space #",
  "tab.select:#": "Go to tab #",
  "space.new": "New space",
  "space.next": "Next space",
  "space.prev": "Previous space",
  "space.rename": "Rename space",
  "tab.new": "New tab",
  "tab.next": "Next tab",
  "tab.prev": "Previous tab",
  "tab.close": "Close tab",
  "tab.rename": "Rename tab",
  "pane.go:left": "Focus pane to the left",
  "pane.go:right": "Focus pane to the right",
  "pane.go:up": "Focus pane above",
  "pane.go:down": "Focus pane below",
  "pane.swap:left": "Swap pane with the one to the left",
  "pane.swap:right": "Swap pane with the one to the right",
  "pane.swap:up": "Swap pane with the one above",
  "pane.swap:down": "Swap pane with the one below",
  "pane.split:right": "Split pane to the right",
  "pane.split:down": "Split pane downward",
  "pane.close": "Close pane",
  "pane.zoom": "Zoom / unzoom pane",
  "agent.next": "Jump to next agent",
  "agent.prev": "Jump to previous agent",
  "app.zoom_in": "Zoom in (UI)",
  "app.zoom_out": "Zoom out (UI)",
  "app.zoom_reset": "Reset zoom",
  "app.help": "Show keybind help",
  "app.palette": "Command palette",
  "app.settings": "Settings",
  "layout.toggle:sidebar": "Toggle sidebar",
  "layout.switch": "Switch layout",
  "mod.open:picker": "Open terminal picker",
  "terminal.copy": "Copy selection",
  "terminal.paste": "Paste",
  "terminal.paste_image": "Paste image",
  "terminal.search": "Search in terminal",
  "send:\u0017": "Delete word backward",
  "send:\u001bb": "Move cursor one word left",
  "send:\u001bf": "Move cursor one word right",
};

const GROUPS = [
  ["Spaces", /^space\./],
  ["Tabs", /^tab\./],
  ["Panes", /^pane\./],
  ["Agents", /^agent\./],
  ["Terminal", /^terminal\.|^send:/],
  ["Window & app", /./],
];

const MOD_ORDER = ["ctrl", "alt", "shift", "cmd", "fn"];
const MOD_ALIAS = { ctrl: "ctrl", control: "ctrl", alt: "alt", option: "alt", shift: "shift", cmd: "cmd", super: "cmd", win: "cmd", platform: "cmd", fn: "fn" };
const SHIFTED = { "?": "/", "+": "=", "_": "-", "{": "[", "}": "]", "|": "\\", ":": ";", "\"": "'", "<": ",", ">": ".", "~": "`", "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0" };

function normalize(stroke) {
  const parts = stroke.toLowerCase().split("-");
  let key = parts.pop();
  if (key === "" && parts[parts.length - 1] === "") { parts.pop(); key = "-"; }
  const mods = new Set(parts.map((p) => MOD_ALIAS[p]).filter(Boolean));
  if (SHIFTED[key]) { key = SHIFTED[key]; mods.add("shift"); }
  return [...MOD_ORDER.filter((m) => mods.has(m)), key].join("-");
}

function pretty(stroke) {
  const mac = window()?.platform === "macos";
  const names = mac
    ? { ctrl: "⌃", alt: "⌥", shift: "⇧", cmd: "⌘", fn: "Fn" }
    : { ctrl: "Ctrl", alt: "Alt", shift: "Shift", cmd: "Super", fn: "Fn" };
  const keyNames = { pageup: "PgUp", pagedown: "PgDn", escape: "Esc", backspace: "⌫", insert: "Ins", left: "←", right: "→", up: "↑", down: "↓", tab: "Tab", enter: "Enter", space: "Space" };
  const parts = stroke.split("-");
  let key = parts.pop();
  if (key === "" && parts[parts.length - 1] === "") { parts.pop(); key = "-"; }
  const label = keyNames[key.toLowerCase()] ?? (key.length === 1 ? key.toUpperCase() : key[0].toUpperCase() + key.slice(1));
  return [...parts.map((p) => names[MOD_ALIAS[p.toLowerCase()]] ?? p), label];
}

function fallbackLabel(action) {
  if (action.startsWith("send:")) return "Type " + JSON.stringify(action.slice(5));
  const [name, arg] = action.split(":");
  const words = name.replace(/[._]/g, " ");
  return (arg ? `${words} ${arg}` : words).replace(/^./, (c) => c.toUpperCase());
}

function buildCards() {
  const byId = new Map();
  for (const k of keys()) {
    if (k.section.startsWith("mod:")) continue;
    const m = k.action.match(/^(space|tab)\.select:(\d)$/);
    const id = m ? `${m[1]}.select:#` : k.action;
    let card = byId.get(id);
    if (!card) {
      card = { id, action: k.action, numbered: !!m, label: LABELS[id] ?? fallbackLabel(k.action), bindings: [], sections: new Set() };
      card.group = GROUPS.find(([, re]) => re.test(k.action))[0];
      byId.set(id, card);
    }
    card.bindings.push({ keys: k.keys, section: k.section, n: m ? Number(m[2]) : null });
    card.sections.add(k.section);
  }
  return [...byId.values()];
}

export default class Keybinds extends View {
  init(_props, cx) {
    this.filter = "";
    this.input = InputState.new({ placeholder: "Filter by action or key…" });
    this.input.on("change", (_e, cx) => { this.filter = this.input.value(); cx.notify(); });
    this.input.focus();
    cx.timer.after(300, () => this.input.focus());
  }

  keycaps(t, stroke) {
    return h_flex().gap(4).children(pretty(stroke).map((p) =>
      div().px(8).py(3).min_w(26).flex().justify_center().rounded(6).border_1().border_b_2()
        .border_color(t.input).bg(t.background).text_color(t.foreground)
        .font_family(settings().font_family ?? "monospace").child(p)));
  }

  render(cx) {
    const t = theme();
    const f = this.filter.toLowerCase();
    const cards = buildCards().filter((c) => !f || c.label.toLowerCase().includes(f) || c.action.includes(f)
      || c.bindings.some((b) => b.keys.includes(f) || pretty(b.keys).join(" ").toLowerCase().includes(f)));
    const groups = GROUPS.map(([name]) => [name, cards.filter((c) => c.group === name)]).filter(([, r]) => r.length);
    return v_flex()
      .id("keybinds")
      .on_key_down((e, cx) => {
        if (e.key === "escape") { cx.stop_propagation(); closeOverlay(props()?.overlay); }
      })
      .size_full().min_h(0).p(18).gap(12).bg(t.popover).text_size(13).text_color(t.foreground)
      .child(h_flex().h(26).items_center()
        .child(div().flex_1().text_size(15).font_semibold().child("Keybinds"))
        .child(div().id("kb-esc").px(6).py(2).rounded(5).text_size(11).text_color(t.dim).cursor_pointer()
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .on_click(() => closeOverlay(props()?.overlay)).child("Esc")))
      .child(Input.new(this.input).h(34).flex_none().px(10).rounded(8).border_1().border_color(t.accent).bg(t.background).text_size(12.5).text_color(t.foreground))
      .child(v_flex().id("kb-list").flex_1().min_h(0).overflow_y_scrollbar().gap(12).children(groups.map(([name, rows]) =>
        v_flex().gap(2)
          .child(div().text_size(11).font_medium().text_color(t.dim).child(name))
          .children(rows.map((c) => {
            const shown = c.numbered ? [c.bindings[0].keys.replace(/\d$/, "1"), "…", c.bindings[c.bindings.length - 1].keys] : c.bindings.map((b) => b.keys);
            const where = [...c.sections].filter((x) => x !== "global");
            return h_flex().min_h(32).px(8).rounded(7).items_center().gap(10).hover((s) => s.bg(t.hover))
              .child(div().flex_1().truncate().child(c.label.replace("#", "1–9")))
              .when(where.length > 0, (el) => el.child(div().text_size(11).text_color(t.dim).child(`in ${where.join(", ")}`)))
              .child(h_flex().gap(8).items_center().children(shown.flatMap((k, i) => [
                ...(i && k !== "…" && shown[i - 1] !== "…" ? [div().text_color(t.dim).child("/")] : []),
                k === "…" ? div().text_color(t.dim).child("…") : this.keycaps(t, k)])));
          })))));
  }
}
