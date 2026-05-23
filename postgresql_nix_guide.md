# Panduan PostgreSQL di Lingkungan Nix (macOS)

Jika Anda menginstal PostgreSQL menggunakan Nix (melalui `home-manager` atau *nix profile*), Anda mungkin mengalami kendala ketika mencoba menjalankan `pg_ctl` secara langsung dari terminal. 

Hal ini disebabkan karena `pg_ctl` yang ada di environment *path* Anda biasanya adalah sebuah *symlink*, sehingga PostgreSQL gagal melacak lokasi direktori `lib` miliknya yang asli di dalam Nix Store (error `could not open directory "/etc/profiles/per-user/.../lib"`).

## Solusi: Menjalankan Langsung dari Nix Store

Untuk mengatasi ini, Anda **harus** mengeksekusi `pg_ctl` langsung dari direktori aslinya di Nix Store.

### 1. Perintah untuk Menyalakan Server (Start)
Gunakan perintah berikut untuk menyalakan database (pastikan untuk menyesuaikan *hash* Nix Store jika PostgreSQL Anda di-update):

```bash
/nix/store/vp1q6bggwbzhzz6fkwsnzrnxn58n85n3-postgresql-17.9/bin/pg_ctl -D ~/.local/share/postgresql -l ~/.local/share/postgresql/server.log start
```

### 2. Mengakses psql
Setelah server menyala, Anda bisa langsung mengakses PostgreSQL menggunakan:

```bash
psql -U dniel -d postgres
```

### 3. Perintah untuk Mematikan Server (Stop)
Jika Anda perlu mematikan server:

```bash
/nix/store/vp1q6bggwbzhzz6fkwsnzrnxn58n85n3-postgresql-17.9/bin/pg_ctl -D ~/.local/share/postgresql stop
```

---

## 💡 Tips Cepat: Membuat Alias di ZSH

Agar Anda tidak perlu menghafal atau menyalin *path* `/nix/store/...` yang sangat panjang ini berulang kali, sangat disarankan untuk membuat alias di file konfigurasi shell Anda (`~/.zshrc`).

Tambahkan baris berikut di akhir file `~/.zshrc` Anda:

```bash
# Alias untuk PostgreSQL via Nix Store
export PG_NIX_PATH="/nix/store/vp1q6bggwbzhzz6fkwsnzrnxn58n85n3-postgresql-17.9/bin/pg_ctl"
export PG_DATA_PATH="$HOME/.local/share/postgresql"

alias pg-start="$PG_NIX_PATH -D $PG_DATA_PATH -l $PG_DATA_PATH/server.log start"
alias pg-stop="$PG_NIX_PATH -D $PG_DATA_PATH stop"
alias pg-restart="$PG_NIX_PATH -D $PG_DATA_PATH -l $PG_DATA_PATH/server.log restart"
```

Setelah ditambahkan, muat ulang konfigurasi ZSH:
```bash
source ~/.zshrc
```

Sekarang, Anda cukup mengetik `pg-start` di terminal untuk menyalakan PostgreSQL!
