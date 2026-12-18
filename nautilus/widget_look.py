import gi

gi.require_version("Gdk", "4.0")
gi.require_version("Gtk", "4.0")
from gi.repository import Gdk, GLib, GObject, Gtk

FOLDER = "\ue0d7"
SEARCH = "\ue151"

CSS = """
.nautilus-window { font-size: 16px; }

.nautilus-window toolbarview,
.nautilus-window toolbarview stack,
.nautilus-window toolbarview scrolledwindow,
.nautilus-window toolbarview viewport,
.nautilus-window toolbarview .view,
.nautilus-window toolbarview columnview,
.nautilus-window toolbarview listview,
.nautilus-window toolbarview gridview,
.nautilus-window placessidebar,
.nautilus-window placessidebar list,
.nautilus-window placessidebar row,
.nautilus-window columnview row {
  background-color: @window_bg_color;
}

.nautilus-window .sidebar-pane {
  border-right: 1px solid alpha(@window_fg_color, 0.12);
}

.nautilus-window toolbarview headerbar {
  min-height: 40px;
  padding: 0;
  border-bottom: 1px solid alpha(@window_fg_color, 0.12);
}
.nautilus-window toolbarview headerbar button,
.nautilus-window toolbarview headerbar entry,
.nautilus-window toolbarview headerbar .nautilus-query-editor {
  min-height: 28px;
  margin-top: 4px;
  margin-bottom: 4px;
  padding-top: 0;
  padding-bottom: 0;
}
.nautilus-window toolbarview headerbar button {
  background-color: transparent;
  border-color: transparent;
}
.nautilus-window toolbarview headerbar button:hover,
.nautilus-window toolbarview headerbar button:checked {
  background-color: alpha(@window_fg_color, 0.9);
  color: @window_bg_color;
}
.nautilus-window toolbarview headerbar entry,
.nautilus-window toolbarview headerbar .nautilus-query-editor {
  margin-top: 0;
  margin-bottom: 0;
}
.nautilus-window toolbarview headerbar .nautilus-query-editor button {
  min-height: 24px;
  margin-top: 0;
  margin-bottom: 0;
}

.nautilus-window .widget-icon { font-family: lucide; font-size: 18px; }
.nautilus-window .widget-title { font-size: 18px; font-weight: bold; }

.nautilus-window columnview > header > button {
  min-height: 28px;
  padding-top: 0;
  padding-bottom: 0;
  background-color: transparent;
  border-color: transparent;
  color: alpha(@window_fg_color, 0.55);
  font-weight: normal;
  letter-spacing: 1px;
  text-transform: uppercase;
}
.nautilus-window columnview > header > button:hover { color: @window_fg_color; }
.nautilus-window columnview > header {
  border-bottom: 1px solid alpha(@window_fg_color, 0.12);
}

.nautilus-window .nautilus-list-view columnview > listview {
  border-spacing: 0;
  padding-top: 6px;
}
.nautilus-window .nautilus-list-view .nautilus-view-cell {
  padding-top: 2px;
  padding-bottom: 2px;
}

.nautilus-window placessidebar row {
  min-height: 32px;
  padding-top: 0;
  padding-bottom: 0;
}

.nautilus-window columnview > listview > row:hover,
.nautilus-window gridview > child:hover,
.nautilus-window placessidebar row:hover {
  background-color: alpha(@window_fg_color, 0.08);
}
.nautilus-window columnview > listview > row:selected,
.nautilus-window gridview > child:selected,
.nautilus-window placessidebar row:selected {
  background-color: alpha(@window_fg_color, 0.9);
  color: @window_bg_color;
}

.nautilus-window .floating-bar {
  background-color: @window_bg_color;
  border: 1px solid alpha(@accent_bg_color, 0.7);
  box-shadow: none;
}
"""


def kind(widget):
    return widget.__gtype__.name


def walk(widget):
    yield widget
    child = widget.get_first_child()
    while child:
        yield from walk(child)
        child = child.get_next_sibling()


def icon(glyph):
    label = Gtk.Label(label=glyph)
    label.add_css_class("widget-icon")
    return label


def add_title(window, path_bar):
    switcher = path_bar.get_ancestor(Gtk.Stack)
    title = Gtk.Label(xalign=0, ellipsize=3, hexpand=True)
    title.add_css_class("widget-title")
    window.bind_property("title", title, "label", GObject.BindingFlags.SYNC_CREATE)
    header = Gtk.Box(spacing=8, margin_start=10, hexpand=True)
    header.append(icon(FOLDER))
    header.append(title)
    switcher.get_parent().prepend(header)

    def update(*_):
        showing_path = switcher.get_visible_child() == path_bar
        switcher.set_visible(not showing_path)
        header.set_visible(showing_path)

    switcher.connect("notify::visible-child", update)
    update()


def restyle(window):
    widgets = list(walk(window))
    for widget in widgets:
        if kind(widget) == "NautilusPathBar":
            add_title(window, widget)
        elif kind(widget) == "GtkToggleButton" and widget.get_action_name() == "slot.search-visible":
            widget.set_child(icon(SEARCH))
    return False


def added(windows, position, _removed, count):
    for i in range(position, position + count):
        window = windows.get_item(i)
        if kind(window) == "NautilusWindow":
            GLib.idle_add(restyle, window)


provider = Gtk.CssProvider()
provider.load_from_string(CSS)
Gtk.StyleContext.add_provider_for_display(
    Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1
)

toplevels = Gtk.Window.get_toplevels()
toplevels.connect("items-changed", added)
added(toplevels, 0, 0, toplevels.get_n_items())
