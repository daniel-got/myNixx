# Panduan Arsitektur, Alur Kerja, dan Troubleshooting Nix Manager (`~/.config/nix`)

Selamat datang di dapur utama konfigurasi macOS ini. Kalau kamu baru pertama kali membuka folder `~/.config/nix` (atau sedang kembali membaca konfigurasi ini beberapa bulan setelah terakhir kali menyentuhnya), anggap dokumen ini sebagai catatan obrolan dari rekan satu tim yang ingin memastikan kamu tidak pernah tersesat saat mengutak-atik sistem.

Di sini, kita tidak hanya mencatat *perintah apa* yang harus diketik, tetapi kita akan mengupas **mengapa** arsitektur ini dirancang sedemikian rupa dan **bagaimana** mekanisme di balik layarnya bekerja dari awal sampai akhir.

---

## 1. Cerita Besar: Mengapa Kita Mengatur macOS dengan Cara Ini?

Pada kebanyakan laptop developer macOS, kondisi lingkungan kerja setelah satu atau dua tahun biasanya mulai berantakan. Sebagian tool diinstal lewat `brew install`, sebagian lewat `npm install -g` atau `pip install`, font diunduh manual lewat Finder,`.zshrc` diedit langsung setiap kali ada tutorial baru di internet, dan Neovim mengunduh puluhan binary LSP sendiri secara diam-diam lewat Mason ke dalam `~/.local/share/nvim/mason`.

Masalah dari pendekatan imperatif ("ketik perintah install, lalu lupakan") baru terasa ketika sesuatu rusak:
- Binary yang diunduh Mason tiba-tiba menimpa (*shadow*) compiler atau LSP yang kita instal di sistem.
- Saat kita membuka Neovim dari GUI atau aplikasi launcher (bukan dari dalam terminal Zsh), tiba-tiba LSP gagal menyala karena variabel `PATH` shell interaktif tidak ikut terbawa.
- Saat berpindah mesin atau ingin membersihkan paket sampah, kita tidak tahu lagi paket mana yang masih dipakai dan mana yang cuma sisa eksperimen lama.

Untuk mengakhiri kekacauan itu, kita membangun sistem deklaratif berbasis **Nix Flakes** yang membagi tanggung jawab ke dalam **tiga pilar utama** yang didefinisikan di [flake.nix](./flake.nix):

1. **`nix-darwin` ([modules/darwin/default.nix](./modules/darwin/default.nix)) — Sang Manajer Gedung (Level OS)**
   Tugasnya mengurus hal-hal yang membutuhkan hak akses `root` atau menyentuh level sistem operasi macOS: pengaturan daemon Nix, *garbage collection* otomatis tiap minggu, perilaku Dock & Finder, pendaftaran font sistem (`fonts.packages`), serta menjembatani aplikasi GUI macOS.
2. **`nix-homebrew` & Homebrew Bundle — Sang Kurir Khusus Aplikasi macOS**
   Meskipun repositori paket Nix (`nixpkgs`) sangat lengkap untuk perkakas CLI dan bahasa pemrograman, ekosistem aplikasi GUI macOS (file `.app` yang punya mekanisme *auto-update* sendiri seperti Firefox, Raycast, Ghostty, OrbStack, atau AlDente) jauh lebih matang di Homebrew Cask. Dengan `nix-homebrew`, instalasi Homebrew itu sendiri dikelola oleh Nix, dan daftar aplikasinya ditulis secara deklaratif di dalam blok **Declarative Homebrew (`homebrew.brews` & `homebrew.casks`)**.
3. **Home Manager ([home/](./home/)) — Sang Penata Ruang Kerja Pribadi (Level User `dniel`)**
   Di sinilah 90% kegiatan harian kita sebagai engineer berlangsung. Home Manager merakit seluruh perkakas terminal, variabel environment (`JAVA_HOME`, `PGDATA`, `LOMBOK_JAR`), konfigurasi Zsh/Git/Tmux/AeroSpace, hingga merakit pembungkus (*wrapper*) khusus untuk Neovim tanpa membutuhkan akses `root` di dalam folder proyek.

---

## 2. Enam Istilah Baku & Analogi Ruang Kerja Kita

Supaya kita selalu berbicara dalam bahasa yang sama (sesuai kesepakatan di [GLOSSARY.md](../GLOSSARY.md)), bayangkan laptop ini sebagai sebuah **gedung studio rekayasa**. Ada enam wadah utama tempat kita menaruh barang, dan masing-masing punya batas yang tegas:

### 1. System Packages (`environment.systemPackages`)
* **Analogi**: Perkakas utilitas gedung (seperti panel listrik utama atau pompa air) yang hanya dipakai oleh petugas gedung saat menyalakan fasilitas.
* **Di kode kita ([modules/darwin/default.nix](./modules/darwin/default.nix))**: Hanya berisi `pkgs.mkalias`—sebuah tool kecil yang dipakai oleh *activation script* untuk membuat alias aplikasi Nix di folder `/Applications/Nix Apps` agar bisa diindeks oleh Spotlight.
* **Aturan main**: **Jangan pernah** menaruh tool koding harian (seperti `go`, `nodejs`, atau `ripgrep`) di sini.

