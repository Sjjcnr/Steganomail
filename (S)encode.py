import tkinter as tk
from tkinter import messagebox, filedialog
import base64
import secrets
import string
import stego_helper

class EncryptionApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Symmetric Image Encryption App")
        self.password_visibility = tk.BooleanVar(value=False)
        self.stego_image_path = None
        self.setup_ui()

    def setup_ui(self):
        background_color = "#F0F0F0"
        foreground_color = "#333333"
        accent_color = "#4CAF50"
        button_color = "#2196F3"
        hide_button_color = "#FF9800"

        self.root.configure(bg=background_color)

        frame = tk.Frame(self.root, padx=10, pady=10, bg=background_color)
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        tk.Label(frame, text="Input Data:", bg=background_color, fg=foreground_color).grid(row=0, column=0, sticky=tk.W)
        self.input_data_entry = tk.Entry(frame, width=40)
        self.input_data_entry.grid(row=0, column=1, columnspan=3)

        tk.Label(frame, text="Password:", bg=background_color, fg=foreground_color).grid(row=1, column=0, sticky=tk.W)
        self.password_entry = tk.Entry(frame, show="*", width=37)
        self.password_entry.grid(row=1, column=1, sticky='w')

        self.generate_password_button = tk.Button(frame, text="Generate", command=self.generate_strong_password, bg=accent_color, fg="white")
        self.generate_password_button.grid(row=1, column=2)

        self.toggle_password_button = tk.Button(frame, text="Show", command=lambda: self.toggle_password_visibility(self.password_entry, self.toggle_password_button))
        self.toggle_password_button.grid(row=1, column=3)

        tk.Label(frame, text="Re-enter Password:", bg=background_color, fg=foreground_color).grid(row=2, column=0, sticky=tk.W)
        self.reenter_password_entry = tk.Entry(frame, show="*", width=37)
        self.reenter_password_entry.grid(row=2, column=1, sticky='w')

        self.toggle_reenter_password_button = tk.Button(frame, text="Show", command=lambda: self.toggle_password_visibility(self.reenter_password_entry, self.toggle_reenter_password_button))
        self.toggle_reenter_password_button.grid(row=2, column=3)

        tk.Button(frame, text="Encrypt Data (AES-GCM)", command=self.encrypt_data, bg=button_color, fg="white").grid(row=3, column=0, columnspan=4, pady=5)

        tk.Label(frame, text="Encrypted Data:", bg=background_color, fg=foreground_color).grid(row=4, column=0, sticky=tk.W)
        self.encrypted_data_text = tk.Text(frame, wrap=tk.WORD, width=40, height=5)
        self.encrypted_data_text.grid(row=4, column=1, columnspan=3)

        tk.Button(frame, text="Hide in image (Random LSB)", command=self.hide_data, bg=hide_button_color, fg="white").grid(row=6, column=0, columnspan=4, pady=5)


    def generate_strong_password(self):
        password_length = 12
        characters = string.ascii_letters + string.digits + string.punctuation
        password = ''.join(secrets.choice(characters) for i in range(password_length))
        self.password_entry.delete(0, tk.END)
        self.password_entry.insert(0, password)
        self.reenter_password_entry.delete(0, tk.END)
        self.reenter_password_entry.insert(0, password)

    def toggle_password_visibility(self, entry_widget, toggle_button):
        if entry_widget.cget('show') == '':
            entry_widget.config(show='*')
            toggle_button.config(text='Show')
        else:
            entry_widget.config(show='')
            toggle_button.config(text='Hide')

    def encrypt_data(self):
        input_data = self.input_data_entry.get()
        password = self.password_entry.get()
        reentered_password = self.reenter_password_entry.get()

        if password != reentered_password:
            messagebox.showerror("Error", "Passwords do not match.")
            return

        if not input_data or not password:
            messagebox.showerror("Error", "Please enter both data and a password.")
            return

        try:
            # GCM encryption
            encrypted_payload = stego_helper.encrypt_gcm(input_data.encode(), password)
            encoded_data = base64.b64encode(encrypted_payload).decode()
            self.encrypted_data_text.delete(1.0, tk.END)
            self.encrypted_data_text.insert(tk.END, encoded_data)
        except Exception as e:
            messagebox.showerror("Error", f"Error during encryption: {e}")

    def hide_data(self):
        encoded_data = self.encrypted_data_text.get("1.0", "end-1c")
        password = self.password_entry.get()
        if not encoded_data.strip() or not password.strip():
            messagebox.showerror("Error", "Please encrypt data first")
            return
        image_path = filedialog.askopenfilename(title="Select an image file", filetypes=[("Image files", "*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.tiff;*.tif;*.webp"),("All files", "*.*")])
        if not image_path:
            return
        stego_image_path = filedialog.asksaveasfilename(defaultextension=".png", filetypes=[("PNG files", "*.png"), ("All files", "*.*")])
        if not stego_image_path:
            return
        try:
            payload_bytes = base64.b64decode(encoded_data)
            stego_helper.hide_symmetric_in_image(image_path, payload_bytes, stego_image_path, password)
            self.stego_image_path = stego_image_path
            messagebox.showinfo("Success", "Encrypted data hidden in the image successfully.")
        except ValueError as e:
            err_str = str(e)
            if err_str.startswith("CAPACITY_ERROR:"):
                parts = err_str.split(":")
                needed = parts[1].split("=")[1]
                available = parts[2].split("=")[1]
                messagebox.showerror("Capacity Error", f"The selected image file is too small to hide your encrypted message.\n\nRequired space: {needed} bytes\nAvailable space: {available} bytes\n\nPlease select a larger image file, or reduce the size of your input data.")
            else:
                messagebox.showerror("Error", f"Error during steganography: {e}")
        except FileNotFoundError:
            messagebox.showerror("File Not Found", "Could not find the selected image file.")
        except PermissionError:
            messagebox.showerror("Access Denied", "Permission denied: Could not read or write to the selected files. Make sure they are not open in another program.")
        except Exception as e:
            if "unidentifiedimageerror" in str(type(e)).lower() or "cannot identify image" in str(e).lower():
                messagebox.showerror("Unsupported Image", "The selected file could not be read as a valid image. Please ensure it is a valid PNG, BMP, or TIFF file.")
            else:
                messagebox.showerror("Error", f"An unexpected error occurred during steganography: {e}")


if __name__ == "__main__":
    root = tk.Tk()
    app = EncryptionApp(root)
    root.mainloop()
