import tkinter as tk
from tkinter import messagebox, filedialog
import stego_helper

class DecryptionApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Symmetric Image Decryption App")
        self.password_visibility = tk.BooleanVar(value=False)

        self.setup_ui()

    def setup_ui(self):
        background_color = "#F0F0F0"
        foreground_color = "#333333"
        self.root.configure(bg=background_color)
        
        frame = tk.Frame(self.root, padx=10, pady=10, bg=background_color)
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        tk.Label(frame, text="Password:", bg=background_color, fg=foreground_color).grid(row=0, column=0, sticky=tk.W)
        self.password_entry = tk.Entry(frame, show="*", width=37)
        self.password_entry.grid(row=0, column=1)

        self.toggle_password_button = tk.Button(frame, text="Show", command=self.toggle_password_visibility)
        self.toggle_password_button.grid(row=0, column=2)
        self.toggle_password_button.configure(bg="#8BC34A", fg="white")

        tk.Button(frame, text="Decrypt and Show Data (AES-GCM)", command=self.decrypt_and_show_data, bg="#2980B9", fg="white").grid(row=1, column=0, columnspan=3, pady=10)

        tk.Label(frame, text="Decrypted Data:", bg=background_color, fg=foreground_color).grid(row=2, column=0, sticky=tk.W)
        self.decrypted_data_text = tk.Text(frame, wrap=tk.WORD, width=60, height=10)
        self.decrypted_data_text.grid(row=3, column=0, columnspan=3)

    def toggle_password_visibility(self):
        if self.password_visibility.get():
            self.password_entry.config(show="*")
            self.toggle_password_button.config(text="Show")
        else:
            self.password_entry.config(show="")
            self.toggle_password_button.config(text="Hide")
        self.password_visibility.set(not self.password_visibility.get())

    def decrypt_and_show_data(self):
        password = self.password_entry.get()

        try:
            if not password:
                messagebox.showerror("Error", "Please enter the password first.")
                return

            stego_image_path = filedialog.askopenfilename(title="Select the steganographic image", filetypes=[("Image files", "*.png"), ("All files", "*.*")])

            if stego_image_path:
                # 1. Reveal from image
                payload_bytes = stego_helper.reveal_symmetric_from_image(stego_image_path, password)
                # 2. Decrypt with AES-GCM
                decrypted_bytes = stego_helper.decrypt_gcm(payload_bytes, password)

                self.decrypted_data_text.delete(1.0, tk.END)
                self.decrypted_data_text.insert(tk.END, decrypted_bytes.decode())

        except ValueError as e:
            if str(e) == "INVALID_STEGO_STRUCTURE":
                messagebox.showerror("No Hidden Data", "No hidden message was found in the selected file.\n\nPlease make sure you have selected a valid stego-file containing hidden data.")
            else:
                messagebox.showerror("Error", f"Error during decryption: {e}")
        except FileNotFoundError:
            messagebox.showerror("File Not Found", "Could not find the selected image file.")
        except PermissionError:
            messagebox.showerror("Access Denied", "Permission denied: Could not read the selected file. Make sure it is not open or locked by another program.")
        except Exception as e:
            # Check for InvalidTag or other decryption errors
            if "invalidtag" in str(type(e)).lower() or "invalid tag" in str(e).lower():
                messagebox.showerror("Decryption Failed", "Decryption failed!\n\nPossible causes:\n1. The password you entered is incorrect.\n2. The hidden data has been tampered with or corrupted.")
            elif "unidentifiedimageerror" in str(type(e)).lower() or "cannot identify image" in str(e).lower():
                messagebox.showerror("Unsupported Image", "The selected file could not be read as a valid image. Please ensure it is a valid PNG, BMP, or TIFF file.")
            else:
                messagebox.showerror("Error", f"An unexpected error occurred during decryption: {e}")

if __name__ == "__main__":
    root = tk.Tk()
    app = DecryptionApp(root)
    root.mainloop()
