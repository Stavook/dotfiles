import gi

gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk

HIDDEN = {"NautilusHistoryControls", "NautilusViewControls", "GtkActionBar"}


def walk(widget):
    yield widget
    child = widget.get_first_child()
    while child:
        yield from walk(child)
        child = child.get_next_sibling()


def kind(widget):
    return widget.__gtype__.name


def keep_hidden(widget):
    widget.connect("notify::visible", lambda w, _: w.get_visible() and w.set_visible(False))
    widget.set_visible(False)


def has(widget, name):
    return any(kind(w) == name for w in walk(widget))


def trim(window):
    for widget in list(walk(window)):
        name = kind(widget)
        if name in HIDDEN:
            keep_hidden(widget)
        elif name == "NautilusPathBar":
            widget.set_opacity(0)
            widget.set_can_target(False)
            widget.set_can_focus(False)
        elif name == "GtkButton" and widget.get_action_name() == "view.new-folder" and in_toolbar(widget):
            keep_hidden(widget)
        elif name == "AdwHeaderBar":
            if in_toolbar(widget):
                widget.set_property("show-start-title-buttons", False)
                widget.set_property("show-end-title-buttons", False)
            elif in_sidebar(widget):
                keep_hidden(widget)
    return False


def in_toolbar(widget):
    while widget:
        if kind(widget) == "NautilusToolbar":
            return True
        widget = widget.get_parent()
    return False


def in_sidebar(widget):
    while widget:
        if kind(widget) == "AdwToolbarView":
            return has(widget, "NautilusSidebar") and not has(widget, "NautilusToolbar")
        widget = widget.get_parent()
    return False


def added(windows, position, _removed, count):
    for i in range(position, position + count):
        window = windows.get_item(i)
        if kind(window) == "NautilusWindow":
            GLib.idle_add(trim, window)


toplevels = Gtk.Window.get_toplevels()
toplevels.connect("items-changed", added)
added(toplevels, 0, 0, toplevels.get_n_items())