### 2. Declarative Homebrew (`homebrew.brews` & `homebrew.casks`)
* **Analogi**: Jalur pengiriman khusus untuk perabotan besar khusus macOS (aplikasi GUI `.app`) atau perkakas yang memang belum cocok dipaketkan di dalam Nix Store.
* **Di kode kita ([modules/darwin/default.nix](./modules/darwin/default.nix))**:
  - `casks`: Aplikasi GUI seperti `ghostty`, `iterm2`, `firefox`, `raycast`, `orbstack`, `aerospace`, `aldente`, dll.
  - `brews`: Hanya menyisakan 5 paket yang terkait layanan lokal atau ekosistem spesifik macOS: `mole`, `mysql`, `kdoctor`, `cocoapods`, dan `phpmyadmin`.
* **Aturan main**: Sesuai [ADR-0002](../docs/adr/0002-prioritize-nixpkgs-and-home-manager-modules-over-homebrew.md), jika sebuah tool adalah CLI lintas-platform yang sudah stabil di `nixpkgs` (seperti `pnpm`, `lazysql`, `ripgrep`, `lazygit`), **tempatnya bukan di Homebrew**, melainkan di Home Manager. Karena kita menyetel `cleanup = "zap"`, begitu sebuah paket kamu hapus dari daftar `brews` atau `casks`, Homebrew akan otomatis mencabutnya sampai ke akar saat rebuild berikutnya.

### 3. Home Manager Program Module (`programs.<name>`)
* **Analogi**: Peralatan pintar yang begitu dipasang di meja kerja, langsung otomatis menyambungkan kabelnya sendiri ke terminal Zsh dan menulis buku pengaturannya sendiri.
* **Di kode kita ([home/packages.nix](./home/packages.nix), [home/git.nix](./home/git.nix), [home/tmux.nix](./home/tmux.nix), [home/zsh.nix](./home/zsh.nix))**:
  Ketika kita menulis `programs.zoxide = { enable = true; enableZshIntegration = true; options = [ "--cmd cd" ]; };` atau `programs.eza = { enable = true; enableZshIntegration = true; icons = "auto"; git = true; };`, Home Manager melakukan tiga hal sekaligus:
  1. Mengunduh binary `zoxide` / `eza` dari Nix Store ke profil pengguna.
  2. Menuliskan kode inisialisasi (`eval "$(zoxide init zsh --cmd cd)"`) dan alias (`ls`, `ll`, `la`, `lt`) langsung ke dalam `.zshrc` yang dihasilkan di Nix Store.
  3. Mengatur konfigurasi default-nya.
* **Aturan main**: Jika sebuah tool sudah diaktifkan lewat `programs.<name>.enable = true` (seperti `fzf`, `eza`, `bat`, `yazi`, `gh`, `lazygit`, `zoxide`, `git`, `delta`, `tmux`), **jangan tulis lagi namanya di `home.packages`**.

### 4. User Profile Packages (`home.packages`)
* **Analogi**: Rak perkakas umum di ruang kerja terminalmu. Semua alat di rak ini bisa langsung kamu ambil dan panggil secara manual saat mengetik perintah di terminal interaktif (`/etc/profiles/per-user/dniel/bin`).
* **Di kode kita ([home/packages.nix](./home/packages.nix))**: Berisi binary CLI mandiri yang tidak membutuhkan modul integrasi shell khusus dari Home Manager, seperti `ripgrep`, `fd`, `wget`, `curl`, `fastfetch`, `go`, `nodejs_22`, `yarn`, `pnpm`, `php`, `python3`, `jdk21`, `btop`, `jq`, `lazysql`, `postgresql_17`, `podman`, hingga `texliveFull`.

### 5. Isolated Wrapper PATH (`extraPackages`)
* **Analogi**: **Tas ransel perkakas pribadi milik Neovim**. Bayangkan Neovim adalah seorang teknisi spesialis. Daripada menyuruhnya mencari obeng dan kunci pas di rak umum ruangan (yang bisa saja berubah-ubah tergantung dari pintu mana ia masuk), kita memasukkan seluruh LSP, formatter, linter, compiler, dan debug adapter langsung ke dalam tas ransel yang menempel di punggungnya (`programs.neovim.extraPackages`).
* **Bagaimana mekanismenya bekerja di balik layar ([home/neovim.nix](./home/neovim.nix))?**
  Ketika Home Manager membangun Neovim dengan `programs.neovim.enable = true`, ia tidak langsung menaruh binary Neovim mentah di `/etc/profiles/per-user/dniel/bin/nvim`. Sebaliknya, Nix membuat sebuah **file pembungkus (*wrapper script* Bash)** di path tersebut. Jika kamu mengintip isi file `/etc/profiles/per-user/dniel/bin/nvim` menggunakan `cat`, kamu akan melihat skrip yang menyuntikkan puluhan path `/nix/store/.../bin` (mulai dari `lua-language-server`, `vtsls`, `pyright`, `ruff`, `gopls`, `intelephense`, `jdt-language-server`, `texlab`, `stylua`, `prettier`, hingga `blade-formatter`) ke dalam variabel `PATH` proses Neovim *sesaat sebelum* mengeksekusi `nvim-unwrapped`.
