import tkinter as tk
from tkinter import messagebox, filedialog, simpledialog
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
import base64
import stego_helper

class AsymmetricDecryptionApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Asymmetric Image Decryption App")
        self.private_key = None
        self.private_key_path = None
        self.passphrase = None
        self.setup_ui()

    def setup_ui(self):
        background_color = "#f0f0f0"
        foreground_color = "#333"
        self.root.configure(bg=background_color)
        
        frame = tk.Frame(self.root, padx=10, pady=10, bg=background_color)
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        tk.Label(frame, text="Private Key File:", bg=background_color, fg=foreground_color).grid(row=0, column=0, sticky=tk.W)
        self.private_key_entry = tk.Entry(frame, width=37)
        self.private_key_entry.grid(row=0, column=1, columnspan=2)

        self.load_private_key_button = tk.Button(frame, text="Load", command=self.load_private_key, bg="#8BC34A", fg="white")
        self.load_private_key_button.grid(row=0, column=3)

        tk.Button(frame, text="Decrypt and Show Data (Hybrid RSA-GCM)", command=self.decrypt_and_show_data, bg="#2980B9", fg="white").grid(row=1, column=0, columnspan=4, pady=10)

        tk.Label(frame, text="Decrypted Data:", bg=background_color, fg=foreground_color).grid(row=2, column=0, sticky=tk.W)
        self.decrypted_data_text = tk.Text(frame, wrap=tk.WORD, width=60, height=10)
        self.decrypted_data_text.grid(row=3, column=0, columnspan=4)

    def load_private_key(self):
        private_key_path = filedialog.askopenfilename(title="Select the Private Key File", filetypes=[("PEM files", "*.pem")])
        if private_key_path:
            self.passphrase = simpledialog.askstring("Private Key Protection", "Enter passphrase for this private key:\n(leave empty if unencrypted)", show="*")
            password_bytes = self.passphrase.encode() if self.passphrase else None
            try:
                with open(private_key_path, 'rb') as key_file:
                    content = key_file.read()
                
                # Check for public key loaded into private key slot
                if b"PUBLIC KEY" in content and b"PRIVATE KEY" not in content:
                    raise ValueError("PUBLIC_KEY_LOADED")
                
                is_encrypted = b"ENCRYPTED PRIVATE KEY" in content
                if is_encrypted and not password_bytes:
                    raise ValueError("PASSPHRASE_REQUIRED")
                
                self.private_key = serialization.load_pem_private_key(
                    content, password=password_bytes, backend=default_backend()
                )
                self.private_key_path = private_key_path
                self.private_key_entry.delete(0, tk.END)
                self.private_key_entry.insert(0, private_key_path)
            except ValueError as e:
                if str(e) == "PUBLIC_KEY_LOADED":
                    messagebox.showerror("Invalid Key", "You selected a PUBLIC key file, but a PRIVATE key file (.pem) is required to decrypt data.")
                elif str(e) == "PASSPHRASE_REQUIRED":
                    messagebox.showerror("Passphrase Required", "This private key is encrypted. You must enter the correct passphrase to unlock it.")
                elif "bad decrypt" in str(e).lower() or "incorrect password" in str(e).lower() or "wrong password" in str(e).lower():
                    messagebox.showerror("Incorrect Passphrase", "The private key file is correct, but the passphrase you entered is incorrect. Please try again.")
                else:
                    messagebox.showerror("Invalid Key File", "The selected file is not a valid PEM-formatted private key.")
            except TypeError:
                if not is_encrypted and password_bytes:
                    messagebox.showerror("Passphrase Error", "You entered a passphrase, but this private key is not encrypted. Please leave the passphrase field blank.")
                else:
                    messagebox.showerror("Invalid Key", "Key parsing error. Ensure the passphrase matches the key's encryption state.")
            except FileNotFoundError:
                messagebox.showerror("File Not Found", "Could not find the selected private key file.")
            except PermissionError:
                messagebox.showerror("Access Denied", "Permission denied: Could not read the selected private key file.")
            except Exception as e:
                messagebox.showerror("Error", f"Failed to load private key: {e}")

    def decrypt_and_show_data(self):
        if not self.private_key:
            messagebox.showerror("Error", "Please load a private key file before decrypting.")
            return

        image_path = filedialog.askopenfilename(title="Select the stego image file", filetypes=[("Image files", "*.png"), ("All files", "*.*")])
        if not image_path:
            return

        try:
            # 1. Reveal RSA key and metadata info from stego image
            rsa_encrypted_key, (flat_pixels, aes_payload_len) = stego_helper.reveal_asymmetric_from_image(image_path)
            
            # 2. Decrypt the session key using RSA private key
            session_key = self.private_key.decrypt(
                rsa_encrypted_key,
                padding.OAEP(
                    mgf=padding.MGF1(algorithm=hashes.SHA256()),
                    algorithm=hashes.SHA256(),
                    label=None
                )
            )
            
            # 3. Extract the AES payload from the shuffled pixels using the session key
            aes_payload = stego_helper.extract_asymmetric_payload_image(flat_pixels, aes_payload_len, session_key)
            
            # 4. Decrypt the AES payload using AES-GCM
            if len(aes_payload) < 12:
                raise ValueError("AES payload too short.")
            nonce = aes_payload[:12]
            ciphertext_with_tag = aes_payload[12:]
            
            aesgcm = AESGCM(session_key)
            decrypted_bytes = aesgcm.decrypt(nonce, ciphertext_with_tag, None)
            
            self.decrypted_data_text.delete(1.0, tk.END)
            self.decrypted_data_text.insert(tk.END, decrypted_bytes.decode())
        except ValueError as e:
            if str(e) == "STEGO_MEDIA_TOO_SMALL":
                messagebox.showerror("No Hidden Data", "The selected image is too small to contain asymmetric stego data.")
            elif str(e) == "INVALID_STEGO_STRUCTURE":
                messagebox.showerror("No Hidden Data", "No hidden message was found in the selected file.\n\nPlease make sure you have selected a valid stego-file containing hidden data.")
            elif "decryption failed" in str(e).lower():
                messagebox.showerror("Decryption Failed", "Decryption failed!\n\nThe selected private key does not match the public key that was used to encrypt this file.")
            else:
                messagebox.showerror("Error", f"Error during decryption: {e}")
        except FileNotFoundError:
            messagebox.showerror("File Not Found", "Could not find the selected image file.")
        except PermissionError:
            messagebox.showerror("Access Denied", "Permission denied: Could not read the selected image file.")
        except Exception as e:
            if "invalidtag" in str(type(e)).lower() or "invalid tag" in str(e).lower():
                messagebox.showerror("Decryption Failed", "Decryption failed!\n\nPossible causes:\n1. The hidden data has been tampered with or corrupted.\n2. The private key used does not match the file's encryption key.")
            elif "unidentifiedimageerror" in str(type(e)).lower() or "cannot identify image" in str(e).lower():
                messagebox.showerror("Unsupported Image", "The selected file could not be read as a valid image. Please ensure it is a valid PNG, BMP, or TIFF file.")
            else:
                messagebox.showerror("Error", f"An unexpected error occurred during decryption: {e}")

if __name__ == "__main__":
    root = tk.Tk()
    app = AsymmetricDecryptionApp(root)
    root.mainloop()
