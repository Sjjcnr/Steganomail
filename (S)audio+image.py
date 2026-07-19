from tkinter import *
from tkinter import messagebox
import subprocess
import sys

def image_steganography():
    # Call mainAPP.py for image steganography
    subprocess.run([sys.executable, "(S)mainAPP.py"])

def audio_steganography():
    # Call audiomain.py for audio steganography
    subprocess.run([sys.executable, "(S)audiomain.py"])

# Create the main window
root = Tk()
root.title("Symmetric Key Cryptography")
root.geometry('400x200')  # Adjusted geometry to accommodate the buttons

# Define button style
button_style = {'font': ('Helvetica', 12), 'height': 2, 'width': 20, 'bg': '#8BC34A', 'fg': 'white', 'bd': 2, 'relief': 'raised'}

# Set background color
root.configure(bg='#f0f0f0')

# Title label
title_label = Label(root, text="Symmetric Key Cryptography", font=("Helvetica", 14, "bold"), bg='#f0f0f0')
title_label.pack(pady=10)

# Image Steganography button
image_btn = Button(root, text="Image Steganography", command=image_steganography, **button_style)
image_btn.pack(pady=5)

# Audio Steganography button
audio_btn = Button(root, text="Audio Steganography", command=audio_steganography, **button_style)
audio_btn.pack(pady=5)

# Start the main loop
root.mainloop()