* **Mengapa ini krusial?**
  Sesuai [ADR-0001](../docs/adr/0001-full-nix-neovim-toolchain-without-mason.md), kita telah **mematikan Mason sepenuhnya** (`enabled = false` untuk `mason.nvim`, `mason-lspconfig.nvim`, dan `mason-nvim-dap.nvim`). Mengapa? Karena dulu Mason selalu menaruh folder `~/.local/share/nvim/mason/bin` di urutan paling depan `PATH`, sehingga binary hasil unduhan Mason menimpa (*shadow*) binary bersih yang sudah kita siapkan di Nix Store. Dengan mematikan Mason dan menyerahkan 100% penyediaan binary ke **Isolated Wrapper PATH (`extraPackages`)**, Neovim dijamin selalu menemukan tool yang sama persis dari `/nix/store`, baik saat dibuka dari Ghostty/iTerm2 maupun dari aplikasi GUI luar.

### 6. LazyVim Extras State (`lazyvim.json`)
* **Analogi**: Panel sakelar fitur bahasa di dalam kokpit Neovim.
* **Di kode kita ([../nvim/lazyvim.json](../nvim/lazyvim.json))**: Satu-satunya tempat resmi untuk menyalakan atau mematikan modul extra bawaan LazyVim (seperti `lazyvim.plugins.extras.lang.typescript`, `lang.java`, `lang.go`, `lang.php`, `lang.python`, dll.). Kita tidak lagi mengimpor extra secara terpencar di `lua/config/lazy.lua` atau `lua/plugins/lang.lua` agar tidak pernah terjadi duplikasi pemuatan plugin.

---

## 3. Perjalanan Satu Perintah: Apa yang Terjadi Saat Kamu Menjalankan `darwin-rebuild switch`?

Agar kamu tidak pernah merasa `sudo darwin-rebuild switch --flake ~/.config/nix#mac` adalah "kotak hitam ajaib", mari kita ikuti perjalanan eksekusinya langkah demi langkah dari awal sampai akhir:

```
┌─────────────────────────────────────────────────────────────────────────┐
│  1. BACA FLAKE & LOCKFILE (flake.nix + flake.lock)                      │
│     Nix memeriksa revisi commit nixpkgs, nix-darwin, & home-manager.    │
└───────────────────────────────────┬─────────────────────────────────────┘
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  2. EVALUASI MURNI (Pure Evaluation Phase)                              │
│     Nix membaca modules/darwin/default.nix & seluruh file di home/*.nix.│
│     Jika ada salah ketik nama paket (mis. nodePackages yang sudah       │
│     dihapus), proses langsung berhenti DI SINI sebelum mengubah sistem. │
└───────────────────────────────────┬─────────────────────────────────────┘
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  3. BUILD & UNDUH DARI BINARY CACHE (cache.nixos.org)                   │
│     Nix mengunduh binary siap pakai ke /nix/store/ dan merakit derivasi │
│     wrapper Neovim, .zshrc, hm-session-vars.sh, serta Brewfile.         │
└───────────────────────────────────┬─────────────────────────────────────┘
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  4. AKTIVASI SISTEM & HOMEBREW (Fase Root / sudo)                       │
│     • Memasang font sistem ke /Library/Fonts                            │
│     • Menjalankan `brew bundle` (install/upgrade casks & zap paket      │
│       yang dihapus dari daftar Declarative Homebrew)                    │
│     • Mengaktifkan generasi baru Home Manager (/etc/profiles/per-user/) │
│     • Memindahkan symlink /run/current-system ke generasi terbaru       │
└─────────────────────────────────────────────────────────────────────────┘
```

Perhatikan betapa amannya alur di atas: **Fase 1, 2, dan 3 sama sekali tidak menyentuh sistem macOS kamu yang sedang berjalan**. Semua perakitan terjadi di dalam `/nix/store/`. Sistemmu baru benar-benar beralih ke konfigurasi baru pada **Fase 4**. Bahkan jika setelah Fase 4 kamu merasa ada yang kurang cocok, generasi sistem yang lama masih tersimpan utuh di `/nix/var/nix/profiles/system-*-link` dan bisa di-*rollback* kapan saja!

---

## 4. Playbook Skenario Harian (Contoh Nyata Langkah demi Langkah)

Berikut adalah panduan praktis untuk lima skenario yang paling sering kamu lakukan sehari-hari.

