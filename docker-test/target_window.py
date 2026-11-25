#!/usr/bin/env python3
"""Cua so gia lap o nhap cua console KVM: ghi moi thu duoc go vao ra file."""
import sys
import tkinter as tk

out = sys.argv[1]
root = tk.Tk()
root.title("ipmi-target")
root.geometry("600x300+50+50")
text = tk.Text(root)
text.pack(fill="both", expand=True)
text.focus_set()


def dump(_e=None):
    with open(out, "w", encoding="utf-8") as f:
        f.write(text.get("1.0", "end-1c"))


text.bind("<KeyRelease>", dump)
root.after(500, lambda: (root.focus_force(), text.focus_set()))
root.mainloop()
