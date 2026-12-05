"""A local NASM source editor for flat binaries and GlyphJet OS apps."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

TEMPLATE = """bits 32
org 0x40000000
db 'FEX1'
dd start - $$

start:
    mov esi, message
.next:
    lodsb
    test al, al
    jz .exit
    movzx ebx, al
    mov eax, 3
    int 0x80
    jmp .next
.exit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

message db 'Hello from NASM Workbench!', 10, 0
"""


def assemble(nasm, source, output, check_fex):
    """Write the requested output only after a successful build."""
    source = source.resolve()
    output = output.resolve()
    if source == output:
        raise ValueError("Choose an output file different from your source file.")
    with tempfile.TemporaryDirectory(dir=output.parent) as temporary:
        binary = Path(temporary) / "program.bin"
        result = subprocess.run(
            [nasm, "-f", "bin", "-o", str(binary), source.name],
            cwd=source.parent, capture_output=True, text=True,
            errors="replace", timeout=15, check=False,
        )
        diagnostics = result.stdout + result.stderr
        if result.returncode:
            raise ValueError(diagnostics.strip() or "NASM failed.")
        if check_fex:
            data = binary.read_bytes()
            entry = int.from_bytes(data[4:8], "little")
            if not (9 <= len(data) <= 4096 and data[:4] == b"FEX1"
                    and 8 <= entry < len(data)):
                raise ValueError("Invalid FEX1 output. Check the header, entry offset, and 4096-byte limit.")
        os.replace(binary, output)
    return diagnostics


class Workbench:
    def __init__(self, window):
        self.window = window
        self.path = None
        self.nasm = shutil.which("nasm")
        if not self.nasm:
            self.nasm = next((str(p) for p in map(Path, (
                "/opt/homebrew/bin/nasm", "/usr/local/bin/nasm"
            )) if p.is_file() and os.access(p, os.X_OK)), None)

        window.title("NASM Workbench")
        window.geometry("880x650")
        window.minsize(630, 440)
        window.protocol("WM_DELETE_WINDOW", self.close)
        bar = ttk.Frame(window, padding=8)
        bar.pack(fill="x")
        for label, action in (("New", self.new), ("Open", self.open),
                              ("Save", self.save), ("Save As", self.save_as),
                              ("Assemble", self.build), ("Choose NASM", self.choose_nasm)):
            ttk.Button(bar, text=label, command=action).pack(side="left", padx=2)

        self.target = tk.StringVar(value="GlyphJet OS FEX1")
        ttk.Combobox(bar, textvariable=self.target, state="readonly",
                     values=("GlyphJet OS FEX1", "Raw binary"), width=14).pack(side="right")
        panes = ttk.Panedwindow(window, orient="vertical")
        panes.pack(expand=True, fill="both", padx=10, pady=(0, 10))
        editor_frame = ttk.Frame(panes)
        self.editor = tk.Text(editor_frame, wrap="none", undo=True, font="TkFixedFont")
        scroll_y = ttk.Scrollbar(editor_frame, orient="vertical", command=self.editor.yview)
        scroll_x = ttk.Scrollbar(editor_frame, orient="horizontal", command=self.editor.xview)
        self.editor.configure(yscrollcommand=scroll_y.set, xscrollcommand=scroll_x.set)
        editor_frame.rowconfigure(0, weight=1)
        editor_frame.columnconfigure(0, weight=1)
        self.editor.grid(row=0, column=0, sticky="nsew")
        scroll_y.grid(row=0, column=1, sticky="ns")
        scroll_x.grid(row=1, column=0, sticky="ew")
        panes.add(editor_frame, weight=5)

        output_frame = ttk.Frame(panes)
        ttk.Label(output_frame, text="Build output").pack(anchor="w")
        self.output = tk.Text(output_frame, height=7, wrap="word",
                              font="TkFixedFont", state="disabled")
        log_scroll = ttk.Scrollbar(output_frame, command=self.output.yview)
        self.output.configure(yscrollcommand=log_scroll.set)
        log_scroll.pack(side="right", fill="y")
        self.output.pack(expand=True, fill="both")
        panes.add(output_frame, weight=1)

        modifier = "Command" if window.tk.call("tk", "windowingsystem") == "aqua" else "Control"
        for key, action in (("n", self.new), ("o", self.open), ("s", self.save), ("b", self.build)):
            window.bind(f"<{modifier}-{key}>", lambda event, callback=action: self.shortcut(callback))
        self.load(TEMPLATE)
        self.log(f"NASM: {self.nasm}" if self.nasm else "Install NASM or use Choose NASM to locate it.")

    @staticmethod
    def shortcut(action):
        action()
        return "break"

    def log(self, text):
        self.output.configure(state="normal")
        self.output.delete("1.0", "end")
        self.output.insert("1.0", text)
        self.output.configure(state="disabled")

    def load(self, source):
        self.editor.delete("1.0", "end")
        self.editor.insert("1.0", source)
        self.editor.edit_reset()
        self.editor.edit_modified(False)
        self.window.title(f"{self.path.name if self.path else 'Untitled'} — NASM Workbench")
        self.editor.focus_set()

    def confirm_changes(self):
        if not self.editor.edit_modified():
            return True
        answer = messagebox.askyesnocancel("Unsaved changes", "Save the changes to this source file?")
        return answer is False or (answer is True and self.save())

    def new(self):
        if self.confirm_changes():
            self.path = None
            self.load(TEMPLATE if self.target.get() == "GlyphJet OS FEX1" else "bits 32\n")

    def open(self):
        if not self.confirm_changes():
            return
        name = filedialog.askopenfilename(filetypes=[("Assembly", "*.asm"), ("All files", "*")])
        if name:
            try:
                path = Path(name)
                source = path.read_text(encoding="utf-8")
            except (OSError, UnicodeError) as error:
                messagebox.showerror("Open source", str(error))
                return
            self.path = path
            self.load(source)

    def write_source(self, path):
        try:
            path.write_text(self.editor.get("1.0", "end-1c"), encoding="utf-8")
        except OSError as error:
            messagebox.showerror("Save source", str(error))
            return False
        self.path = path
        self.editor.edit_modified(False)
        self.window.title(f"{path.name} — NASM Workbench")
        return True

    def save(self):
        return self.write_source(self.path) if self.path else self.save_as()

    def save_as(self):
        name = filedialog.asksaveasfilename(defaultextension=".asm", filetypes=[("Assembly", "*.asm")])
        return bool(name) and self.write_source(Path(name))

    def choose_nasm(self):
        name = filedialog.askopenfilename(title="Locate the NASM executable")
        if name:
            if os.access(name, os.X_OK) and Path(name).is_file():
                self.nasm = name
                self.log(f"NASM: {name}")
            else:
                self.log("Choose an executable NASM file.")

    def build(self):
        if not self.nasm:
            self.log("Install NASM or use Choose NASM to locate it.")
            return
        if (not self.path or self.editor.edit_modified()) and not self.save():
            return
        fex = self.target.get() == "GlyphJet OS FEX1"
        suffix = ".FEX" if fex else ".bin"
        name = filedialog.asksaveasfilename(title="Save assembled program", defaultextension=suffix,
                                           initialdir=self.path.parent,
                                           initialfile=self.path.with_suffix(suffix).name)
        if name:
            try:
                diagnostics = assemble(self.nasm, self.path, Path(name), fex)
                self.log(f"Built {name}\n{diagnostics}")
            except (OSError, subprocess.SubprocessError, ValueError) as error:
                self.log(str(error))

    def close(self):
        if self.confirm_changes():
            self.window.destroy()


if __name__ == "__main__":
    root = tk.Tk()
    Workbench(root)
    root.mainloop()