### Skenario A: Menambah Tool CLI Baru untuk Dipakai di Terminal
Misalkan minggu depan kamu ingin memakai tool CLI baru bernama `jq` atau `httpie`, atau tool interaktif seperti `atuin` (pencarian riwayat shell). Bagaimana cara menambahkannya?

1. **Pertanyaan Pertama: Apakah tool ini butuh menginjeksi script ke dalam Zsh atau punya file konfigurasi yang ingin dikelola Nix?**
   - **Jika YA** (seperti `fzf`, `zoxide`, `eza`, `yazi`, `atuin`, `direnv`): Gunakan **Home Manager Program Module (`programs.<name>`)**. Buka [home/packages.nix](./home/packages.nix) dan tambahkan di dalam blok `programs = { ... };`:
     ```nix
     programs = {
       # ... modul lainnya ...
       direnv = {
         enable = true;
         enableZshIntegration = true;
         nix-direnv.enable = true;
       };
     };
     ```
   - **Jika TIDAK** (hanya binary biasa yang tinggal kamu panggil di terminal, seperti `httpie`, `ffmpeg`, `pnpm`, `lazysql`): Masukkan langsung ke daftar **User Profile Packages (`home.packages`)** di [home/packages.nix](./home/packages.nix).
2. **Uji Build Tanpa `sudo` Terlebih Dahulu (Kebiasaan Baik)**:
   Sebelum menjalankan `switch`, biasakan menguji apakah nama paketnya valid dan tersedia di binary cache:
   ```bash
   nix build ~/.config/nix#darwinConfigurations.mac.system --no-link
   ```
3. **Aktifkan ke Sistem**:
   Jika perintah `nix build` di atas selesai tanpa error, barulah jalankan:
   ```bash
   sudo darwin-rebuild switch --flake ~/.config/nix#mac
   ```

---

### Skenario B: Menambah Dukungan Bahasa Pemrograman Baru di Neovim (Tanpa Mason!)
Misalkan kamu mulai mengerjakan proyek **Rust** atau **Kotlin** dan ingin mengaktifkan dukungan penuh (LSP, formatter, linter, debugger) di Neovim. Karena Mason sudah kita matikan sesuai [ADR-0001](../docs/adr/0001-full-nix-neovim-toolchain-without-mason.md), jangan pernah menginstal LSP dari dalam `:Mason`. Ikuti alur dua langkah ini:

1. **Langkah 1 — Nyalakan Sakelarnya di LazyVim Extras State (`lazyvim.json`)**:
   Buka [~/.config/nvim/lazyvim.json](../nvim/lazyvim.json) (atau jalankan `:LazyExtras` di dalam Neovim lalu tekan `x` pada bahasa yang diinginkan) untuk menambahkan extra bahasanya, misalnya `"lazyvim.plugins.extras.lang.rust"`.
2. **Langkah 2 — Masukkan Binary-nya ke Tas Ransel Neovim (`programs.neovim.extraPackages`)**:
   Lihat binary apa yang dibutuhkan oleh extra LazyVim tersebut (untuk Rust misalnya `rust-analyzer`, `cargo`, `rustc`, `rustfmt`, dan `lldb`). Buka [home/neovim.nix](./home/neovim.nix) dan tambahkan paket-paket tersebut ke dalam blok `extraPackages = with pkgs; [ ... ];`:
   ```nix
   # ── Rust ─────────────────────────────────────────────────────────
   rustc
   cargo
   rust-analyzer
   rustfmt
   ```
   *(Catatan khusus untuk tool yang butuh path file `.jar` atau direktori statis di Nix Store, seperti Lombok atau Java Debug Adapter: kamu bisa mengekspor path Nix Store-nya lewat `home.sessionVariables` di [home/default.nix](./home/default.nix) seperti yang kita lakukan pada `LOMBOK_JAR`, `JAVA_DEBUG_DIR`, dan `JAVA_TEST_DIR`, lalu membacanya di Lua dengan `os.getenv()`).*
