import tkinter as tk
from tkinter import ttk
import subprocess
import sys

class MainApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Symmetric Image Steganography")

        # Set the style for the ttk buttons
        self.style = ttk.Style()
        self.style.configure('TButton', font=('Helvetica', 12), padding=10)

        self.setup_ui()

    def setup_ui(self):
        frame = tk.Frame(self.root, padx=10, pady=10, bg='#F0F0F0')  # Set background color
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        # Modify the commands for the buttons to use subprocess to call encode.py and decode.py
        encode_button = ttk.Button(frame, text="ENCODE", command=self.call_encode, style='Custom.TButton')
        encode_button.grid(row=0, column=0, padx=10, pady=10, sticky='nsew')

        decode_button = ttk.Button(frame, text="DECODE", command=self.call_decode, style='Custom.TButton')
        decode_button.grid(row=0, column=1, padx=10, pady=10, sticky='nsew')

        # Add weight to rows and columns to make buttons expandable
        frame.columnconfigure(0, weight=1)
        frame.columnconfigure(1, weight=1)
        frame.rowconfigure(0, weight=1)

        # Set custom style for buttons with black text color
        self.style.configure('Custom.TButton', background='#2196F3', foreground='black')

    def call_encode(self):
        # Use subprocess to call encode.py
        subprocess.run([sys.executable, "(S)encode.py"])

    def call_decode(self):
        # Use subprocess to call decode.py
        subprocess.run([sys.executable, "(S)decode.py"])

if __name__ == "__main__":
    root = tk.Tk()
    app = MainApp(root)
    root.mainloop()
