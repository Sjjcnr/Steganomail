import tkinter as tk
from tkinter import ttk
import subprocess
import sys

class MainApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Symmetric Audio Steganography(.wav)")

        # Set the style for the ttk buttons
        self.style = ttk.Style()
        self.style.configure('TButton', font=('Helvetica', 12), padding=10, background='#2196F3', foreground='black')

        self.setup_ui()

    def setup_ui(self):
        frame = tk.Frame(self.root, padx=10, pady=10, bg='#EAEAEA')  # Set background color
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        # Modify the commands for the buttons to specifically call audioencryption.py and audiodecryption.py
        encode_button = ttk.Button(frame, text="ENCODE", command=self.call_audio_encrypt)
        encode_button.grid(row=0, column=0, padx=10, pady=10, sticky='nsew')

        decode_button = ttk.Button(frame, text="DECODE", command=self.call_audio_decrypt)
        decode_button.grid(row=0, column=1, padx=10, pady=10, sticky='nsew')

        # Add weight to rows and columns to make buttons expandable
        frame.columnconfigure(0, weight=1)
        frame.columnconfigure(1, weight=1)
        frame.rowconfigure(0, weight=1)

    def call_audio_encrypt(self):
        # Use subprocess to call audioencryption.py
        subprocess.run([sys.executable, "(S)audioencryption.py"])

    def call_audio_decrypt(self):
        # Use subprocess to call audiodecryption.py
        subprocess.run([sys.executable, "(S)audiodecryption.py"])

if __name__ == "__main__":
    root = tk.Tk()
    app = MainApp(root)
    root.mainloop()