3. **Langkah 3 — Rebuild & Verifikasi**:
   Jalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac`, lalu buka Neovim dan cek dengan `:lua print(vim.fn.exepath("rust-analyzer"))`. Jika output-nya menunjuk ke `/nix/store/...`, berarti LSP barumu sudah terpasang murni dari Nix!

> [!NOTE]
> **Contoh Nyata untuk Pengembangan Embedded (PlatformIO + `clangd`):**
> Untuk ekosistem mikrokontroler seperti PlatformIO, dokumentasi resminya menyarankan skrip imperatif `get-platformio.py` yang membuat `venv` di `~/.platformio/penv`. Di lingkungan Nix, `venv` tersebut rentan putus apabila `python3` di `/nix/store` naik versi dan generasi lama dibersihkan oleh `nix.gc`. Karena itu, kita memisahkan dua perannya sesuai [ADR-0001](../docs/adr/0001-full-nix-neovim-toolchain-without-mason.md) dan [ADR-0002](../docs/adr/0002-prioritize-nixpkgs-and-home-manager-modules-over-homebrew.md):
> - CLI `platformio` (`pio`, `platformio`, `piodebuggdb`) dipasang deklaratif di **User Profile Packages (`home.packages`)** ([home/packages.nix](./home/packages.nix)) untuk dijalankan dari terminal, sementara toolchain cross-compiler dan SDK board tetap diunduh dinamis oleh `pio run` ke `~/.platformio/packages/`.
> - Paket `clang-tools` (`clangd`, `clang-tidy`, `clang-format`) dimasukkan ke **Isolated Wrapper PATH (`extraPackages`)** ([home/neovim.nix](./home/neovim.nix)), lalu dihubungkan ke cross-compiler PlatformIO lewat flag `--query-driver` di konfigurasi LSP Neovim (lihat panduan alur kerjanya di [README Neovim](../nvim/README.md)).

---

### Skenario C: Menginstal atau Menghapus Aplikasi GUI macOS
Misalkan kamu ingin menginstal aplikasi GUI baru (misalnya `obsidian` atau `vlc`) atau menghapus aplikasi yang sudah tidak terpakai:

1. Buka [modules/darwin/default.nix](./modules/darwin/default.nix) dan cari blok **Declarative Homebrew (`homebrew.brews` & `homebrew.casks`)** pada bagian `casks = [ ... ];`.
2. Tambahkan `"obsidian"` ke dalam daftar `casks` (atau hapus baris aplikasi yang ingin kamu buang).
3. Jalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac`.
   - Jika menambah: `nix-darwin` akan otomatis menghasilkan `Brewfile` baru di Nix Store dan memanggil Homebrew untuk mengunduh serta menaruh `Obsidian.app` di `/Applications`.
   - Jika menghapus: Berkat pengaturan `onActivation.cleanup = "zap"`, Homebrew akan otomatis menghapus aplikasi tersebut beserta file sampah konfigurasinya dari macOS kamu.

---

### Skenario D: Mengelola Konfigurasi Dotfiles Baru (`Immutable` vs `Mutable`)
Ketika kamu menginstal aplikasi baru yang membaca file konfigurasi di `~/.config/<nama-app>/`, kamu punya dua pilihan filosofi di Home Manager:

1. **Pola 1: Immutable via `xdg.configFile` / `home.file` (Cocok untuk konfigurasi yang sudah stabil)**
   Lihat contohnya di [home/xdg.nix](./home/xdg.nix) (`btop/btop.conf`), [home/aerospace.nix](./home/aerospace.nix) (`.aerospace.toml`), dan [home/zsh.nix](./home/zsh.nix) (`.p10k.zsh`).
   - Kamu menaruh file aslinya di dalam folder [home/dotfiles/](./home/dotfiles/), lalu mendaftarkannya di [home/xdg.nix](./home/xdg.nix):
     ```nix
     xdg.configFile."btop/btop.conf".source = ./dotfiles/btop/btop.conf;
     ```
   - **Apa yang terjadi?** Home Manager menyalin file tersebut ke `/nix/store/` (menjadi *read-only*) dan membuat symlink dari `~/.config/btop/btop.conf` ke Nix Store. Keuntungannya: aplikasi tidak bisa diam-diam merusak file konfigurasimu. Jika ingin mengubahnya, kamu cukup mengedit file di `~/.config/nix/home/dotfiles/` lalu menjalankan rebuild.
2. **Pola 2: Mutable Langsung di `~/.config/` (Cocok untuk konfigurasi yang sering berevolusi cepat seperti Neovim)**
   Untuk Neovim, kita sering menambah keymap, mengubah opsi plugin Lua, atau memperbarui `lazy-lock.json` berkali-kali sehari. Kalau setiap ubah 1 baris Lua di Neovim kita harus menjalankan `darwin-rebuild switch`, alur kerja akan terasa lambat.
   - Itulah sebabnya di baris terakhir [home/neovim.nix](./home/neovim.nix) kita menulis:
     ```nix
     xdg.configFile."nvim/init.lua".enable = lib.mkForce false;
     ```
   - Baris ini memberitahu Home Manager: *"Tolong rakitkan binary Neovim beserta seluruh tas ransel **Isolated Wrapper PATH (`extraPackages`)**-nya, tapi jangan sentuh folder `~/.config/nvim` saya—biarkan symlink ke repo LazyVim saya tetap utuh dan bisa diedit langsung kapan saja."*

---

### Skenario E: Memperbarui Versi Paket Nix (`flake.lock`) dengan Aman
File [flake.lock](./flake.lock) adalah jangkar stabilitas sistem kita. File ini sengaja dilacak di Git (tidak dimasukkan ke `.gitignore`) agar setiap kali kita menjalankan `nix build` atau `darwin-rebuild switch`, Nix selalu memakai revisi `nixpkgs` yang sama persis dan sudah terbukti 100% tersedia di binary cache `cache.nixos.org`.

