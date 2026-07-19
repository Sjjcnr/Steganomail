from tkinter import *
from tkinter import messagebox, simpledialog
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.backends import default_backend
import subprocess
import sys

# Define key_counter at the top level so its value persists across function calls
key_counter = 0

def image_steganography():
    # Call mainAPP.py for image steganography
    subprocess.run([sys.executable, "(A)mainAPP.py"])

def audio_steganography():
    # Call audiomain.py for audio steganography
    subprocess.run([sys.executable, "(A)audiomain.py"])

def generate_keys():
    global key_counter  # Use the global keyword to modify the global variable
    key_counter += 1  # Increment the counter for each key pair generation
    
    key_base_name = f"key_pair_{key_counter}"  # Base name for the keys
    private_key_filename = f"{key_base_name}_private.pem"
    public_key_filename = f"{key_base_name}_public.pem"

    # Generate the keys
    private_key = rsa.generate_private_key(
        public_exponent=65537, key_size=2048, backend=default_backend())
    public_key = private_key.public_key()

    # Prompt for passphrase
    passphrase = simpledialog.askstring("Private Key Protection", "Enter a passphrase to protect the private key:\n(leave empty for no encryption)", show="*")

    if passphrase:
        encryption_algorithm = serialization.BestAvailableEncryption(passphrase.encode())
    else:
        encryption_algorithm = serialization.NoEncryption()

    # Serialize and save the private key
    pem_private = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=encryption_algorithm)
    
    with open(private_key_filename, "wb") as f:
        f.write(pem_private)

    # Serialize and save the public key
    pem_public = public_key.public_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PublicFormat.SubjectPublicKeyInfo)
    with open(public_key_filename, "wb") as f:
        f.write(pem_public)

    msg = f"RSA public and private keys have been generated and saved as '{public_key_filename}' and '{private_key_filename}'."
    if passphrase:
        msg += "\n\nThe private key is protected by your passphrase."
    else:
        msg += "\n\nWARNING: The private key is not encrypted."
    
    messagebox.showinfo("Keys Generated", msg)

# Create the main window
root = Tk()
root.title("Asymmetric Key Cryptography")
root.geometry('400x300')  # Adjusted geometry to accommodate the new button

# Define the style for the buttons
button_style = {'font': ('Helvetica', 14), 'height': 2, 'width': 20, 'bg': '#8BC34A', 'fg': 'white', 'bd': 2, 'relief': 'raised'}

# Set background color
root.configure(bg='#f0f0f0')

# Title label
title_label = Label(root, text="Asymmetric Key Cryptography", font=("Helvetica", 18, "bold"), bg='#f0f0f0')
title_label.pack(pady=10)

# Image Steganography button
image_btn = Button(root, text="Image Steganography", command=image_steganography, **button_style)
image_btn.pack(pady=10)

# Audio Steganography button
audio_btn = Button(root, text="Audio Steganography", command=audio_steganography, **button_style)
audio_btn.pack(pady=10)

# Generate Keys button
generate_keys_btn = Button(root, text="Generate Keys", command=generate_keys, **button_style)
generate_keys_btn.pack(pady=10)

# Start the main loop
root.mainloop()
