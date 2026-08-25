import sys
import os

try:
    import steganomail_app
    steganomail_app.launch()
except Exception as e:
    # Fallback to legacy launcher if GUI initialization requires standard Tk
    import subprocess
    from tkinter import Tk, Button, Label, LEFT

    def symmetric_key_cryptography():
        subprocess.run([sys.executable, "(S)audio+image.py"])

    def asymmetric_key_cryptography():
        subprocess.run([sys.executable, "(A)audio+image.py"])

    root = Tk()
    root.title("Steganomail")
    root.geometry('500x300')
    root.configure(bg='#f0f0f0')

    button_style = {'font': ('Helvetica', 14), 'height': 2, 'width': 25, 'bg': '#3498db', 'fg': 'black', 'bd': 2}

    btn_symmetric = Button(root, text="Symmetric key cryptography", command=symmetric_key_cryptography, **button_style)
    btn_symmetric.pack(pady=10)

    btn_asymmetric = Button(root, text="Asymmetric key cryptography", command=asymmetric_key_cryptography, **button_style)
    btn_asymmetric.pack(pady=10)

    note_label = Label(root, text="Note: Ensure files are shared via a lossless medium (e.g., Gmail) to prevent data compression or loss, maintaining the integrity of the hidden data.",
                       wraplength=450, justify=LEFT, bg='#f0f0f0')
    note_label.pack(pady=10)

    root.mainloop()