Ketika kamu memang sengaja ingin memperbarui seluruh paket ke versi terbaru (misalnya sebulan sekali):
1. Masuk ke folder `~/.config/nix` dan jalankan:
   ```bash
   nix flake update
   ```
2. Uji dulu dengan *dry-run* untuk melihat apakah semua paket di revisi baru tersebut sudah selesai dibangun oleh server Hydra (`cache.nixos.org`):
   ```bash
   nix build .#darwinConfigurations.mac.system --dry-run
   ```
   - Perhatikan output-nya: Jika tertulis `these X paths will be fetched` dan hanya belasan derivasi kecil (`home-manager-*`, `neovim`, `darwin-system`) yang berada di daftar `will be built`, berarti binary cache sudah siap!
   - Sebaliknya, jika kamu melihat daftar `these 80 derivations will be built` yang mencakup paket raksasa seperti `dotnet-stage0`, `llvm`, atau `ghc`, artinya commit `nixpkgs-unstable` detik itu masih terlalu baru dan server cache NixOS belum selesai mengompilasinya. Jika itu terjadi, kamu cukup menjalankan `git checkout -- flake.lock` atau mengunci ke commit yang sedikit lebih lama.
3. Setelah *dry-run* terlihat bersih dan cepat, jalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac` lalu commit perubahan `flake.lock` ke Git.

---

## 5. Buku Saku Troubleshooting (Berdasarkan Kasus Nyata)

Bagian ini merangkum kasus-kasus nyata yang pernah terjadi di mesin ini, mengapa hal itu bisa terjadi di balik layar, dan langkah paling bersih untuk menyelesaikannya.

---

### Kasus 1: `error: nodePackages has been removed. Many packages are now available at the top level`
* **Gejala**: Saat menjalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac` atau `nix build`, proses langsung berhenti di tahap evaluasi dengan pesan:
  ```text
  … while evaluating the option `home-manager.users.dniel.programs.neovim.extraPackages':
  … while evaluating definitions from `/nix/store/...-source/home/neovim.nix':
  error: nodePackages has been removed. Many packages are now available at the top level (e.g. `pkgs.package-name`).
  ```
* **Mengapa ini terjadi?**
  Pada generasi `nixpkgs` terdahulu, paket-paket berbasis Node.js dikelompokkan di dalam atribut `pkgs.nodePackages.<nama>` (misalnya `nodePackages.markdown-toc` atau `nodePackages.prettier`). Namun pada `nixpkgs-unstable` tahun 2026, komunitas NixOS telah menghapus wadah `nodePackages` dan memindahkan paket-paket tersebut langsung ke level atas (`pkgs.markdown-toc`, `pkgs.prettier`, `pkgs.vtsls`).
  Kasus ini juga sering muncul kembali jika file `home/neovim.nix` masih terbuka di dalam buffer editor dengan teks lama (`nodePackages.markdown-toc`), lalu tidak sengaja tersimpan ulang (*save*) ke disk setelah Git di-commit.
* **Bagaimana cara mengatasinya?**
  1. Buka [home/neovim.nix](./home/neovim.nix) dan pastikan tidak ada lagi awalan `nodePackages.` (gunakan langsung `markdown-toc`, `prettier`, dll.).
  2. Jika terjadi karena buffer editor lama yang menimpa file, kembalikan ke versi Git yang bersih dengan:
     ```bash
     git -C ~/.config/nix checkout -- home/neovim.nix
     ```
     Lalu di dalam Neovim, jalankan `:e!` untuk memuat ulang isi file dari disk.
  3. Jika kamu ragu apakah sebuah paket bernama `pkgs.foo` tersedia di level atas, kamu selalu bisa mengeceknya dalam 2 detik lewat terminal:
     ```bash
     nix eval --raw ~/.config/nix#darwinConfigurations.mac.pkgs.markdown-toc.name
     ```

---

