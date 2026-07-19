import tkinter as tk
from tkinter import messagebox, filedialog
import base64
import stego_helper

class AsymmetricAudioEncryptionApp:
    def __init__(self, root):
        self.root = root
        self.root.title("Asymmetric Audio Encryption App(.wav)")
        self.public_key_path = None
        self.session_key = None
        self.rsa_encrypted_key = None
        self.aes_payload = None
        self.stego_audio_path = None

        self.setup_ui()

    def setup_ui(self):
        background_color = "#ffffff"
        self.root.configure(bg=background_color)
        
        frame = tk.Frame(self.root, padx=10, pady=10, bg=background_color)
        frame.pack(padx=10, pady=10, fill="both", expand="yes")

        tk.Label(frame, text="Input Data:", bg=background_color).grid(row=0, column=0, sticky=tk.W)
        self.input_data_entry = tk.Entry(frame, width=40)
        self.input_data_entry.grid(row=0, column=1, columnspan=3)

        tk.Label(frame, text="Public Key File:", bg=background_color).grid(row=1, column=0, sticky=tk.W)
        self.public_key_entry = tk.Entry(frame, width=37)
        self.public_key_entry.grid(row=1, column=1, sticky='w')
        self.load_public_key_button = tk.Button(frame, text="Load", command=self.load_public_key, bg="#4CAF50", fg="white")
        self.load_public_key_button.grid(row=1, column=2)

        tk.Button(frame, text="Encrypt Data (Hybrid RSA-GCM)", command=self.encrypt_data, bg="#2196F3", fg="white").grid(row=2, column=0, columnspan=4, pady=(10, 5))

        tk.Label(frame, text="Encrypted Data:", bg=background_color).grid(row=3, column=0, sticky=tk.W)
        self.encrypted_data_text = tk.Text(frame, wrap=tk.WORD, width=40, height=5)
        self.encrypted_data_text.grid(row=3, column=1, columnspan=3)

        tk.Button(frame, text="Hide in Audio (Random LSB)", command=self.hide_data_in_audio, bg="#FFC107", fg="white").grid(row=5, column=0, columnspan=4, pady=(10, 5))


    def load_public_key(self):
        public_key_path = filedialog.askopenfilename(title="Select the Public Key File", filetypes=[("PEM files", "*.pem")])
        if public_key_path:
            self.public_key_path = public_key_path
            self.public_key_entry.delete(0, tk.END)
            self.public_key_entry.insert(0, public_key_path)

    def encrypt_data(self):
        input_data = self.input_data_entry.get()
        if not input_data or not self.public_key_path:
            messagebox.showerror("Error", "Please enter data and load a public key.")
            return

        try:
            with open(self.public_key_path, 'rb') as key_file:
                public_key_pem = key_file.read()
                
            # Validate public key format
            stego_helper.validate_public_key_pem(public_key_pem)
                
            rsa_encrypted_key, aes_payload, session_key = stego_helper.encrypt_hybrid(input_data.encode(), public_key_pem)
            
            self.rsa_encrypted_key = rsa_encrypted_key
            self.aes_payload = aes_payload
            self.session_key = session_key
            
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

    def hide_data_in_audio(self):
        encoded_data = self.encrypted_data_text.get("1.0", "end-1c")
        if not encoded_data or self.rsa_encrypted_key is None or self.aes_payload is None or self.session_key is None:
            messagebox.showerror("Error", "Please encrypt data first")
            return
        audio_path = filedialog.askopenfilename(title="Select a WAV audio file", filetypes=[("WAV files", "*.wav")])
        if not audio_path:
            return
        stego_audio_path = filedialog.asksaveasfilename(defaultextension=".wav", filetypes=[("WAV files", "*.wav"), ("All files", "*.*")])
        if not stego_audio_path:
            return
        try:
            stego_helper.hide_asymmetric_in_audio(audio_path, self.rsa_encrypted_key, self.aes_payload, stego_audio_path, self.session_key)
            self.stego_audio_path = stego_audio_path
            messagebox.showinfo("Success", f"Encrypted data hidden in the audio successfully.\nSaved as: {stego_audio_path}")
        except ValueError as e:
            err_str = str(e)
            if err_str.startswith("CAPACITY_ERROR:"):
                parts = err_str.split(":")
                needed = parts[1].split("=")[1]
                available = parts[2].split("=")[1]
                messagebox.showerror("Capacity Error", f"The selected audio file is too small to hide your encrypted message.\n\nRequired space: {needed} bytes\nAvailable space: {available} bytes\n\nPlease select a larger audio file, or reduce the size of your input data.")
            else:
                messagebox.showerror("Error", f"Error during audio steganography: {e}")
        except FileNotFoundError:
            messagebox.showerror("File Not Found", "Could not find the selected WAV file.")
        except PermissionError:
            messagebox.showerror("Access Denied", "Permission denied: Could not read or write to the selected files. Make sure they are not open or locked by another program.")
        except Exception as e:
            if "wave.error" in str(type(e)).lower() or "not a wav" in str(e).lower() or "unknown format" in str(e).lower() or "eof" in str(e).lower():
                messagebox.showerror("Unsupported Audio", "The selected file could not be read as a valid WAV audio. Please ensure it is a valid, uncompressed WAV file.")
            else:
                messagebox.showerror("Error", f"An unexpected error occurred during audio steganography: {e}")


if __name__ == "__main__":
    root = tk.Tk()
    app = AsymmetricAudioEncryptionApp(root)
    root.mainloop()
