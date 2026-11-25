#!/usr/bin/env python3
"""IPMICopy - bat/tat tinh nang go clipboard vao console HTML5."""
import os
import subprocess
import tkinter as tk

from PIL import Image, ImageDraw, ImageTk

STATE_DIR = os.path.expanduser("~/.config/ipmicopy")
STATE_FILE = os.path.join(STATE_DIR, "state")

PASTE_BIN = "/usr/bin/ipmicopy-paste"
SHORTCUT_PATH = "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ipmicopy/"
SCHEMA = "org.gnome.settings-daemon.plugins.media-keys"
BIND_SCHEMA = f"org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:{SHORTCUT_PATH}"

LOGO_CANDIDATES = [
    "/usr/share/ipmicopy/logo.png",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets", "logo.png"),
]

BG = "#ffffff"
ACCENT_BAR = "#0369a1"
TEXT_DARK = "#0f172a"
BLUE = "#0369a1"
SUBTEXT = "#64748b"
STATUS_RED = "#dc2626"
HINT = "#94a3b8"
TRACK_OFF = "#d1d5db"


XFCE_CHANNEL = "xfce4-keyboard-shortcuts"
XFCE_PROP = "/commands/custom/<Primary><Alt><Shift>v"


def ensure_shortcut() -> None:
    """Gan Ctrl+Alt+Shift+V -> ipmicopy-paste cho moi desktop co mat tren may.

    Khong doan desktop qua XDG_CURRENT_DESKTOP vi trong phien xrdp bien nay
    co the rong (vd ~/.xsession chi chay xfce4-session). Ghi vao ca xfconf
    (XFCE) va gsettings (GNOME): desktop nao khong dung thi bo qua, vo hai.
    """
    ensure_shortcut_xfce()
    ensure_shortcut_gnome()


def ensure_shortcut_xfce() -> None:
    """XFCE khong doc gsettings, phim tat nam trong xfconf channel xfce4-keyboard-shortcuts."""
    try:
        # -n -t string: tao moi neu chua co, ghi de neu da co
        subprocess.run(
            ["xfconf-query", "-c", XFCE_CHANNEL, "-p", XFCE_PROP,
             "-n", "-t", "string", "-s", PASTE_BIN],
            capture_output=True, timeout=3,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired):
        pass  # khong co xfconf-query, bo qua


def ensure_shortcut_gnome() -> None:
    """Gan phim tat qua gsettings (GNOME)."""
    try:
        current = subprocess.run(
            ["gsettings", "get", SCHEMA, "custom-keybindings"],
            capture_output=True, text=True, timeout=3,
        ).stdout.strip()
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return  # khong phai GNOME hoac gsettings khong co san, bo qua

    if SHORTCUT_PATH not in current:
        if current in ("@as []", "[]", ""):
            new_list = f"['{SHORTCUT_PATH}']"
        else:
            new_list = current.rstrip("]") + f", '{SHORTCUT_PATH}']"
        subprocess.run(["gsettings", "set", SCHEMA, "custom-keybindings", new_list])

    # luon ghi de name/command/binding de tu sua neu ban cu de lai gia tri cu
    subprocess.run(["gsettings", "set", BIND_SCHEMA, "name", "IPMI Paste"])
    subprocess.run(["gsettings", "set", BIND_SCHEMA, "command", PASTE_BIN])
    subprocess.run(["gsettings", "set", BIND_SCHEMA, "binding", "<Control><Alt><Shift>v"])


def read_state() -> bool:
    try:
        with open(STATE_FILE, "r") as f:
            return f.read().strip() == "on"
    except FileNotFoundError:
        return False