### Kasus 2: `brew bundle failed!` atau `curl: (56) Operation timed out` (Misalnya pada Raycast / MySQL) Saat `darwin-rebuild switch`
* **Gejala**: Kamu menjalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac`. Bagian Nix selesai dengan mulus, beberapa paket Homebrew berhasil di-upgrade (misalnya `aldente` atau `mysql`), tetapi tiba-tiba unduhan salah satu Cask (seperti `raycast`) gagal karena timeout jaringan:
  ```text
  Error: Download failed on Cask 'raycast' with message: Download failed: https://releases.raycast.com/...
  curl: (56) Recv failure: Operation timed out
  `brew bundle` failed! 1 Brewfile dependency failed to install
  ```
* **Mengapa ini terjadi & apakah sistem saya aman?**
  **100% aman, tidak ada yang rusak.** Begini urutan kejadian di balik layarnya:
  Di dalam [modules/darwin/default.nix](./modules/darwin/default.nix), kita menyetel `homebrew.onActivation = { autoUpdate = true; upgrade = true; cleanup = "zap"; };`. Ketika Fase 4 aktivasi `nix-darwin` berjalan, skrip aktivasi memanggil `brew bundle` terlebih dahulu. Karena `upgrade = true`, Homebrew mencoba mengunduh pembaruan untuk semua Cask yang memiliki versi baru.
  Ketika server eksternal (seperti `releases.raycast.com`) sedang lambat dan memutus koneksi `curl`, `brew bundle` keluar dengan kode error. Akibatnya, skrip aktivasi `nix-darwin` berhenti tepat di baris itu **sebelum** sempat menjalankan baris berikutnya (yaitu `brew bundle cleanup --zap` untuk menghapus paket lama dan memindahkan symlink `/run/current-system`).
* **Bagaimana cara mengatasinya?**
  1. **Solusi Langsung**: Cukup jalankan ulang perintah `sudo darwin-rebuild switch --flake ~/.config/nix#mac`. Paket-paket yang tadi sudah berhasil di-upgrade (seperti `mysql` dan `aldente`) tidak akan diunduh ulang, sehingga Homebrew hanya tinggal melanjutkan unduhan `raycast`, menjalankan `cleanup --zap`, dan menuntaskan aktivasi.
  2. **Solusi Jika Server Cask Tertentu Sedang Down Lama**: Jika server Raycast sedang mengalami gangguan berjam-jam sementara kamu butuh segera mengaktifkan perubahan konfigurasi Nix/Neovim, ubah sementara `upgrade = false;` di [modules/darwin/default.nix](./modules/darwin/default.nix#L69). Dengan `upgrade = false`, `darwin-rebuild switch` hanya akan menginstal/menghapus paket yang berubah di daftar tanpa memaksa upgrade aplikasi Cask yang sudah terpasang.

---

### Kasus 3: Nix Tiba-Tiba Mengompilasi Paket Besar dari Source (`.NET`, `LLVM`, `vtsls`) Hingga Disk Penuh (`No space left on device`)
* **Gejala**: Saat menjalankan `nix build` atau `darwin-rebuild switch`, bukannya selesai dalam 15 detik dengan menyalin dari `https://cache.nixos.org`, Nix malah menampilkan `building '/nix/store/...-dotnet-stage0-vmr-9.0.23.drv'...`, kipas laptop berputar kencang selama puluhan menit, dan akhirnya gagal dengan `tar: Cannot mkdir: No space left on device`.
* **Mengapa ini terjadi?**
  Ada dua penyebab yang saling berkaitan:
  1. **`flake.lock` Tidak Terkunci / Terabaikan oleh Git**: Jika `flake.lock` masuk ke `.gitignore`, Nix akan mengabaikannya dan menarik commit `nixpkgs-unstable` paling mutakhir detik itu juga dari GitHub. Commit yang baru berumur beberapa menit sering kali belum selesai dikompilasi oleh farm server NixOS (Hydra), sehingga laptopmu dipaksa mengompilasi sendiri `.NET SDK` (yang dibutuhkan oleh `marksman`) dari kode sumber!
  2. **Sisa Ruang Disk Tipis**: Kompilasi dari source membutuhkan ruang ekstraksi sementara berpuluh-puluh gigabyte di `/nix/store`.
* **Bagaimana cara mengatasinya?**
  1. **Pastikan `flake.lock` Selalu Dilacak di Git**: Jangan pernah memasukkan `flake.lock` ke dalam [.gitignore](./.gitignore). Saat ini `flake.lock` kita sudah dikunci pada revisi yang 100% ter-cache di `cache.nixos.org`.
  2. **Bersihkan Generasi Lama & Sampah Nix Store**: Jika ruang disk mulai sempit, jalankan pembersihan garbage collector Nix:
     ```bash
     # Hapus generasi sistem & user yang sudah tidak terpakai
     nix-collect-garbage -d
     sudo nix-collect-garbage -d
     ```
     *(Catatan: Di [modules/darwin/default.nix](./modules/darwin/default.nix#L28-L30), kita juga sudah mengaktifkan `nix.gc.automatic = true` yang otomatis membersihkan generasi berusia lebih dari 14 hari setiap hari Minggu pukul 02:00).*

---

### Kasus 4: Variabel Environment Baru (`JAVA_HOME`, `LOMBOK_JAR`, `PGDATA`) Belum Berubah di Terminal yang Sedang Terbuka
* **Gejala**: Kamu baru saja mengubah `JAVA_HOME = "${pkgs.jdk21}";` di [home/default.nix](./home/default.nix) dan sudah menjalankan `sudo darwin-rebuild switch --flake ~/.config/nix#mac` sampai sukses. Namun saat kamu mengetik `echo $JAVA_HOME` di tab terminal yang sama, nilainya masih menunjuk ke nilai lama (`/etc/profiles/per-user/dniel`), bahkan setelah kamu mengetik `source ~/.zshrc`.
* **Mengapa ini terjadi?**
  Home Manager menaruh semua variabel `home.sessionVariables` di dalam file `/etc/profiles/per-user/dniel/etc/profile.d/hm-session-vars.sh`. Jika kamu membuka file tersebut, baris pertamanya berbunyi:
  ```bash
  # Only source this once.
  if [ -n "${__HM_SESS_VARS_SOURCED-}" ]; then return; fi
  export __HM_SESS_VARS_SOURCED=1
  ```
  Penjaga (*guard*) `__HM_SESS_VARS_SOURCED=1` ini sengaja dipasang oleh Home Manager agar file tersebut tidak dieksekusi berulang-ulang di dalam subshell. Akibatnya, di tab terminal lama yang sudah memiliki `__HM_SESS_VARS_SOURCED=1`, mengetik `source ~/.zshrc` saja akan langsung di-`return` di baris pertama!
* **Bagaimana cara mengatasinya?**
  Buka tab/jendela terminal baru, **atau** jika ingin memuat ulang di tab terminal yang sama tanpa menutupnya, jalankan:
  ```bash
  unset __HM_SESS_VARS_SOURCED && exec zsh
  ```
  Seketika itu juga seluruh variabel environment barumu (`JAVA_HOME`, `LOMBOK_JAR`, `JAVA_DEBUG_DIR`, `JAVA_TEST_DIR`, `PGDATA`) akan langsung aktif.

---

### Kasus 5: Memastikan Neovim Benar-Benar Memakai Binary dari `/nix/store` (Bukan Sisa Binary Luar)
* **Gejala**: Kamu ingin memastikan apakah LSP, formatter, atau debugger tertentu di dalam Neovim benar-benar dipanggil dari **Isolated Wrapper PATH (`extraPackages`)** di `/nix/store/`, bukan dari `/opt/homebrew` atau instalasi global lainnya.
* **Bagaimana cara memeriksa dan mengatasinya?**
  1. Dari dalam Neovim, kamu bisa menjalankan `:checkhealth` (misalnya `:checkhealth vim.lsp` atau `:checkhealth conform` untuk melihat status kesehatan LSP dan formatter beserta path binary yang terdeteksi), atau menjalankan perintah satu baris ini untuk memeriksa lokasi binary apa pun secara spesifik:
     ```vim
     :checkhealth conform
     :lua print(vim.fn.exepath("jdtls"))
     :lua print(vim.fn.exepath("vtsls"))
     :lua print(vim.fn.exepath("blade-formatter"))
     ```
     Atau jalankan pemeriksaan otomatis secara *headless* dari terminal untuk mengaudit seluruh tool sekaligus:
     ```bash
     nvim --headless -c 'lua for _, t in ipairs({"jdtls","vtsls","pyright","ruff","gopls","intelephense","blade-formatter","texlab","stylua","shfmt","marksman","sqlfluff","taplo"}) do print(t .. " -> " .. vim.fn.exepath(t)) end' -c 'qa!'
     ```
  2. Jika ada plugin lama yang sudah kita matikan/hapus dari kode Lua (seperti `mason.nvim`, `emmet-vim`, atau `lazygit.nvim`) yang namanya masih tertinggal di `lazy-lock.json` atau folder `~/.local/share/nvim/lazy/`, cukup buka Neovim dan jalankan:
     ```vim
     :Lazy clean
     ```
     Perintah itu akan menyapu bersih folder plugin yang sudah tidak terdaftar lagi di konfigurasi aktifmu.

---

### Kasus 6: `Existing file '/Users/dniel/.config/<app>/...' would be clobbered` Saat Mengaktifkan Modul `programs.<name>` Baru
* **Gejala**: Kamu baru saja mengaktifkan sebuah **Home Manager Program Module (`programs.<name>`)** (misalnya `programs.gh.enable = true`), lalu saat `darwin-rebuild switch` memasuki tahap `Activating checkLinkTargets`, proses berhenti dengan pesan:
  ```text
  Existing file '/Users/dniel/.config/gh/config.yml' would be clobbered
  ```
* **Mengapa ini terjadi & bagaimana sudah ditangani?**
  Ketika sebuah aplikasi sebelumnya pernah dijalankan sebagai binary biasa, ia sering membuat file konfigurasi default biasa di dalam `~/.config/`. Saat kamu beralih mengaktifkan modul `programs.<name>`, Home Manager ingin mengganti file tersebut dengan symlink ke `/nix/store/`. Demi keamanan, Home Manager secara default menolak menimpa file biasa yang sudah ada.
  Di [flake.nix](./flake.nix#L36), kita kini sudah menambahkan pengaman global:
  ```nix
  home-manager.backupFileExtension = "backup";
  ```
  Dengan baris tersebut, setiap kali modul Home Manager baru menemukan file konfigurasi lama yang menghalangi symlink-nya, Home Manager akan otomatis menggeser file lama menjadi `*.backup` (misalnya `config.yml.backup`) dan memasang symlink Nix Store tanpa gagal lagi.

