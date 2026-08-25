import os
import sys
import string
import secrets
import base64
import wave
from PIL import Image, ImageTk

import tkinter as tk
from tkinter import messagebox, filedialog

import customtkinter as ctk

from cryptography.hazmat.primitives import serialization, hashes
from cryptography.hazmat.primitives.asymmetric import rsa, padding
from cryptography.hazmat.backends import default_backend
from cryptography.exceptions import InvalidTag

import stego_helper

# Configure global CustomTkinter appearance
ctk.set_appearance_mode("dark")
ctk.set_default_color_theme("blue")


class SteganomailApp(ctk.CTk):
    def __init__(self):
        super().__init__()

        self.title("STEGANOMAIL — SecOps Hybrid Cryptography & Steganography Vault")
        self.geometry("1100x780")
        self.minsize(980, 680)

        # Color Palette - Cyber-Vault Theme
        self.BG_DARK = "#0B0F19"
        self.SIDEBAR_BG = "#0F172A"
        self.CARD_BG = "#1E293B"
        self.CARD_BORDER = "#334155"
        self.CYBER_CYAN = "#0EA5E9"
        self.CYBER_HOVER = "#0284C7"
        self.MATRIX_GREEN = "#10B981"
        self.GREEN_HOVER = "#059669"
        self.AMBER_WARN = "#F59E0B"
        self.PURPLE_ACCENT = "#8B5CF6"
        self.PURPLE_HOVER = "#7C3AED"
        self.TEXT_MAIN = "#F8FAFC"
        self.TEXT_MUTED = "#94A3B8"
        self.DANGER_RED = "#EF4444"

        self.configure(fg_color=self.BG_DARK)

        # Thumbnail cache to prevent garbage collection
        self.thumb_cache = {}

        self.setup_layout()
        self.show_view("symmetric")

    def setup_layout(self):
        # 1. Main Grid Setup: Left Sidebar (col 0), Right Content (col 1)
        self.grid_columnconfigure(0, weight=0)
        self.grid_columnconfigure(1, weight=1)
        self.grid_rowconfigure(0, weight=1)
        self.grid_rowconfigure(1, weight=0)  # Status bar

        # =====================================================================
        # LEFT SIDEBAR
        # =====================================================================
        self.sidebar = ctk.CTkFrame(self, width=230, corner_radius=0, fg_color=self.SIDEBAR_BG)
        self.sidebar.grid(row=0, column=0, sticky="nsew", padx=0, pady=0)
        self.sidebar.grid_propagate(False)

        # Brand Header
        brand_frame = ctk.CTkFrame(self.sidebar, fg_color="transparent")
        brand_frame.pack(fill="x", padx=16, pady=(18, 14))

        logo_lbl = ctk.CTkLabel(brand_frame, text="🛡️ STEGANOMAIL", font=ctk.CTkFont(family="Consolas", size=18, weight="bold"),
                                text_color=self.CYBER_CYAN)
        logo_lbl.pack(anchor="w")

        sub_lbl = ctk.CTkLabel(brand_frame, text="SecOps Cryptovault v2.0", font=ctk.CTkFont(size=11),
                               text_color=self.TEXT_MUTED)
        sub_lbl.pack(anchor="w")

        # Telemetry Badges
        badge_frame = ctk.CTkFrame(self.sidebar, fg_color=self.BG_DARK, corner_radius=6, border_width=1, border_color=self.CARD_BORDER)
        badge_frame.pack(fill="x", padx=14, pady=(0, 16))

        b1 = ctk.CTkLabel(badge_frame, text="● AES-256-GCM AEAD", font=ctk.CTkFont(family="Consolas", size=10, weight="bold"),
                          text_color=self.MATRIX_GREEN)
        b1.pack(anchor="w", padx=8, pady=(4, 1))

        b2 = ctk.CTkLabel(badge_frame, text="● RSA-2048 OAEP", font=ctk.CTkFont(family="Consolas", size=10, weight="bold"),
                          text_color=self.CYBER_CYAN)
        b2.pack(anchor="w", padx=8, pady=1)

        b3 = ctk.CTkLabel(badge_frame, text="● PRNG Seeded Scatter", font=ctk.CTkFont(family="Consolas", size=10, weight="bold"),
                          text_color=self.PURPLE_ACCENT)
        b3.pack(anchor="w", padx=8, pady=(1, 4))

        # Navigation Buttons
        nav_label = ctk.CTkLabel(self.sidebar, text="NAVIGATION", font=ctk.CTkFont(size=10, weight="bold"),
                                 text_color=self.TEXT_MUTED)
        nav_label.pack(anchor="w", padx=16, pady=(6, 4))

        self.btn_nav_sym = ctk.CTkButton(self.sidebar, text="🔒  Symmetric Vault", font=ctk.CTkFont(size=13, weight="bold"),
                                         fg_color=self.CARD_BG, hover_color=self.CYBER_HOVER, anchor="w",
                                         command=lambda: self.show_view("symmetric"), height=38)
        self.btn_nav_sym.pack(fill="x", padx=12, pady=4)

        self.btn_nav_asym = ctk.CTkButton(self.sidebar, text="🔑  Asymmetric Vault", font=ctk.CTkFont(size=13, weight="bold"),
                                          fg_color="transparent", hover_color=self.CYBER_HOVER, anchor="w",
                                          command=lambda: self.show_view("asymmetric"), height=38)
        self.btn_nav_asym.pack(fill="x", padx=12, pady=4)

        self.btn_nav_keys = ctk.CTkButton(self.sidebar, text="🛠️  RSA Key Manager", font=ctk.CTkFont(size=13, weight="bold"),
                                          fg_color="transparent", hover_color=self.CYBER_HOVER, anchor="w",
                                          command=lambda: self.show_view("key_manager"), height=38)
        self.btn_nav_keys.pack(fill="x", padx=12, pady=4)

        self.btn_nav_guide = ctk.CTkButton(self.sidebar, text="ℹ️  Lossless Guide", font=ctk.CTkFont(size=13, weight="bold"),
                                           fg_color="transparent", hover_color=self.CYBER_HOVER, anchor="w",
                                           command=lambda: self.show_view("guide"), height=38)
        self.btn_nav_guide.pack(fill="x", padx=12, pady=4)

        # Sidebar Footer
        footer_lbl = ctk.CTkLabel(self.sidebar, text="Lossless PNG / WAV Required\nTamper Detection Active",
                                  font=ctk.CTkFont(size=9), text_color=self.TEXT_MUTED, justify="center")
        footer_lbl.pack(side="bottom", pady=16)

        # =====================================================================
        # RIGHT CONTENT AREA
        # =====================================================================
        self.content_area = ctk.CTkFrame(self, fg_color=self.BG_DARK)
        self.content_area.grid(row=0, column=1, sticky="nsew", padx=16, pady=12)
        self.content_area.grid_columnconfigure(0, weight=1)
        self.content_area.grid_rowconfigure(0, weight=1)

        # Status Bar at Bottom
        self.status_var = tk.StringVar(value="[SYSTEM READY] Cryptographic core online. Select an operation.")
        status_frame = ctk.CTkFrame(self, height=26, corner_radius=0, fg_color=self.SIDEBAR_BG)
        status_frame.grid(row=1, column=0, columnspan=2, sticky="ew")

        status_lbl = ctk.CTkLabel(status_frame, textvariable=self.status_var, font=ctk.CTkFont(family="Consolas", size=10),
                                  text_color=self.TEXT_MUTED, anchor="w")
        status_lbl.pack(fill="x", padx=16, pady=2)

        # View Containers (Lazy / Built Once)
        self.views = {}
        self.views["symmetric"] = self.build_symmetric_view()
        self.views["asymmetric"] = self.build_asymmetric_view()
        self.views["key_manager"] = self.build_key_manager_view()
        self.views["guide"] = self.build_guide_view()

    def show_view(self, view_name):
        for name, frame in self.views.items():
            frame.grid_forget()
        
        self.views[view_name].grid(row=0, column=0, sticky="nsew")

        # Update active nav button state
        nav_map = {
            "symmetric": self.btn_nav_sym,
            "asymmetric": self.btn_nav_asym,
            "key_manager": self.btn_nav_keys,
            "guide": self.btn_nav_guide,
        }
        for name, btn in nav_map.items():
            if name == view_name:
                btn.configure(fg_color=self.CARD_BG, text_color=self.CYBER_CYAN)
            else:
                btn.configure(fg_color="transparent", text_color=self.TEXT_MAIN)

    # =========================================================================
    # VIEW 1: SYMMETRIC VAULT
    # =========================================================================
    def build_symmetric_view(self):
        container = ctk.CTkFrame(self.content_area, fg_color="transparent")
        container.grid_columnconfigure(0, weight=1)
        container.grid_rowconfigure(1, weight=1)

        # Header with Media Segmented Button
        top_bar = ctk.CTkFrame(container, fg_color="transparent")
        top_bar.grid(row=0, column=0, sticky="ew", pady=(0, 10))
        top_bar.grid_columnconfigure(0, weight=1)

        header_title = ctk.CTkLabel(top_bar, text="🔒 Symmetric Cryptovault (AES-256-GCM)",
                                    font=ctk.CTkFont(family="Consolas", size=16, weight="bold"), text_color=self.TEXT_MAIN)
        header_title.grid(row=0, column=0, sticky="w")

        self.sym_media_seg = ctk.CTkSegmentedButton(
            top_bar, values=["🖼️ PNG Image Stego", "🎵 WAV Audio Stego"],
            command=self.on_sym_media_toggle,
            selected_color=self.CYBER_CYAN, selected_hover_color=self.CYBER_HOVER,
            unselected_color=self.CARD_BG, unselected_hover_color=self.CARD_BORDER,
            font=ctk.CTkFont(size=12, weight="bold")
        )
        self.sym_media_seg.set("🖼️ PNG Image Stego")
        self.sym_media_seg.grid(row=0, column=1, sticky="e")

        # Two-Column Card Layout (Encode on Left, Decode on Right)
        cards_frame = ctk.CTkFrame(container, fg_color="transparent")
        cards_frame.grid(row=1, column=0, sticky="nsew")
        cards_frame.grid_columnconfigure(0, weight=1)
        cards_frame.grid_columnconfigure(1, weight=1)
        cards_frame.grid_rowconfigure(0, weight=1)

        # --- LEFT: ENCODE & EMBED ---
        left_card = ctk.CTkFrame(cards_frame, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        left_card.grid(row=0, column=0, sticky="nsew", padx=(0, 8), pady=0)

        ctk.CTkLabel(left_card, text="⚡ ENCODE & SCATTER EMBED", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.CYBER_CYAN).pack(anchor="w", padx=16, pady=(14, 6))

        ctk.CTkLabel(left_card, text="Secret Message Payload:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        self.sym_enc_msg = ctk.CTkTextbox(left_card, height=85, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_enc_msg.pack(fill="x", padx=16, pady=(0, 8))
        self.sym_enc_msg.bind("<KeyRelease>", lambda e: self.update_sym_capacity())

        # Password Row
        ctk.CTkLabel(left_card, text="Secret Password / Key:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        pwd_row = ctk.CTkFrame(left_card, fg_color="transparent")
        pwd_row.pack(fill="x", padx=16, pady=(0, 8))
        self.sym_enc_pwd = ctk.CTkEntry(pwd_row, show="*", fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_enc_pwd.pack(side="left", fill="x", expand=True, padx=(0, 6))

        btn_gen = ctk.CTkButton(pwd_row, text="🎲 Gen", width=55, fg_color=self.MATRIX_GREEN, hover_color=self.GREEN_HOVER,
                                font=ctk.CTkFont(size=11, weight="bold"), command=lambda: self.gen_pwd_for_entry(self.sym_enc_pwd))
        btn_gen.pack(side="left", padx=(0, 4))
        btn_show = ctk.CTkButton(pwd_row, text="👁️", width=36, fg_color=self.CARD_BORDER, hover_color="#475569",
                                 command=lambda: self.toggle_visibility(self.sym_enc_pwd, btn_show))
        btn_show.pack(side="left")

        # Cover File Row
        self.sym_enc_cover_lbl = ctk.CTkLabel(left_card, text="Cover Image (Lossless PNG):", font=ctk.CTkFont(size=11, weight="bold"),
                                             text_color=self.TEXT_MUTED)
        self.sym_enc_cover_lbl.pack(anchor="w", padx=16, pady=(2, 2))
        cov_row = ctk.CTkFrame(left_card, fg_color="transparent")
        cov_row.pack(fill="x", padx=16, pady=(0, 8))
        self.sym_enc_cover_path = ctk.CTkEntry(cov_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_enc_cover_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_cov = ctk.CTkButton(cov_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                command=self.browse_sym_cover)
        btn_cov.pack(side="left")

        # Thumbnail & Capacity Telemetry Box
        self.sym_enc_telemetry = ctk.CTkFrame(left_card, fg_color=self.BG_DARK, corner_radius=8, border_width=1, border_color=self.CARD_BORDER)
        self.sym_enc_telemetry.pack(fill="x", padx=16, pady=(2, 10))

        # Media thumbnail label
        self.sym_enc_thumb = ctk.CTkLabel(self.sym_enc_telemetry, text="📁 No media loaded", font=ctk.CTkFont(size=10), text_color=self.TEXT_MUTED)
        self.sym_enc_thumb.pack(side="left", padx=10, pady=8)

        # Capacity Progress Info
        cap_info_frame = ctk.CTkFrame(self.sym_enc_telemetry, fg_color="transparent")
        cap_info_frame.pack(side="left", fill="both", expand=True, padx=(4, 10), pady=6)

        self.sym_enc_cap_lbl = ctk.CTkLabel(cap_info_frame, text="Carrier Capacity: Ready", font=ctk.CTkFont(size=10, weight="bold"),
                                           text_color=self.TEXT_MUTED, anchor="w")
        self.sym_enc_cap_lbl.pack(fill="x")

        self.sym_enc_cap_bar = ctk.CTkProgressBar(cap_info_frame, height=8, fg_color=self.CARD_BG, progress_color=self.CYBER_CYAN)
        self.sym_enc_cap_bar.set(0)
        self.sym_enc_cap_bar.pack(fill="x", pady=(3, 0))

        # Action Button
        btn_embed = ctk.CTkButton(left_card, text="🚀 Encrypt & Scatter Embed", font=ctk.CTkFont(size=13, weight="bold"),
                                  fg_color=self.CYBER_CYAN, hover_color=self.CYBER_HOVER, height=40,
                                  command=self.execute_sym_encode)
        btn_embed.pack(fill="x", padx=16, pady=(4, 14))

        # --- RIGHT: EXTRACT & DECRYPT ---
        right_card = ctk.CTkFrame(cards_frame, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        right_card.grid(row=0, column=1, sticky="nsew", padx=(8, 0), pady=0)

        ctk.CTkLabel(right_card, text="🔓 EXTRACT & VERIFY DECRYPT", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.MATRIX_GREEN).pack(anchor="w", padx=16, pady=(14, 6))

        # Stego File Row
        self.sym_dec_stego_lbl = ctk.CTkLabel(right_card, text="Stego Image File (.png):", font=ctk.CTkFont(size=11, weight="bold"),
                                              text_color=self.TEXT_MUTED)
        self.sym_dec_stego_lbl.pack(anchor="w", padx=16, pady=(2, 2))
        stego_row = ctk.CTkFrame(right_card, fg_color="transparent")
        stego_row.pack(fill="x", padx=16, pady=(0, 8))
        self.sym_dec_stego_path = ctk.CTkEntry(stego_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_dec_stego_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_stego_br = ctk.CTkButton(stego_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                     command=self.browse_sym_stego)
        btn_stego_br.pack(side="left")

        # Password Row
        ctk.CTkLabel(right_card, text="Secret Password / Key:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        pwd_dec_row = ctk.CTkFrame(right_card, fg_color="transparent")
        pwd_dec_row.pack(fill="x", padx=16, pady=(0, 8))
        self.sym_dec_pwd = ctk.CTkEntry(pwd_dec_row, show="*", fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_dec_pwd.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_show_dec = ctk.CTkButton(pwd_dec_row, text="👁️", width=36, fg_color=self.CARD_BORDER, hover_color="#475569",
                                     command=lambda: self.toggle_visibility(self.sym_dec_pwd, btn_show_dec))
        btn_show_dec.pack(side="left")

        # Action Button
        btn_extract = ctk.CTkButton(right_card, text="🔓 Extract & Verify Tag", font=ctk.CTkFont(size=13, weight="bold"),
                                    fg_color=self.MATRIX_GREEN, hover_color=self.GREEN_HOVER, height=40,
                                    command=self.execute_sym_decode)
        btn_extract.pack(fill="x", padx=16, pady=(4, 8))

        # Result Payload
        ctk.CTkLabel(right_card, text="Decrypted Plaintext Result:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        self.sym_dec_result = ctk.CTkTextbox(right_card, height=130, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.sym_dec_result.pack(fill="both", expand=True, padx=16, pady=(0, 6))

        btn_copy = ctk.CTkButton(right_card, text="📋 Copy Message to Clipboard", height=28, fg_color=self.CARD_BORDER,
                                 hover_color="#475569", font=ctk.CTkFont(size=11, weight="bold"),
                                 command=lambda: self.copy_to_clipboard(self.sym_dec_result.get("1.0", "end-1c")))
        btn_copy.pack(anchor="e", padx=16, pady=(0, 14))

        return container

    # =========================================================================
    # VIEW 2: ASYMMETRIC VAULT
    # =========================================================================
    def build_asymmetric_view(self):
        container = ctk.CTkFrame(self.content_area, fg_color="transparent")
        container.grid_columnconfigure(0, weight=1)
        container.grid_rowconfigure(1, weight=1)

        # Header with Media Segmented Button
        top_bar = ctk.CTkFrame(container, fg_color="transparent")
        top_bar.grid(row=0, column=0, sticky="ew", pady=(0, 10))
        top_bar.grid_columnconfigure(0, weight=1)

        header_title = ctk.CTkLabel(top_bar, text="🔑 Asymmetric Hybrid Vault (RSA-2048 + AES-GCM)",
                                    font=ctk.CTkFont(family="Consolas", size=16, weight="bold"), text_color=self.TEXT_MAIN)
        header_title.grid(row=0, column=0, sticky="w")

        self.asym_media_seg = ctk.CTkSegmentedButton(
            top_bar, values=["🖼️ PNG Image Stego", "🎵 WAV Audio Stego"],
            command=self.on_asym_media_toggle,
            selected_color=self.PURPLE_ACCENT, selected_hover_color=self.PURPLE_HOVER,
            unselected_color=self.CARD_BG, unselected_hover_color=self.CARD_BORDER,
            font=ctk.CTkFont(size=12, weight="bold")
        )
        self.asym_media_seg.set("🖼️ PNG Image Stego")
        self.asym_media_seg.grid(row=0, column=1, sticky="e")

        cards_frame = ctk.CTkFrame(container, fg_color="transparent")
        cards_frame.grid(row=1, column=0, sticky="nsew")
        cards_frame.grid_columnconfigure(0, weight=1)
        cards_frame.grid_columnconfigure(1, weight=1)
        cards_frame.grid_rowconfigure(0, weight=1)

        # --- LEFT: ASYM ENCODE ---
        left_card = ctk.CTkFrame(cards_frame, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        left_card.grid(row=0, column=0, sticky="nsew", padx=(0, 8), pady=0)

        ctk.CTkLabel(left_card, text="⚡ HYBRID RSA ENCODE & EMBED", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.PURPLE_ACCENT).pack(anchor="w", padx=16, pady=(14, 6))

        ctk.CTkLabel(left_card, text="Secret Message Payload:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        self.asym_enc_msg = ctk.CTkTextbox(left_card, height=80, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_enc_msg.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_enc_msg.bind("<KeyRelease>", lambda e: self.update_asym_capacity())

        # Public Key Row
        ctk.CTkLabel(left_card, text="Recipient's Public Key (.pem):", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        pub_row = ctk.CTkFrame(left_card, fg_color="transparent")
        pub_row.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_enc_pub_path = ctk.CTkEntry(pub_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_enc_pub_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_pub = ctk.CTkButton(pub_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                command=lambda: self.browse_pem(self.asym_enc_pub_path, is_pub=True))
        btn_pub.pack(side="left")

        # Cover File Row
        self.asym_enc_cover_lbl = ctk.CTkLabel(left_card, text="Cover Image (Lossless PNG):", font=ctk.CTkFont(size=11, weight="bold"),
                                               text_color=self.TEXT_MUTED)
        self.asym_enc_cover_lbl.pack(anchor="w", padx=16, pady=(2, 2))
        cov_row = ctk.CTkFrame(left_card, fg_color="transparent")
        cov_row.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_enc_cover_path = ctk.CTkEntry(cov_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_enc_cover_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_cov = ctk.CTkButton(cov_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                command=self.browse_asym_cover)
        btn_cov.pack(side="left")

        # Telemetry Box
        self.asym_enc_telemetry = ctk.CTkFrame(left_card, fg_color=self.BG_DARK, corner_radius=8, border_width=1, border_color=self.CARD_BORDER)
        self.asym_enc_telemetry.pack(fill="x", padx=16, pady=(2, 8))

        self.asym_enc_thumb = ctk.CTkLabel(self.asym_enc_telemetry, text="📁 No media loaded", font=ctk.CTkFont(size=10), text_color=self.TEXT_MUTED)
        self.asym_enc_thumb.pack(side="left", padx=10, pady=8)

        cap_frame = ctk.CTkFrame(self.asym_enc_telemetry, fg_color="transparent")
        cap_frame.pack(side="left", fill="both", expand=True, padx=(4, 10), pady=6)

        self.asym_enc_cap_lbl = ctk.CTkLabel(cap_frame, text="Carrier Capacity: Ready", font=ctk.CTkFont(size=10, weight="bold"),
                                             text_color=self.TEXT_MUTED, anchor="w")
        self.asym_enc_cap_lbl.pack(fill="x")

        self.asym_enc_cap_bar = ctk.CTkProgressBar(cap_frame, height=8, fg_color=self.CARD_BG, progress_color=self.PURPLE_ACCENT)
        self.asym_enc_cap_bar.set(0)
        self.asym_enc_cap_bar.pack(fill="x", pady=(3, 0))

        btn_embed = ctk.CTkButton(left_card, text="🚀 Hybrid Encrypt & Embed", font=ctk.CTkFont(size=13, weight="bold"),
                                  fg_color=self.PURPLE_ACCENT, hover_color=self.PURPLE_HOVER, height=40,
                                  command=self.execute_asym_encode)
        btn_embed.pack(fill="x", padx=16, pady=(4, 14))

        # --- RIGHT: ASYM DECODE ---
        right_card = ctk.CTkFrame(cards_frame, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        right_card.grid(row=0, column=1, sticky="nsew", padx=(8, 0), pady=0)

        ctk.CTkLabel(right_card, text="🔓 REVEAL & DECRYPT WITH RSA KEY", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.MATRIX_GREEN).pack(anchor="w", padx=16, pady=(14, 6))

        # Stego File Row
        self.asym_dec_stego_lbl = ctk.CTkLabel(right_card, text="Stego Image File (.png):", font=ctk.CTkFont(size=11, weight="bold"),
                                               text_color=self.TEXT_MUTED)
        self.asym_dec_stego_lbl.pack(anchor="w", padx=16, pady=(2, 2))
        stego_row = ctk.CTkFrame(right_card, fg_color="transparent")
        stego_row.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_dec_stego_path = ctk.CTkEntry(stego_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_dec_stego_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_stego_br = ctk.CTkButton(stego_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                     command=self.browse_asym_stego)
        btn_stego_br.pack(side="left")

        # Private Key Row
        ctk.CTkLabel(right_card, text="Your Private Key (.pem):", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        priv_row = ctk.CTkFrame(right_card, fg_color="transparent")
        priv_row.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_dec_priv_path = ctk.CTkEntry(priv_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_dec_priv_path.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_priv = ctk.CTkButton(priv_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                 command=lambda: self.browse_pem(self.asym_dec_priv_path, is_pub=False))
        btn_priv.pack(side="left")

        # Passphrase Row
        ctk.CTkLabel(right_card, text="Key Passphrase (leave blank if unencrypted):", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        pass_row = ctk.CTkFrame(right_card, fg_color="transparent")
        pass_row.pack(fill="x", padx=16, pady=(0, 6))
        self.asym_dec_pass = ctk.CTkEntry(pass_row, show="*", fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_dec_pass.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_show_pass = ctk.CTkButton(pass_row, text="👁️", width=36, fg_color=self.CARD_BORDER, hover_color="#475569",
                                      command=lambda: self.toggle_visibility(self.asym_dec_pass, btn_show_pass))
        btn_show_pass.pack(side="left")

        btn_extract = ctk.CTkButton(right_card, text="🔓 Extract & Decrypt with Private Key", font=ctk.CTkFont(size=13, weight="bold"),
                                    fg_color=self.MATRIX_GREEN, hover_color=self.GREEN_HOVER, height=40,
                                    command=self.execute_asym_decode)
        btn_extract.pack(fill="x", padx=16, pady=(4, 6))

        # Result Payload
        ctk.CTkLabel(right_card, text="Decrypted Plaintext Result:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=16, pady=(2, 2))
        self.asym_dec_result = ctk.CTkTextbox(right_card, height=100, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.asym_dec_result.pack(fill="both", expand=True, padx=16, pady=(0, 6))

        btn_copy = ctk.CTkButton(right_card, text="📋 Copy Message to Clipboard", height=28, fg_color=self.CARD_BORDER,
                                 hover_color="#475569", font=ctk.CTkFont(size=11, weight="bold"),
                                 command=lambda: self.copy_to_clipboard(self.asym_dec_result.get("1.0", "end-1c")))
        btn_copy.pack(anchor="e", padx=16, pady=(0, 14))

        return container

    # =========================================================================
    # VIEW 3: RSA KEY MANAGER
    # =========================================================================
    def build_key_manager_view(self):
        container = ctk.CTkFrame(self.content_area, fg_color="transparent")
        container.grid_columnconfigure(0, weight=1)

        header_title = ctk.CTkLabel(container, text="🛠️ RSA-2048 Cryptographic Key Manager",
                                    font=ctk.CTkFont(family="Consolas", size=16, weight="bold"), text_color=self.TEXT_MAIN)
        header_title.pack(anchor="w", pady=(0, 14))

        # Generator Card
        gen_card = ctk.CTkFrame(container, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        gen_card.pack(fill="x", pady=(0, 14))

        ctk.CTkLabel(gen_card, text="GENERATE NEW RSA-2048 KEYPAIR", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.MATRIX_GREEN).pack(anchor="w", padx=18, pady=(16, 12))

        # Prefix name
        ctk.CTkLabel(gen_card, text="Key Filename Prefix:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=18, pady=(2, 2))
        self.key_prefix_entry = ctk.CTkEntry(gen_card, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.key_prefix_entry.insert(0, "stego_keypair_1")
        self.key_prefix_entry.pack(fill="x", padx=18, pady=(0, 8))

        # Output folder
        ctk.CTkLabel(gen_card, text="Output Directory:", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=18, pady=(2, 2))
        dir_row = ctk.CTkFrame(gen_card, fg_color="transparent")
        dir_row.pack(fill="x", padx=18, pady=(0, 8))
        self.key_dir_entry = ctk.CTkEntry(dir_row, fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.key_dir_entry.insert(0, os.getcwd())
        self.key_dir_entry.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_browse_dir = ctk.CTkButton(dir_row, text="Browse...", width=75, fg_color=self.CARD_BORDER, hover_color="#475569",
                                       command=self.browse_key_dir)
        btn_browse_dir.pack(side="left")

        # Passphrase
        ctk.CTkLabel(gen_card, text="Private Key Passphrase (Recommended):", font=ctk.CTkFont(size=11, weight="bold"),
                     text_color=self.TEXT_MUTED).pack(anchor="w", padx=18, pady=(2, 2))
        pass_row = ctk.CTkFrame(gen_card, fg_color="transparent")
        pass_row.pack(fill="x", padx=18, pady=(0, 14))
        self.key_pass_entry = ctk.CTkEntry(pass_row, show="*", fg_color=self.BG_DARK, border_width=1, border_color=self.CARD_BORDER)
        self.key_pass_entry.pack(side="left", fill="x", expand=True, padx=(0, 6))
        btn_show_kpass = ctk.CTkButton(pass_row, text="👁️", width=36, fg_color=self.CARD_BORDER, hover_color="#475569",
                                       command=lambda: self.toggle_visibility(self.key_pass_entry, btn_show_kpass))
        btn_show_kpass.pack(side="left")

        btn_generate = ctk.CTkButton(gen_card, text="⚡ Generate & Save RSA-2048 Keypair (.pem)", font=ctk.CTkFont(size=13, weight="bold"),
                                    fg_color=self.MATRIX_GREEN, hover_color=self.GREEN_HOVER, height=40,
                                    command=self.execute_generate_keys)
        btn_generate.pack(fill="x", padx=18, pady=(0, 18))

        # Best Practices Card
        tips_card = ctk.CTkFrame(container, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        tips_card.pack(fill="both", expand=True)

        ctk.CTkLabel(tips_card, text="ARCHITECTURE & SECURITY BEST PRACTICES", font=ctk.CTkFont(family="Consolas", size=13, weight="bold"),
                     text_color=self.CYBER_CYAN).pack(anchor="w", padx=18, pady=(16, 8))

        tips_text = (
            "• Public Key (_public.pem): Can be distributed freely to anyone who needs to send you secret stego files.\n"
            "• Private Key (_private.pem): Store in a secure vault. Never share or transmit your private key.\n"
            "• Passphrase Protection: Encrypts the private key using AES-256 (PKCS8 PKCS#5 PBKDF2), preventing offline key extraction if the file is copied.\n"
            "• Hybrid Mechanism: A fresh 256-bit AES session key is generated per transmission, encrypted with RSA-OAEP SHA256, and embedded in the carrier."
        )
        ctk.CTkLabel(tips_card, text=tips_text, justify="left", font=ctk.CTkFont(size=11), text_color=self.TEXT_MAIN,
                     wraplength=700).pack(anchor="w", padx=18, pady=(0, 16))

        return container

    # =========================================================================
    # VIEW 4: LOSSLESS SECURITY GUIDE
    # =========================================================================
    def build_guide_view(self):
        container = ctk.CTkFrame(self.content_area, fg_color="transparent")
        container.grid_columnconfigure(0, weight=1)

        header_title = ctk.CTkLabel(container, text="🛡️ Carrier Integrity & Transmission Guide",
                                    font=ctk.CTkFont(family="Consolas", size=16, weight="bold"), text_color=self.TEXT_MAIN)
        header_title.pack(anchor="w", pady=(0, 14))

        card = ctk.CTkFrame(container, fg_color=self.CARD_BG, corner_radius=10, border_width=1, border_color=self.CARD_BORDER)
        card.pack(fill="both", expand=True)

        guide_content = (
            "⚠️ CRITICAL TRANSMISSION NOTICE:\n\n"
            "LSB (Least Significant Bit) steganography operates at the lowest bit level of each pixel channel or audio sample. "
            "Because of this mathematical principle, steganographic media MUST be transmitted via LOSSLESS channels.\n\n"
            "✅ SAFE LOSSLESS CHANNELS (Integrity Preserved):\n"
            "  • Email Attachments (Gmail, Outlook, ProtonMail) as original uncompressed files.\n"
            "  • Cloud Storage (Google Drive, Dropbox, OneDrive, Nextcloud).\n"
            "  • Direct binary transfers (SFTP, SCP, LAN file sharing, zip archives).\n\n"
            "❌ UNSAFE LOSSY CHANNELS (Payload Destroyed):\n"
            "  • Instant Messengers with compression (WhatsApp standard image send, Telegram compressed photo).\n"
            "  • Social Media platforms (Twitter/X, Facebook, Instagram) which re-encode PNGs to lossy JPEGs.\n\n"
            "🔒 ACTIVE TAMPER DETECTION (AES-GCM Authentication):\n"
            "If an intermediary, adversary, or lossy algorithm modifies even a SINGLE pixel or audio bit in transit, "
            "Steganomail will catch it immediately. Decryption will be aborted with an 'InvalidTag' alert, guaranteeing that "
            "tampered or corrupted payloads are never accepted."
        )

        ctk.CTkLabel(card, text=guide_content, justify="left", font=ctk.CTkFont(size=12), text_color=self.TEXT_MAIN,
                     wraplength=760).pack(anchor="w", padx=24, pady=20)

        return container

    # =========================================================================
    # MEDIA TOGGLES & BROWSER HANDLERS
    # =========================================================================
    def on_sym_media_toggle(self, value):
        is_image = "Image" in value
        self.sym_enc_cover_lbl.configure(text="Cover Image (Lossless PNG):" if is_image else "Cover Audio File (.wav):")
        self.sym_dec_stego_lbl.configure(text="Stego Image File (.png):" if is_image else "Stego Audio File (.wav):")
        self.update_sym_capacity()

    def on_asym_media_toggle(self, value):
        is_image = "Image" in value
        self.asym_enc_cover_lbl.configure(text="Cover Image (Lossless PNG):" if is_image else "Cover Audio File (.wav):")
        self.asym_dec_stego_lbl.configure(text="Stego Image File (.png):" if is_image else "Stego Audio File (.wav):")
        self.update_asym_capacity()

    def gen_pwd_for_entry(self, entry):
        pwd = ''.join(secrets.choice(string.ascii_letters + string.digits + "!@#$%^&*()-_=+") for _ in range(16))
        entry.delete(0, tk.END)
        entry.insert(0, pwd)

    def toggle_visibility(self, entry, btn):
        if entry.cget("show") == "":
            entry.configure(show="*")
            btn.configure(text="👁️")
        else:
            entry.configure(show="")
            btn.configure(text="🔒")

    def copy_to_clipboard(self, text):
        clean = text.strip()
        if clean:
            self.clipboard_clear()
            self.clipboard_append(clean)
            self.status_var.set("[SUCCESS] Copied decrypted plaintext to clipboard.")
            messagebox.showinfo("Copied", "Decrypted message copied to clipboard.")

    def browse_pem(self, entry, is_pub=True):
        title = "Select Public Key (.pem)" if is_pub else "Select Private Key (.pem)"
        path = filedialog.askopenfilename(title=title, filetypes=[("PEM Files", "*.pem"), ("All Files", "*.*")])
        if path:
            entry.delete(0, tk.END)
            entry.insert(0, path)

    def browse_key_dir(self):
        d = filedialog.askdirectory(title="Select Output Directory for RSA Keys")
        if d:
            self.key_dir_entry.delete(0, tk.END)
            self.key_dir_entry.insert(0, d)

    def browse_sym_cover(self):
        is_img = "Image" in self.sym_media_seg.get()
        types = [("Image Files", "*.png;*.bmp;*.tiff;*.webp;*.jpg"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        path = filedialog.askopenfilename(title="Select Cover File", filetypes=types)
        if path:
            self.sym_enc_cover_path.delete(0, tk.END)
            self.sym_enc_cover_path.insert(0, path)
            self.update_thumbnail(path, self.sym_enc_thumb, is_img)
            self.update_sym_capacity()

    def browse_sym_stego(self):
        is_img = "Image" in self.sym_media_seg.get()
        types = [("PNG Image Files", "*.png"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        path = filedialog.askopenfilename(title="Select Stego File", filetypes=types)
        if path:
            self.sym_dec_stego_path.delete(0, tk.END)
            self.sym_dec_stego_path.insert(0, path)

    def browse_asym_cover(self):
        is_img = "Image" in self.asym_media_seg.get()
        types = [("Image Files", "*.png;*.bmp;*.tiff;*.webp;*.jpg"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        path = filedialog.askopenfilename(title="Select Cover File", filetypes=types)
        if path:
            self.asym_enc_cover_path.delete(0, tk.END)
            self.asym_enc_cover_path.insert(0, path)
            self.update_thumbnail(path, self.asym_enc_thumb, is_img)
            self.update_asym_capacity()

    def browse_asym_stego(self):
        is_img = "Image" in self.asym_media_seg.get()
        types = [("PNG Image Files", "*.png"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        path = filedialog.askopenfilename(title="Select Stego File", filetypes=types)
        if path:
            self.asym_dec_stego_path.delete(0, tk.END)
            self.asym_dec_stego_path.insert(0, path)

    def update_thumbnail(self, path, label_widget, is_img):
        if not path or not os.path.exists(path):
            label_widget.configure(text="📁 No media loaded", image=None)
            return

        if is_img:
            try:
                img = Image.open(path)
                img.thumbnail((54, 54))
                ctk_img = ctk.CTkImage(light_image=img, dark_image=img, size=img.size)
                self.thumb_cache[id(label_widget)] = ctk_img
                label_widget.configure(image=ctk_img, text="")
            except Exception:
                label_widget.configure(text="🖼️ PNG Image", image=None)
        else:
            label_widget.configure(text="🎵 WAV Audio", image=None)

    # --- Capacity Calculators ---
    def update_sym_capacity(self):
        cover_path = self.sym_enc_cover_path.get().strip()
        msg = self.sym_enc_msg.get("1.0", "end-1c")
        is_img = "Image" in self.sym_media_seg.get()

        if not cover_path or not os.path.exists(cover_path):
            self.sym_enc_cap_lbl.configure(text="Carrier Capacity: Select file", text_color=self.TEXT_MUTED)
            self.sym_enc_cap_bar.set(0)
            return

        try:
            if is_img:
                with Image.open(cover_path) as img:
                    w, h = img.size
                    total_slots = w * h * 4
                desc = f"{w}x{h} RGBA"
            else:
                with wave.open(cover_path, "rb") as song:
                    total_slots = song.getnframes() * song.getsampwidth() * song.getnchannels()
                desc = "WAV PCM"

            payload_len = len(msg.encode("utf-8")) + 44
            needed_slots = 32 + (payload_len * 8)
            max_bytes = (total_slots - 32) // 8

            pct = min(1.0, (needed_slots / total_slots)) if total_slots > 0 else 0
            self.sym_enc_cap_bar.set(pct)

            if needed_slots > total_slots:
                self.sym_enc_cap_lbl.configure(
                    text=f"❌ Carrier Overflow! Need {needed_slots // 8}B / Cap {max_bytes}B ({desc})",
                    text_color=self.DANGER_RED
                )
            else:
                self.sym_enc_cap_lbl.configure(
                    text=f"✅ {payload_len}B / {max_bytes}B ({int(pct*100)}% used) | {desc}",
                    text_color=self.MATRIX_GREEN
                )
        except Exception as e:
            self.sym_enc_cap_lbl.configure(text=f"Carrier error: {e}", text_color=self.DANGER_RED)

    def update_asym_capacity(self):
        cover_path = self.asym_enc_cover_path.get().strip()
        msg = self.asym_enc_msg.get("1.0", "end-1c")
        is_img = "Image" in self.asym_media_seg.get()

        if not cover_path or not os.path.exists(cover_path):
            self.asym_enc_cap_lbl.configure(text="Carrier Capacity: Select file", text_color=self.TEXT_MUTED)
            self.asym_enc_cap_bar.set(0)
            return

        try:
            if is_img:
                with Image.open(cover_path) as img:
                    w, h = img.size
                    total_slots = w * h * 4
                desc = f"{w}x{h} RGBA"
            else:
                with wave.open(cover_path, "rb") as song:
                    total_slots = song.getnframes() * song.getsampwidth() * song.getnchannels()
                desc = "WAV PCM"

            payload_len = len(msg.encode("utf-8")) + 28
            needed_slots = 2080 + (payload_len * 8)
            max_bytes = (total_slots - 2080) // 8 if total_slots > 2080 else 0

            pct = min(1.0, (needed_slots / total_slots)) if total_slots > 0 else 0
            self.asym_enc_cap_bar.set(pct)

            if needed_slots > total_slots:
                self.asym_enc_cap_lbl.configure(
                    text=f"❌ Carrier Overflow! Need {needed_slots // 8}B / Cap {max_bytes}B ({desc})",
                    text_color=self.DANGER_RED
                )
            else:
                self.asym_enc_cap_lbl.configure(
                    text=f"✅ {payload_len}B / {max_bytes}B ({int(pct*100)}% used) | {desc}",
                    text_color=self.MATRIX_GREEN
                )
        except Exception as e:
            self.asym_enc_cap_lbl.configure(text=f"Carrier error: {e}", text_color=self.DANGER_RED)

    # =========================================================================
    # EXECUTION HANDLERS
    # =========================================================================
    def execute_sym_encode(self):
        msg = self.sym_enc_msg.get("1.0", "end-1c").strip()
        pwd = self.sym_enc_pwd.get().strip()
        cover_path = self.sym_enc_cover_path.get().strip()
        is_img = "Image" in self.sym_media_seg.get()

        if not msg or not pwd or not cover_path:
            messagebox.showerror("Missing Fields", "Please enter a secret message, password, and select a cover carrier.")
            return

        def_ext = ".png" if is_img else ".wav"
        file_types = [("PNG Image Files", "*.png"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        out_path = filedialog.asksaveasfilename(title="Save Stego Carrier As", defaultextension=def_ext, filetypes=file_types)
        if not out_path:
            return

        try:
            encrypted_payload = stego_helper.encrypt_gcm(msg.encode("utf-8"), pwd)
            if is_img:
                stego_helper.hide_symmetric_in_image(cover_path, encrypted_payload, out_path, pwd)
            else:
                stego_helper.hide_symmetric_in_audio(cover_path, encrypted_payload, out_path, pwd)

            self.status_var.set(f"[SUCCESS] Embedded symmetric stego payload into: {os.path.basename(out_path)}")
            messagebox.showinfo("Embedding Succeeded", f"Encrypted payload scattered and embedded successfully in:\n\n{out_path}")
        except ValueError as e:
            self.handle_capacity_or_stego_error(e)
        except Exception as e:
            messagebox.showerror("Steganography Error", f"Encoding failed: {e}")

    def execute_sym_decode(self):
        stego_path = self.sym_dec_stego_path.get().strip()
        pwd = self.sym_dec_pwd.get().strip()
        is_img = "Image" in self.sym_media_seg.get()

        if not stego_path or not pwd:
            messagebox.showerror("Missing Fields", "Please select a stego carrier and enter the secret password.")
            return

        try:
            if is_img:
                payload_bytes = stego_helper.reveal_symmetric_from_image(stego_path, pwd)
            else:
                payload_bytes = stego_helper.reveal_symmetric_from_audio(stego_path, pwd)

            decrypted = stego_helper.decrypt_gcm(payload_bytes, pwd)
            self.sym_dec_result.delete("1.0", tk.END)
            self.sym_dec_result.insert(tk.END, decrypted.decode("utf-8"))
            self.status_var.set("[SUCCESS] Decrypted payload extracted. AES-GCM tag verified.")
            messagebox.showinfo("Extraction Successful", "Message successfully extracted and decrypted!\nAES-GCM cryptographic tag verified.")
        except InvalidTag:
            messagebox.showerror("Integrity Verification Failed", "InvalidTag Error!\n\nPossible causes:\n1. Incorrect password/key.\n2. Carrier was re-compressed or tampered with in transit.")
        except Exception as e:
            self.handle_decryption_error(e)

    def execute_asym_encode(self):
        msg = self.asym_enc_msg.get("1.0", "end-1c").strip()
        pub_path = self.asym_enc_pub_path.get().strip()
        cover_path = self.asym_enc_cover_path.get().strip()
        is_img = "Image" in self.asym_media_seg.get()

        if not msg or not pub_path or not cover_path:
            messagebox.showerror("Missing Fields", "Please enter a secret message, load recipient's public key (.pem), and select a cover carrier.")
            return

        def_ext = ".png" if is_img else ".wav"
        file_types = [("PNG Image Files", "*.png"), ("All Files", "*.*")] if is_img else [("WAV Audio Files", "*.wav"), ("All Files", "*.*")]
        out_path = filedialog.asksaveasfilename(title="Save Asymmetric Stego Carrier As", defaultextension=def_ext, filetypes=file_types)
        if not out_path:
            return

        try:
            with open(pub_path, "rb") as f:
                pub_pem = f.read()
            stego_helper.validate_public_key_pem(pub_pem)

            rsa_encrypted_key, aes_payload, session_key = stego_helper.encrypt_hybrid(msg.encode("utf-8"), pub_pem)

            if is_img:
                stego_helper.hide_asymmetric_in_image(cover_path, rsa_encrypted_key, aes_payload, out_path, session_key)
            else:
                stego_helper.hide_asymmetric_in_audio(cover_path, rsa_encrypted_key, aes_payload, out_path, session_key)

            self.status_var.set(f"[SUCCESS] Hybrid RSA/AES payload embedded into: {os.path.basename(out_path)}")
            messagebox.showinfo("Hybrid Embedding Succeeded", f"Hybrid encrypted payload scattered and embedded in:\n\n{out_path}")
        except ValueError as e:
            self.handle_capacity_or_stego_error(e)
        except Exception as e:
            messagebox.showerror("Hybrid Encryption Error", f"Hybrid embedding failed: {e}")

    def execute_asym_decode(self):
        stego_path = self.asym_dec_stego_path.get().strip()
        priv_path = self.asym_dec_priv_path.get().strip()
        passphrase = self.asym_dec_pass.get().strip()
        is_img = "Image" in self.asym_media_seg.get()

        if not stego_path or not priv_path:
            messagebox.showerror("Missing Fields", "Please select a stego carrier and load your private key (.pem).")
            return

        try:
            with open(priv_path, "rb") as f:
                priv_pem = f.read()
            stego_helper.validate_private_key_pem(priv_pem)

            priv_key = serialization.load_pem_private_key(
                priv_pem, password=passphrase.encode("utf-8") if passphrase else None, backend=default_backend()
            )

            if is_img:
                rsa_key, (flat_pixels, payload_len) = stego_helper.reveal_asymmetric_from_image(stego_path)
            else:
                rsa_key, (frame_bytes, payload_len) = stego_helper.reveal_asymmetric_from_audio(stego_path)

            session_key = priv_key.decrypt(
                rsa_key,
                padding.OAEP(
                    mgf=padding.MGF1(algorithm=hashes.SHA256()),
                    algorithm=hashes.SHA256(),
                    label=None,
                )
            )

            if is_img:
                aes_payload = stego_helper.extract_asymmetric_payload_image(flat_pixels, payload_len, session_key)
            else:
                aes_payload = stego_helper.extract_asymmetric_payload_audio(frame_bytes, payload_len, session_key)

            nonce = aes_payload[:12]
            ciphertext = aes_payload[12:]
            from cryptography.hazmat.primitives.ciphers.aead import AESGCM
            aesgcm = AESGCM(session_key)
            decrypted = aesgcm.decrypt(nonce, ciphertext, None)

            self.asym_dec_result.delete("1.0", tk.END)
            self.asym_dec_result.insert(tk.END, decrypted.decode("utf-8"))
            self.status_var.set("[SUCCESS] Hybrid RSA payload decrypted. Integrity verified.")
            messagebox.showinfo("Hybrid Decryption Succeeded", "Payload extracted and decrypted successfully with RSA Private Key!")
        except InvalidTag:
            messagebox.showerror("Integrity Verification Failed", "InvalidTag Error!\nThe carrier was altered in transit or an incorrect key pair was used.")
        except Exception as e:
            self.handle_decryption_error(e)

    def execute_generate_keys(self):
        prefix = self.key_prefix_entry.get().strip() or "stego_keypair"
        save_dir = self.key_dir_entry.get().strip() or os.getcwd()
        passphrase = self.key_pass_entry.get().strip()

        if not os.path.exists(save_dir):
            try:
                os.makedirs(save_dir, exist_ok=True)
            except Exception as e:
                messagebox.showerror("Directory Error", f"Cannot create directory: {e}")
                return

        priv_filename = os.path.join(save_dir, f"{prefix}_private.pem")
        pub_filename = os.path.join(save_dir, f"{prefix}_public.pem")

        try:
            private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048, backend=default_backend())
            public_key = private_key.public_key()

            enc_algo = serialization.BestAvailableEncryption(passphrase.encode("utf-8")) if passphrase else serialization.NoEncryption()
            priv_pem = private_key.private_bytes(
                encoding=serialization.Encoding.PEM,
                format=serialization.PrivateFormat.PKCS8,
                encryption_algorithm=enc_algo,
            )
            pub_pem = public_key.public_bytes(
                encoding=serialization.Encoding.PEM,
                format=serialization.PublicFormat.SubjectPublicKeyInfo,
            )

            with open(priv_filename, "wb") as f:
                f.write(priv_pem)
            with open(pub_filename, "wb") as f:
                f.write(pub_pem)

            msg = f"RSA-2048 Key Pair Generated!\n\nPublic Key:\n{pub_filename}\n\nPrivate Key:\n{priv_filename}"
            if passphrase:
                msg += "\n\n(Private key is protected by your passphrase)."
            else:
                msg += "\n\n(WARNING: Private key is unencrypted)."

            self.status_var.set(f"[SUCCESS] Generated RSA keypair in {save_dir}")
            messagebox.showinfo("Keys Generated", msg)
        except Exception as e:
            messagebox.showerror("Key Generation Error", f"Failed to generate RSA keys: {e}")

    # --- Error Dispatchers ---
    def handle_capacity_or_stego_error(self, e: ValueError):
        err_str = str(e)
        if err_str.startswith("CAPACITY_ERROR:"):
            parts = err_str.split(":")
            needed = parts[1].split("=")[1]
            available = parts[2].split("=")[1]
            messagebox.showerror(
                "Carrier Capacity Error",
                f"The selected cover carrier is too small to hide your encrypted message.\n\n"
                f"• Required space: {needed} bytes\n"
                f"• Available space: {available} bytes\n\n"
                f"Please choose a larger cover file or shorten your message."
            )
        elif err_str == "PRIVATE_KEY_IN_PUBLIC_SLOT":
            messagebox.showerror("Invalid Key Selection", "You selected a PRIVATE key file, but a PUBLIC key file (.pem) is required to encrypt data.")
        elif err_str == "PUBLIC_KEY_IN_PRIVATE_SLOT":
            messagebox.showerror("Invalid Key Selection", "You selected a PUBLIC key file, but a PRIVATE key file (.pem) is required to decrypt data.")
        elif err_str == "INVALID_PUBLIC_KEY":
            messagebox.showerror("Invalid Key", "The selected file is not a valid PEM-formatted RSA public key.")
        elif err_str == "INVALID_PRIVATE_KEY":
            messagebox.showerror("Invalid Key", "The selected file is not a valid PEM-formatted RSA private key.")
        else:
            messagebox.showerror("Steganography Error", f"An error occurred: {e}")

    def handle_decryption_error(self, e: Exception):
        err_str = str(e).lower()
        err_type = str(type(e)).lower()

        if "invalid_stego_structure" in err_str or "stego_media_too_small" in err_str:
            messagebox.showerror("No Stego Data", "No valid Steganomail payload was found in the selected file.\n\nPlease verify that you selected the correct stego-file.")
        elif "bad decrypt" in err_str or "incorrect password" in err_str or "wrong password" in err_str:
            messagebox.showerror("Passphrase Error", "The private key passphrase entered is incorrect. Please try again.")
        elif "decryption failed" in err_str:
            messagebox.showerror("Decryption Failed", "Decryption failed! The private key does not match the public key used during encryption.")
        elif "wave.error" in err_type or "not a wav" in err_str:
            messagebox.showerror("Audio Format Error", "The selected file is not a valid uncompressed WAV audio file.")
        elif "unidentifiedimageerror" in err_type:
            messagebox.showerror("Image Format Error", "The selected file is not a supported image format.")
        else:
            messagebox.showerror("Decryption Error", f"An error occurred during decryption: {e}")


def launch():
    app = SteganomailApp()
    app.mainloop()


if __name__ == "__main__":
    launch()