def write_state(on: bool) -> None:
    os.makedirs(STATE_DIR, exist_ok=True)
    with open(STATE_FILE, "w") as f:
        f.write("on" if on else "off")


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def render_switch(w, h, on, on_color, off_color):
    """Ve cong tac bang PIL o do phan giai cao roi thu nho lai -> vien muot, khong rang cua."""
    scale = 6
    img = Image.new("RGBA", (w * scale, h * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    track = hex_to_rgb(on_color if on else off_color)
    draw.rounded_rectangle(
        [0, 0, w * scale - 1, h * scale - 1], radius=(h * scale) // 2, fill=track
    )
    pad = 5 * scale
    knob_d = h * scale - 2 * pad
    knob_x = (w * scale - knob_d - pad) if on else pad
    draw.ellipse([knob_x, pad, knob_x + knob_d, pad + knob_d], fill=(255, 255, 255, 255))
    img = img.resize((w, h), Image.LANCZOS)
    return ImageTk.PhotoImage(img)


def load_logo(max_width=170):
    for path in LOGO_CANDIDATES:
        if os.path.exists(path):
            im = Image.open(path).convert("RGBA")
            ratio = max_width / im.width
            im = im.resize((max_width, int(im.height * ratio)), Image.LANCZOS)
            return ImageTk.PhotoImage(im)
    return None


class App:
    SW_W, SW_H = 54, 30

    def __init__(self, root: tk.Tk):
        self.root = root
        root.title("IPMICopy")
        root.geometry("360x360")
        root.minsize(320, 340)
        root.configure(bg=BG)

        tk.Frame(root, bg=ACCENT_BAR, height=4).pack(fill="x", side="top")

        content = tk.Frame(root, bg=BG)
        content.pack(fill="both", expand=True)
        content.grid_rowconfigure(0, weight=1)
        content.grid_rowconfigure(2, weight=1)
        content.grid_columnconfigure(0, weight=1)

        body = tk.Frame(content, bg=BG)
        body.grid(row=1, column=0)

        # logo
        self._logo_img = load_logo()
        if self._logo_img is not None:
            tk.Label(body, image=self._logo_img, bg=BG).pack(pady=(0, 18))
        else:
            tk.Label(body, text="IPMICopy", fg=BLUE, bg=BG,
                     font=("Sans", 20, "bold")).pack(pady=(0, 18))

        tk.Label(body, text="IPMICopy", fg=BLUE, bg=BG,
                 font=("Sans", 19, "bold")).pack()
        tk.Label(body, text="Paste clipboard vào console HTML5",
                 fg=SUBTEXT, bg=BG, font=("Sans", 10)).pack(pady=(2, 26))

        # hang trang thai: chu ben trai + cong tac ben phai
        status_row = tk.Frame(body, bg=BG, width=260, height=50)
        status_row.pack()
        status_row.grid_propagate(False)
        status_row.columnconfigure(0, weight=1)
        status_row.columnconfigure(1, weight=0)

        text_col = tk.Frame(status_row, bg=BG)
        text_col.grid(row=0, column=0, sticky="w")
        self.status_title = tk.Label(text_col, fg=TEXT_DARK, bg=BG, font=("Sans", 11, "bold"))
        self.status_title.pack(anchor="w")
        self.status_sub = tk.Label(text_col, fg=SUBTEXT, bg=BG, font=("Sans", 9))
        self.status_sub.pack(anchor="w")

        self.switch = tk.Label(status_row, bg=BG, cursor="hand2", bd=0)
        self.switch.grid(row=0, column=1, sticky="e")
        self.switch.bind("<Button-1>", self.toggle)

        tk.Label(body, text="Bật trước khi paste · Tắt khi xong",
                 fg=HINT, bg=BG, font=("Sans", 8)).pack(pady=(30, 0))

        self.on = read_state()
        self.draw_switch()
        self.draw_status()

    def toggle(self, _event=None):
        self.on = not self.on
        write_state(self.on)
        self.draw_switch()
        self.draw_status()

    def draw_switch(self):
        self._switch_img = render_switch(self.SW_W, self.SW_H, self.on, BLUE, TRACK_OFF)
        self.switch.config(image=self._switch_img)

    def draw_status(self):
        if self.on:
            self.status_title.config(text="Đã bật", fg=BLUE)
            self.status_sub.config(text="Sẵn sàng dùng")
        else:
            self.status_title.config(text="Đã tắt", fg=STATUS_RED)
            self.status_sub.config(text="Tạm dừng")


if __name__ == "__main__":
    import sys
    ensure_shortcut()
    if "--register-shortcut" in sys.argv[1:]:
        sys.exit(0)  # goi tu autostart luc dang nhap: chi gan phim tat, khong mo GUI
    root = tk.Tk()
    App(root)
    root.mainloop()
