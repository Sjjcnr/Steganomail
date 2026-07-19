import tkinter as tk
from tkinter import messagebox, filedialog
import base64
import stego_helper

class AsymmetricEncryptionApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Asymmetric Image Encryption App")
        self.public_key_path = None
        self.session_key = None
        self.rsa_encrypted_key = None
        self.aes_payload = None
        self.stego_image_path = None
        self.setup_ui()

    def setup_ui(self):
        background_color = "#f0f0f0"
        foreground_color = "#333"
        button_color = "#2980B9"
        accent_color = "#8BC34A"
        hide_button_color = "#FFC107"

        self.root.configure(bg=background_color)
        
        frame = tk.Frame(self.root, padx=10, pady=10, bg=background_color)
        frame.pack(fill="both", expand=True)

        tk.Label(frame, text="Input Data:", bg=background_color, fg=foreground_color).grid(row=0, column=0, sticky=tk.W, pady=(10, 5))
        self.input_data_entry = tk.Entry(frame, width=40)
        self.input_data_entry.grid(row=0, column=1, columnspan=3, pady=(10, 5), padx=(0, 5))

        tk.Label(frame, text="Public Key File:", bg=background_color, fg=foreground_color).grid(row=1, column=0, sticky=tk.W)
        self.public_key_entry = tk.Entry(frame, width=37)
        self.public_key_entry.grid(row=1, column=1, sticky='w')
        self.load_public_key_button = tk.Button(frame, text="Load", command=self.load_public_key, bg=accent_color, fg="white")
        self.load_public_key_button.grid(row=1, column=2)

        tk.Button(frame, text="Encrypt Data (Hybrid RSA-GCM)", command=self.encrypt_data, bg=button_color, fg="white").grid(row=2, column=0, columnspan=4, pady=5)

        tk.Label(frame, text="Encrypted Data:", bg=background_color, fg=foreground_color).grid(row=3, column=0, sticky=tk.W)
        self.encrypted_data_text = tk.Text(frame, wrap=tk.WORD, width=40, height=5)
        self.encrypted_data_text.grid(row=3, column=1, columnspan=3)

        tk.Button(frame, text="Hide in image (Random LSB)", command=self.hide_data, bg=hide_button_color, fg="white").grid(row=5, column=0, columnspan=4, pady=5)


    def load_public_key(self):
        public_key_path = filedialog.askopenfilename(title="Select the Public Key File", filetypes=[("PEM files", "*.pem")])
        if public_key_path:
            self.public_key_path = public_key_path
            self.public_key_entry.delete(0, tk.END)
            self.public_key_entry.insert(0, public_key_path)
            
    def encrypt_data(self):
        input_data = self.input_data_entry.get()
        if not input_data or not self.public_key_path:
            messagebox.showerror("Error", "Please enter data and load a public key first")
            return

        try:
            with open(self.public_key_path, 'rb') as key_file:
                public_key_pem = key_file.read()
                
            # Validate public key format
            stego_helper.validate_public_key_pem(public_key_pem)
                
            rsa_encrypted_key, aes_payload, session_key = stego_helper.encrypt_hybrid(input_data.encode(), public_key_pem)
            
            # Cache results for hiding
            self.rsa_encrypted_key = rsa_encrypted_key
            self.aes_payload = aes_payload
            self.session_key = session_key
            
            # Combined payload for display
            combined_payload = rsa_encrypted_key + aes_payload
            encoded_data = base64.b64encode(combined_payload).decode()
            
            self.encrypted_data_text.delete(1.0, tk.END)
            self.encrypted_data_text.insert(tk.END, encoded_data)
        except ValueError as e:
            if str(e) == "PRIVATE_KEY_IN_PUBLIC_SLOT":
                messagebox.showerror("Invalid Key", "You selected a PRIVATE key file, but a PUBLIC key file (.pem) is required to encrypt data.")
            elif str(e) == "INVALID_PUBLIC_KEY":
                messagebox.showerror("Invalid Key File", "The selected file is not a valid PEM public key.")
            else:
                messagebox.showerror("Error", f"Error during encryption: {e}")
        except FileNotFoundError:
            messagebox.showerror("File Not Found", "Could not find the public key file.")
        except PermissionError:
            messagebox.showerror("Access Denied", "Permission denied: Could not read the public key file.")
        except Exception as e:
            messagebox.showerror("Error", f"An unexpected error occurred during encryption: {e}")

    def hide_data(self):
        encoded_data = self.encrypted_data_text.get("1.0", "end-1c")
        if not encoded_data or self.rsa_encrypted_key is None or self.aes_payload is None or self.session_key is None:
            messagebox.showerror("Error", "Please encrypt data first")
            return
        image_path = filedialog.askopenfilename(title="Select an image file", filetypes=[("Image files", "*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.tiff;*.tif;*.webp;*.heic"),("All files", "*.*")])
        if image_path:
            stego_image_path = filedialog.asksaveasfilename(defaultextension=".png", filetypes=[("PNG files", "*.png"), ("All files", "*.*")])
            if stego_image_path:
                try:
                    stego_helper.hide_asymmetric_in_image(image_path, self.rsa_encrypted_key, self.aes_payload, stego_image_path, self.session_key)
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
    app = AsymmetricEncryptionApp(root)
    root.mainloop()
